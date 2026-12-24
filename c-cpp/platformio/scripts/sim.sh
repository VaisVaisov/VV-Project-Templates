#!/usr/bin/env bash
# Run the firmware in a simulator. Settings: sim/board.env.
#
#   sim.sh        check the built firmware: it must print "blink 3" and, where
#                 the simulator can tell, toggle the blink pin
#   sim.sh debug  build with debug symbols and open GDB on the simulated board
#
# SIM_ENGINE / DEBUG_ENGINE: labwired, qemu, simavr or none (with SIM_WHY /
# DEBUG_WHY saying why). QEMU does not report pin changes.
set -euo pipefail

# shellcheck source=/dev/null
. sim/board.env

mode=${1:-check}
out=sim/out
mkdir -p "$out"

need() { # <program> <where to get it on the host>
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "sim: $1 is not installed. It is part of the build container;" >&2
        echo "     on the host: $2" >&2
        exit 1
    fi
}

# ESP32 chips boot through Espressif's mask ROM in LabWired; the image holds it.
export_labwired_rom() {
    local rom=/opt/sim/rom family=${SIM_CHIP%-arduino} name
    [ -f "$rom/${family}_rom.bin" ] || return 0
    name=LABWIRED_$(echo "$family" | tr '[:lower:]' '[:upper:]')
    export "${name}_ROM=$rom/${family}_rom.bin"
    if [ -f "$rom/${family}_drom.bin" ]; then
        if [ "$family" = esp32c3 ]; then
            export "${name}_ROM_DATA=$rom/${family}_drom.bin"
        else
            export "${name}_DROM=$rom/${family}_drom.bin"
        fi
    fi
    if [ "$family" = esp32s2 ]; then
        export "${name}_ROM_DATA=$rom/${family}_rom_data.bin"
    fi
}

# QEMU takes a flash image: bootloader, partition table and the program.
# Sets the array "qemu" to the command that runs it.
prepare_qemu() { # <folder with the built firmware>
    local boot=0x0 program="qemu-system-riscv32"
    case $QEMU_MACHINE in
        esp32) boot=0x1000 program="qemu-system-xtensa" ;;
        esp32s3) program="qemu-system-xtensa" ;;
    esac
    need "$program" "https://github.com/espressif/qemu/releases"
    esptool.py --chip "$QEMU_MACHINE" merge_bin --fill-flash-size 8MB -o "$out/flash.bin" \
        "$boot" "$1/bootloader.bin" 0x8000 "$1/partitions.bin" 0x10000 "$1/firmware.bin" \
        >"$out/esptool.log"
    qemu=("$program" -nographic -nic none -machine "$QEMU_MACHINE"
        -drive "file=$out/flash.bin,if=mtd,format=raw")
}

# Stop a simulator started in the background when the script ends. The id is
# global: the trap runs after the function that started it has returned.
sim_pid=""
stop_on_exit() {
    sim_pid=$1
    trap 'kill "$sim_pid" 2>/dev/null || true' EXIT
}

labwired_releases=https://github.com/w1ne/labwired-core/releases

check() {
    if [ "$SIM_ENGINE" = none ]; then
        echo "sim: not available for this board: $SIM_WHY"
        echo "     Building and flashing work; only the simulation is missing."
        return 0
    fi
    rm -f "$out/uart.log"

    if [ "$SIM_ENGINE" = qemu ]; then
        prepare_qemu "$(dirname "$SIM_FIRMWARE")"
        "${qemu[@]}" >"$out/uart.log" 2>&1 </dev/null &
        stop_on_exit $!
        local pid=$sim_pid
        for _ in $(seq 60); do
            if grep -aq "^blink 3" "$out/uart.log"; then
                grep -a "^blink" "$out/uart.log" | head -n 3
                echo "sim: OK - serial output seen (QEMU does not report pin changes)"
                return 0
            fi
            kill -0 "$pid" 2>/dev/null || break
            sleep 1
        done
        tail -n 20 "$out/uart.log" >&2
        echo "sim: FAILED - no \"blink 3\" on the serial port (full log: $out/uart.log)" >&2
        return 1
    fi

    need labwired "$labwired_releases"
    export_labwired_rom
    printf 'name: "board"\nchip: "%s"\n' "$SIM_CHIP" >"$out/system.yaml"
    cat >"$out/test.yaml" <<YAML
schema_version: "1.0"
inputs:
  firmware: "$PWD/$SIM_FIRMWARE"
  system: "$PWD/$out/system.yaml"
limits:
  max_steps: 2000000000
  wall_time_ms: 120000
  stop_when_assertions_pass: true
assertions:
  - uart_contains: "blink 3"
YAML
    if ! labwired test --script "$out/test.yaml" --output-dir "$out" \
        --watch-gpio "$SIM_LED" --no-uart-stdout >"$out/labwired.log" 2>&1; then
        grep -E 'ERROR' "$out/labwired.log" >&2 || tail -n 20 "$out/labwired.log" >&2
        echo "sim: FAILED (full log: $out/labwired.log)" >&2
        return 1
    fi
    python3 - "$out/result.json" "$out/uart.log" "$SIM_LED" <<'PY'
import json
import sys

result, uart, pin = sys.argv[1:]
with open(result, encoding="utf-8") as handle:
    edges = len(json.load(handle)["logic_edges"]["channels"][0]["transitions"])
with open(uart, encoding="utf-8", errors="replace") as handle:
    print(handle.read().strip())
if edges < 4:
    sys.exit(f"sim: FAILED - pin {pin} toggled only {edges} times")
print(f"sim: OK - serial output seen, pin {pin} toggled {edges} times")
PY
}

# Build with symbols into a folder of its own, so the normal firmware stays.
debug_build() {
    if [ -f platformio.ini ]; then
        local env
        env=$(sed -n 's/^\[env:\(.*\)\]/\1/p' platformio.ini)
        local unflags=""
        # link-time optimisation inlines loop() on AVR and drops its lines
        [ "$DEBUG_ENGINE" = simavr ] && unflags="-flto -Os"
        PLATFORMIO_BUILD_DIR=.pio/build-debug PLATFORMIO_BUILD_UNFLAGS="$unflags" \
            PLATFORMIO_BUILD_FLAGS="-g3 -Og -fno-lto" pio run
        firmware_dir=.pio/build-debug/$env
    else
        cmake -S . -B build-debug -G Ninja -DCMAKE_BUILD_TYPE=Debug
        cmake --build build-debug
        firmware_dir=build-debug
    fi
    elf=$firmware_dir/firmware.elf
}

debug() {
    if [ "$DEBUG_ENGINE" = none ]; then
        echo "debug-in-sim: not available for this board: $DEBUG_WHY"
        return 0
    fi
    debug_build

    local gdb=gdb-multiarch port=3333 stop=break log=$out/debugger.log
    local core=${PLATFORMIO_CORE_DIR:-$HOME/.platformio}
    local -a server
    case $DEBUG_ENGINE in
        labwired)
            need labwired "$labwired_releases"
            printf 'name: "board"\nchip: "%s"\n' "$SIM_CHIP" >"$out/system.yaml"
            server=(labwired --firmware "$elf" --system "$out/system.yaml" --gdb "$port")
            ;;
        simavr)
            need simavr "your package manager (simavr)"
            port=1234
            server=(simavr -g -m "$SIM_CHIP" -f 16000000 "$elf")
            ;;
        qemu)
            prepare_qemu "$firmware_dir"
            stop=thbreak # the program runs from flash
            server=("${qemu[@]}" -gdb "tcp::$port" -S)
            case $QEMU_MACHINE in
                esp32 | esp32s3) gdb=$core/packages/tool-xtensa-esp-elf-gdb/bin/xtensa-$QEMU_MACHINE-elf-gdb ;;
                *) gdb=$core/packages/tool-riscv32-esp-elf-gdb/bin/riscv32-esp-elf-gdb ;;
            esac
            ;;
    esac
    need "$gdb" "your package manager (gdb-multiarch) or PlatformIO"

    # its own session: Ctrl-C in GDB must not stop the simulator
    setsid "${server[@]}" >"$log" 2>&1 </dev/null &
    stop_on_exit $!
    sleep 3
    echo "debug-in-sim: stopping in $DEBUG_SYMBOL(). Serial output and errors: $log"
    "$gdb" -q "$elf" -ex "target remote :$port" -ex "$stop $DEBUG_SYMBOL" -ex "continue"
}

case $mode in
    check) check ;;
    debug) debug ;;
    *)
        echo "usage: sim.sh [debug]" >&2
        exit 2
        ;;
esac
