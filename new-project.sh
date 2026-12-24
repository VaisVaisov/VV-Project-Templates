#!/bin/bash

set -euo pipefail

# Paths
TEMPLATES_DIR="$(cd "$(dirname "$(realpath "$0")")" && pwd)"

# ========================================
# Functions
# ========================================

show_usage() {
    local exit_code="${1:-1}"
    cat <<'EOF'
new-project — scaffold a new project from template

USAGE
  new-project [--help] <language> <type> [device] <path>

LANGUAGE FLAGS
  --c-cpp       C/C++ project (pure, hybrid, or PlatformIO embedded)
  --python      Python project (pure only)
  --verilog     Verilog HDL / FPGA project (pure only)
  --godot       Godot 4 game project (pure only)

PROJECT TYPES
  --pure        Standalone C/C++, Python, Verilog or Godot project
                  C/C++:   CMake + GoogleTest + Google Benchmark + Doxygen
                  Python:  pytest + ruff + mypy + Sphinx
                  Verilog: iverilog + Verilator + Quartus + openFPGALoader (Docker build container)
                  Godot:   Godot 4 + GUT + gdtoolkit; one Makefile; pinned, hash-verified
                           editor on the host, tests/lint/export in a Debian build container
  --hybrid      C/C++ + Python bridge via Cython
                  Includes everything from --pure (both C++ and Python sides)
  --platformio  Embedded firmware project
  --arduino     PlatformIO: Arduino framework (the default)
  --native      PlatformIO: the vendor's own SDK, without Arduino, in C
                  Requires a device flag (see below)

PLATFORMIO DEVICES
  Arduino (AVR):
    --arduino-nano          Arduino Nano (ATmega328P)
    --arduino-pro-micro     Arduino Pro Micro (ATmega32U4, USB HID)

  ESP32 (Xtensa / RISC-V):
    --esp32-devkit          ESP32 DevKit V1 (Xtensa LX6, WiFi + BT)
    --esp32-s2-saola        ESP32-S2 Saola (Xtensa LX7, USB OTG)
    --esp32-s3-devkitc      ESP32-S3 DevKitC (Xtensa LX7, AI+IoT)
    --esp32-c3-devkitm      ESP32-C3 DevKitM (RISC-V, WiFi + BT)
    --esp32-c6-devkitc      ESP32-C6 DevKitC (RISC-V, WiFi 6 + Zigbee)

  ESP8266:
    --esp8266-wemos-d1-mini Wemos D1 Mini (ESP8266, WiFi)

  Raspberry Pi:
    --rpi-pico              Raspberry Pi Pico (RP2040, dual-core ARM Cortex-M0+)

  STM32 (ARM Cortex-M):
    --stm32f411-blackpill   STM32F411 Black Pill (Cortex-M4, 100 MHz)
    --stm32f103-bluepill    STM32F103 Blue Pill (Cortex-M3, 72 MHz)

OPTIONS
  --dev-container      Generate a VS Code Dev Container (.devcontainer/devcontainer.json)
  --no-dev-container   Build-only container, no VS Code Dev Container (default)
  --no-vscode          Remove VS Code specifics (.vscode/, customizations.vscode)
  --no-container       No Docker at all: drop .devcontainer/ and run tasks on the host
  --host-network       Build the container image with --network=host (default)
  --no-host-network    Build the container image with the default Docker network
  --help, -h           Show this help page and exit

WHAT GETS CREATED
  - Project files copied from the chosen template
  - Placeholders replaced with your project name
  - Git repository initialized with initial commit
  - Git identity is taken from the global config, or asked once if missing
  - GoogleTest submodule added (C/C++ pure/hybrid only)
  - Python virtual environment created via uv (hybrid/python only)
  - AI agent context symlinks: CLAUDE.md, QWEN.md, AGENTS.md
  - Dev Container is opt-in (--dev-container); by default only the build Dockerfile is kept
  - With --no-container the toolchain must be installed on the host

EXAMPLES
  new-project --c-cpp --pure ./Projects/my-lib
  new-project --verilog --pure ./Projects/fpga-blink
  new-project --python --pure /home/user/Projects/my-app
  new-project --godot --pure ./Projects/my-game
  new-project --c-cpp --hybrid ../../work/bridge-project
  new-project --c-cpp --platformio --esp32-devkit ./embedded/sensor-node
  new-project --c-cpp --platformio --rpi-pico ./embedded/pico-blink
  new-project --c-cpp --platformio --esp32-c3-devkitm ~/Projects/iot-device

EOF
    exit "$exit_code"
}

validate_path() {
    local path="$1"
    if [ -z "$path" ] || [[ "$path" == -* ]]; then
        echo "Error: Project path not specified."
        show_usage
    fi
}

# The name used inside code (CMake project and targets, the Python package): the
# folder name when those accept it, its Docker-safe form when they do not.
code_name() {
    if [[ "$1" =~ ^[A-Za-z0-9]([A-Za-z0-9._-]*[A-Za-z0-9])?$ ]]; then
        echo "$1"
    else
        docker_slug "$1"
    fi
}

replace_placeholders() {
    local project_name="$1"
    find . -type f \( -name "CMakeLists.txt*" -o -name "pyproject.toml.template" \) \
        -exec sed -i "s|@PROJECT_NAME@|$CODE_NAME|g" {} +
    # the profiling targets look for the binary by that name
    if [ "$CODE_NAME" != "$project_name" ] && [ -f Makefile ]; then
        sed -i "s|^BIN     ?= \$(PROJECT)$|BIN     ?= $CODE_NAME|" Makefile
    fi
    find . -type f \( -name "*.in" -o -name "*.template" \) -exec sed -i "s|@PROJECT_NAME@|$project_name|g" {} \;
    find . -type f -name "*.in" -exec sh -c 'mv "$1" "$(dirname "$1")/$(basename "$1" .in)"' _ {} \;
    find . -type f -name "*.template" -exec sh -c 'mv "$1" "$(dirname "$1")/$(basename "$1" .template)"' _ {} \;
    # Rename files that have @PROJECT_NAME@ in their filename
    while IFS= read -r f; do
        mv "$f" "$(echo "$f" | sed "s|@PROJECT_NAME@|$project_name|g")"
    done < <(find . -type f -name "*@PROJECT_NAME@*")
}

# The Pico without Arduino is a CMake project: PlatformIO's extension, its tasks
# and the targets it lacks are replaced.
adjust_pico_native_editor() {
    require_python
    python3 -I - "$DEST" <<'EDITOR'
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def save(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def swap(names):
    return ["ms-vscode.cmake-tools" if n == "platformio.platformio-ide" else n for n in names]


container = root / ".devcontainer" / "devcontainer.json"
if container.exists():
    data = load(container)
    vscode = data.get("customizations", {}).get("vscode")
    if vscode:
        vscode["extensions"] = swap(vscode["extensions"])
        settings = {k: v for k, v in vscode["settings"].items() if not k.startswith("platformio-ide.")}
        settings["cmake.generator"] = "Ninja"
        settings["cmake.buildDirectory"] = "${workspaceFolder}/build"
        vscode["settings"] = settings
    save(container, data)

extensions = root / ".vscode" / "extensions.json"
if extensions.exists():
    data = load(extensions)
    data["recommendations"] = swap(data["recommendations"])
    save(extensions, data)

tasks = root / ".vscode" / "tasks.json"
if tasks.exists():
    data = load(tasks)
    data["tasks"] = [t for t in data["tasks"] if t.get("command") not in ("make test", "make update")]
    save(tasks, data)
EDITOR
}

# --native: the vendor's own SDK instead of Arduino. The commands stay the same;
# the source, the framework and the simulator differ.
apply_native_framework() {
    local native="$TEMPLATE_BASE/platformio/native" kind framework
    case "$FAMILY:$DEVICE" in
        arduino:*) kind=avr; framework="" ;;
        esp32:*)   kind=idf; framework="espidf" ;;
        esp8266:*) kind=rtos8266; framework="esp8266-rtos-sdk" ;;
        stm32:*)   kind=stm32; framework="stm32cube" ;;
        pico:*)    kind=pico; framework="" ;;
    esac
    rm -f "$DEST/src/main.cpp"
    cp "$native/$kind/main.c" "$DEST/src/"

    # the comments about other Arduino-style frameworks no longer apply
    sed -i "/^; \\(Alternative\\|or remove\\|framework\\|Note: FreeRTOS\\)/d" "$DEST/platformio.ini"

    case "$kind" in
        avr) sed -i '/^framework = /d' "$DEST/platformio.ini" ;;
        idf)
            sed -i "s|^framework = .*|framework = $framework|" "$DEST/platformio.ini"
            cp "$native/idf/CMakeLists.txt" "$DEST/"
            cp "$native/idf/src.CMakeLists.txt" "$DEST/src/CMakeLists.txt"
            LED_PIN=2
            ;;
        pico)
            cp "$native/pico/Makefile" "$native/pico/CMakeLists.txt" "$DEST/"
            rm -f "$DEST/platformio.ini"
            PICO_SDK=yes
            EXTRA_PACKAGES=""
            SIM_FIRMWARE="build/firmware.elf"
            ;;
        *) sed -i "s|^framework = .*|framework = $framework|" "$DEST/platformio.ini" ;;
    esac

    case "$DEVICE" in
        esp32-devkit) SIM_ENGINE=qemu ;;
        esp32-s2-saola)
            SIM_ENGINE=none
            SIM_WHY="LabWired crashes on the ESP-IDF startup of the ESP32-S2, and QEMU has no ESP32-S2."
            ;;
        esp32-c6-devkitc) SIM_ENGINE=qemu ;;
        esp8266-wemos-d1-mini)
            SIM_ENGINE=none
            SIM_WHY="LabWired crashes on the ESP8266 RTOS SDK startup, and there is no other ESP8266 simulator."
            ;;
    esac
    # the Pro Micro's blink pin and the Nano's are both PB5 in the native code
}

# Which simulator serves `make debug-in-sim`, and whether the image needs QEMU.
set_debug_settings() {
    DEBUG_ENGINE=labwired; DEBUG_WHY=""; QEMU_MACHINE=""; SIM_QEMU=""
    DEBUG_SYMBOL=loop
    if $NATIVE; then
        DEBUG_SYMBOL=main
        [ "$FAMILY" = esp32 ] && DEBUG_SYMBOL=app_main
    fi
    case "$DEVICE" in
        arduino-*) DEBUG_ENGINE=simavr; EXTRA_PACKAGES="$EXTRA_PACKAGES simavr" ;;
        esp32-devkit) DEBUG_ENGINE=qemu; QEMU_MACHINE=esp32; SIM_QEMU=xtensa ;;
        esp32-s3-devkitc) DEBUG_ENGINE=qemu; QEMU_MACHINE=esp32s3; SIM_QEMU=xtensa ;;
        esp32-c3-devkitm) DEBUG_ENGINE=qemu; QEMU_MACHINE=esp32c3; SIM_QEMU=riscv32 ;;
        esp32-c6-devkitc) DEBUG_ENGINE=qemu; QEMU_MACHINE=esp32c6; SIM_QEMU=riscv32 ;;
        esp32-s2-saola)
            DEBUG_ENGINE=none
            DEBUG_WHY="QEMU has no ESP32-S2, and LabWired's GDB server does not support its core."
            ;;
        esp8266-wemos-d1-mini)
            DEBUG_ENGINE=none
            DEBUG_WHY="no simulator offers GDB for the ESP8266."
            ;;
    esac
}

replace_board_placeholders() {
    if [ -f platformio.ini ]; then
        sed -i "s|@BOARD_ENV@|$BOARD_ENV|g; s|@PLATFORM@|$PLATFORM|g; s|@BOARD@|$BOARD|g" platformio.ini
    fi
    sed -i "s|@LED_PIN@|$LED_PIN|g" src/main.c*
    [ -f CMakeLists.txt ] && sed -i "s|@PROJECT_NAME@|$CODE_NAME|g" CMakeLists.txt
    find . -type f ! -name "*.json" -exec sed -i "s|@BOARD_NAME@|$BOARD_NAME|g" {} \;
    if [ -f .devcontainer/Dockerfile ]; then
        sed -i "s|@EXTRA_PACKAGES@|$EXTRA_PACKAGES|g; s|@SIM_ROM@|$SIM_ROM|g; s|@SIM_QEMU@|$SIM_QEMU|g; s|@PICO_SDK@|$PICO_SDK|g" .devcontainer/Dockerfile
    fi
    printf '# Simulator settings, read by scripts/sim.sh\nSIM_ENGINE="%s"\nSIM_FIRMWARE="%s"\nSIM_CHIP="%s"\nSIM_LED="%s"\nSIM_WHY="%s"\nDEBUG_ENGINE="%s"\nDEBUG_SYMBOL="%s"\nDEBUG_WHY="%s"\nQEMU_MACHINE="%s"\n' \
        "$SIM_ENGINE" "$SIM_FIRMWARE" "$SIM_CHIP" "$SIM_LED" "$SIM_WHY" \
        "$DEBUG_ENGINE" "$DEBUG_SYMBOL" "$DEBUG_WHY" "$QEMU_MACHINE" > sim/board.env
    if $NATIVE; then
        find . -maxdepth 1 -type f -name "*.md" -exec sed -i "s|C++ · Arduino · PlatformIO · Unity (tests)|C (or C++) · vendor SDK, no Arduino|" {} +
        local note="## Without Arduino\n\nThe code in \`src/main.c\` uses the vendor's SDK. If you want C++, just rename\nthe file to \`main.cpp\`: it builds both ways.\n"
        if [ "$SIM_ENGINE" = qemu ]; then
            note+="\nOn the ESP32 \`make sim\` uses Espressif's QEMU, which checks the serial output\nonly: it does not report pin changes.\n"
        elif [ "$SIM_ENGINE" = none ]; then
            note+="\n\`make sim\` is not available for this board: ${SIM_WHY}\n"
        fi
        if [ "$FAMILY" = esp32 ]; then
            note+="\\nThe first build writes \\\`sdkconfig.${BOARD_ENV}\\\` with the project settings of ESP-IDF:\\ncommit it. \\\`pio run -t menuconfig\\\` changes it.\\n"
        fi
        sed -i "s|^## Rules for AI Agents|${note}\n---\n\n## Rules for AI Agents|" "$PROJECT_NAME.md"
        if [ "$FAMILY" = pico ]; then
            sed -i -e '/^make test /d' -e 's|^Commands run in the project.*Platform versions are pinned in$|Commands run in the build container. `make debug` needs a debug probe.|' \
                -e '/^`platformio.ini`\.$/d' "$PROJECT_NAME.md"
        fi
    fi
}

set_board_metadata() {
    case "$DEVICE" in
        arduino-nano)
            FAMILY="arduino"; BOARD="nanoatmega328"; BOARD_ENV="nanoatmega328"
            PLATFORM="atmelavr@5.3.0"; BOARD_NAME="Arduino Nano"; LED_PIN="LED_BUILTIN"
            SIM_CHIP="atmega328p"; SIM_LED="portb:5"; SIM_ROM=""
            EXTRA_PACKAGES=""
            ;;
        arduino-pro-micro)
            FAMILY="arduino"; BOARD="sparkfun_promicro16"; BOARD_ENV="sparkfun_promicro16"
            PLATFORM="atmelavr@5.3.0"; BOARD_NAME="Arduino Pro Micro"; LED_PIN="9"
            SIM_CHIP="atmega32u4"; SIM_LED="portb:5"; SIM_ROM=""
            EXTRA_PACKAGES=""
            ;;
        esp32-devkit)
            FAMILY="esp32"; BOARD="esp32dev"; BOARD_ENV="esp32dev"
            PLATFORM="espressif32@9.0.0"; BOARD_NAME="ESP32 DevKit V1"; LED_PIN="2"
            SIM_CHIP="esp32"; SIM_LED="gpio:2"; SIM_ROM=""
            EXTRA_PACKAGES=""
            ;;
        esp32-s2-saola)
            FAMILY="esp32"; BOARD="esp32-s2-saola-1"; BOARD_ENV="esp32-s2-saola-1"
            PLATFORM="espressif32@9.0.0"; BOARD_NAME="ESP32-S2 Saola"; LED_PIN="2"
            SIM_CHIP="esp32s2-arduino"; SIM_LED="gpio:2"; SIM_ROM="esp32s2:rev0"
            EXTRA_PACKAGES=""
            ;;
        esp32-s3-devkitc)
            FAMILY="esp32"; BOARD="esp32-s3-devkitc-1"; BOARD_ENV="esp32-s3-devkitc-1"
            PLATFORM="espressif32@9.0.0"; BOARD_NAME="ESP32-S3 DevKitC"; LED_PIN="2"
            SIM_CHIP="esp32s3"; SIM_LED="gpio:2"; SIM_ROM="esp32s3:rev0"
            EXTRA_PACKAGES=""
            ;;
        esp32-c3-devkitm)
            FAMILY="esp32"; BOARD="esp32-c3-devkitm-1"; BOARD_ENV="esp32-c3-devkitm-1"
            PLATFORM="espressif32@9.0.0"; BOARD_NAME="ESP32-C3 DevKitM"; LED_PIN="2"
            SIM_CHIP="esp32c3"; SIM_LED="gpio:2"; SIM_ROM="esp32c3:rev3"
            EXTRA_PACKAGES=""
            ;;
        esp32-c6-devkitc)
            FAMILY="esp32"; BOARD="esp32-c6-devkitc-1"; BOARD_ENV="esp32-c6-devkitc-1"
            PLATFORM="espressif32@9.0.0"; BOARD_NAME="ESP32-C6 DevKitC"; LED_PIN="2"
            SIM_CHIP="esp32c6"; SIM_LED="gpio:2"; SIM_ROM="esp32c6:rev0"
            EXTRA_PACKAGES=""
            ;;
        esp8266-wemos-d1-mini)
            FAMILY="esp8266"; BOARD="d1_mini"; BOARD_ENV="d1_mini"
            PLATFORM="espressif8266@4.2.1"; BOARD_NAME="Wemos D1 Mini"; LED_PIN="LED_BUILTIN"
            SIM_CHIP="esp8266"; SIM_LED="gpio:2"; SIM_ROM=""
            EXTRA_PACKAGES=""
            ;;
        rpi-pico)
            FAMILY="pico"; BOARD="pico"; BOARD_ENV="pico"
            PLATFORM="raspberrypi@1.20.0"; BOARD_NAME="Raspberry Pi Pico"; LED_PIN="LED_BUILTIN"
            SIM_CHIP="rp2040"; SIM_LED="sio:25"; SIM_ROM=""
            EXTRA_PACKAGES="picotool"
            ;;
        stm32f411-blackpill)
            FAMILY="stm32"; BOARD="blackpill_f411ce"; BOARD_ENV="blackpill_f411ce"
            PLATFORM="ststm32@20.1.0"; BOARD_NAME="STM32F411 Black Pill"; LED_PIN="LED_BUILTIN"
            SIM_CHIP="stm32f411ceu6"; SIM_LED="gpioc:13"; SIM_ROM=""
            EXTRA_PACKAGES="stlink-tools gdb-multiarch"
            ;;
        stm32f103-bluepill)
            FAMILY="stm32"; BOARD="bluepill_f103c8"; BOARD_ENV="bluepill_f103c8"
            PLATFORM="ststm32@20.1.0"; BOARD_NAME="STM32F103 Blue Pill"; LED_PIN="LED_BUILTIN"
            SIM_CHIP="stm32f103"; SIM_LED="gpioc:13"; SIM_ROM=""
            EXTRA_PACKAGES="stlink-tools gdb-multiarch"
            ;;
    esac
}

# Docker image and volume names allow a few characters only, while a folder can
# be called anything. Latin names stay as they are (in lower case), Russian
# letters are transliterated, everything else becomes a hyphen.
docker_slug() {
    python3 -I - "$1" <<'SLUG'
import re
import sys

table = dict(zip("абвгдеёжзийклмнопрстуфхцчшщъыьэюя",
                 "a b v g d e yo zh z i y k l m n o p r s t u f kh ts ch sh shch - y - e yu ya".split()))
table["ъ"] = table["ь"] = ""
name = sys.argv[1].lower().translate(str.maketrans(table))
name = re.sub(r"[^a-z0-9_]+", "-", name)
name = re.sub(r"[-_]*-[-_]*", "-", name)  # "_-" is not a valid separator
name = re.sub(r"_{3,}", "__", name)
print(name.strip("-_") or "project")
SLUG
}

# The image name is stored for make and run.sh; the Dev Container's volumes get
# the same short name instead of the folder's.
write_docker_names() {
    local slug
    require_python
    slug=$(docker_slug "$1")
    if [ -f mk/common.mk ]; then
        echo "${slug}-dev" > mk/image-name
    fi
    if [ -f .devcontainer/devcontainer.json ]; then
        sed -i "s|source=\${localWorkspaceFolderBasename}-|source=${slug}-|g" .devcontainer/devcontainer.json
    fi
}

create_agent_symlinks() {
    local project_name="$1"
    ln -sf "${project_name}.md" CLAUDE.md
    ln -sf "${project_name}.md" QWEN.md
    ln -sf "${project_name}.md" AGENTS.md
}

configure_git_identity() {
    SKIP_COMMIT=false

    local name email
    name="$(git config --global user.name 2>/dev/null || true)"
    email="$(git config --global user.email 2>/dev/null || true)"

    if [ -z "$name" ] || [ -z "$email" ]; then
        echo "Git identity is not configured."
        if [ -z "$name" ]; then
            printf "  user.name: "
            read -r name
        fi
        if [ -z "$email" ]; then
            printf "  user.email: "
            read -r email
        fi
    fi

    if [ -n "$name" ] && [ -n "$email" ]; then
        git config user.name "$name"
        git config user.email "$email"
    else
        SKIP_COMMIT=true
        echo "Warning: empty git identity; skipping the initial commit."
    fi
}

init_git() {
    git init -b main
    echo "Initializing Git..."
    configure_git_identity
    if [ "$LANG_TYPE" = "c-cpp" ] && { [ "$HYBRID" = "true" ] || [ "$PURE" = "true" ]; }; then
        git submodule add https://github.com/google/googletest.git libraries/googletest
        echo "googletest added as submodule"
    fi

    # pre-commit hooks are installed automatically by postCreateCommand when the dev container starts

    git add .
    if [ "$SKIP_COMMIT" = true ]; then
        echo "Skipping the initial commit (no git identity)."
    else
        git commit -m "feat: initial commit from template"
    fi
}


check_deps() {
    local missing=()
    for cmd in git realpath; do
        if ! command -v "$cmd" &>/dev/null; then
            missing+=("$cmd")
        fi
    done
    if [ ${#missing[@]} -gt 0 ]; then
        echo "Error: Missing required tools: ${missing[*]}"
        exit 1
    fi
}

require_python() {
    if ! command -v python3 &>/dev/null; then
        echo "Error: python3 is required for this flag."
        exit 1
    fi
}

# Rewrite container-wrapped tasks into plain host commands and drop the
# Container:* helpers (used by --no-container).
unwrap_container_tasks() {
    local tasks_file="$1"
    [ -f "$tasks_file" ] || return 0
    require_python

    python3 - "$tasks_file" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as handle:
    data = json.load(handle)

prefix = "bash .devcontainer/run.sh"
container_tasks = {
    "Container: build image",
    "Container: rebuild image",
    "Container: build export image",
    "Container: shell",
}

result = []
for task in data.get("tasks", []):
    if task.get("label") in container_tasks:
        continue

    command = task.get("command")
    if isinstance(command, str) and command.startswith(prefix):
        rest = command[len(prefix):].strip()
        while rest.startswith("--"):
            parts = rest.split(None, 1)
            rest = parts[1] if len(parts) > 1 else ""
        if len(rest) >= 2 and rest.startswith('"') and rest.endswith('"'):
            rest = rest[1:-1]
        task["command"] = rest

    result.append(task)

data["tasks"] = result
with open(path, "w", encoding="utf-8") as handle:
    json.dump(data, handle, indent=2, ensure_ascii=False)
    handle.write("\n")
PY
}

# Drop the VS Code customizations from devcontainer.json (used by --no-vscode).
strip_vscode_customization() {
    local config_file="$1"
    [ -f "$config_file" ] || return 0
    require_python

    python3 - "$config_file" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as handle:
    data = json.load(handle)

customizations = data.get("customizations")
if isinstance(customizations, dict):
    customizations.pop("vscode", None)
    if not customizations:
        data.pop("customizations", None)

with open(path, "w", encoding="utf-8") as handle:
    json.dump(data, handle, indent=2, ensure_ascii=False)
    handle.write("\n")
PY
}

cleanup() {
    local exit_code=$?
    if [ "$CREATED" = true ] && [ -d "$DEST" ]; then
        echo ""
        echo "Error: '$BASH_COMMAND' failed with exit code $exit_code"
        echo "Cleaning up '$DEST'..."
        rm -rf "$DEST"
    fi
    exit $exit_code
}

# ========================================
# Main flow
# ========================================

CREATED=false
trap cleanup INT TERM ERR

check_deps

if [[ $# -lt 1 ]]; then
    echo "Error: No arguments provided."
    show_usage 1
elif [[ "$1" == "--help" ]] || [[ "$1" == "-h" ]]; then
    show_usage 0
fi

DEST_ARG="${!#}"
validate_path "$DEST_ARG"
set -- "${@:1:$(($#-1))}"

# Flags
LANG_TYPE=""
PURE=false
HYBRID=false
PLATFORMIO=false
NATIVE=false
ARDUINO=false
DEVICE=""
DEV_CONTAINER=false
HOST_NETWORK=true
NO_VSCODE=false
NO_CONTAINER=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --c-cpp)
            LANG_TYPE="c-cpp"
            shift
            ;;
        --python)
            LANG_TYPE="python"
            shift
            ;;
        --verilog)
            LANG_TYPE="verilog"
            shift
            ;;
        --godot)
            LANG_TYPE="godot"
            shift
            ;;
        --pure)
            PURE=true
            shift
            ;;
        --hybrid)
            HYBRID=true
            shift
            ;;
        --arduino)
            ARDUINO=true
            shift
            ;;
        --native)
            NATIVE=true
            shift
            ;;
        --platformio)
            PLATFORMIO=true
            shift
            ;;
        --arduino-nano)
            DEVICE="arduino-nano"
            shift
            ;;
        --arduino-pro-micro)
            DEVICE="arduino-pro-micro"
            shift
            ;;
        --esp32-devkit)
            DEVICE="esp32-devkit"
            shift
            ;;
        --esp32-s2-saola)
            DEVICE="esp32-s2-saola"
            shift
            ;;
        --esp32-s3-devkitc)
            DEVICE="esp32-s3-devkitc"
            shift
            ;;
        --esp32-c3-devkitm)
            DEVICE="esp32-c3-devkitm"
            shift
            ;;
        --esp32-c6-devkitc)
            DEVICE="esp32-c6-devkitc"
            shift
            ;;
        --esp8266-wemos-d1-mini)
            DEVICE="esp8266-wemos-d1-mini"
            shift
            ;;
        --rpi-pico)
            DEVICE="rpi-pico"
            shift
            ;;
        --stm32f411-blackpill)
            DEVICE="stm32f411-blackpill"
            shift
            ;;
        --stm32f103-bluepill)
            DEVICE="stm32f103-bluepill"
            shift
            ;;
        --dev-container)
            DEV_CONTAINER=true
            shift
            ;;
        --no-dev-container)
            DEV_CONTAINER=false
            shift
            ;;
        --host-network)
            HOST_NETWORK=true
            shift
            ;;
        --no-host-network)
            HOST_NETWORK=false
            shift
            ;;
        --no-vscode)
            NO_VSCODE=true
            shift
            ;;
        --no-container)
            NO_CONTAINER=true
            shift
            ;;
        --help|-h)
            show_usage 0
            ;;
        -*)
            echo "Error: Unknown flag: $1"
            show_usage
            ;;
        *)
            shift
            ;;
    esac
done

# Validate language type
if [ -z "$LANG_TYPE" ]; then
    echo "Error: Specify --c-cpp, --python, --verilog or --godot"
    show_usage
fi

if $NO_CONTAINER && $DEV_CONTAINER; then
    echo "Error: --no-container cannot be combined with --dev-container."
    show_usage
fi

# Determine destination and template
DEST="$(realpath -m "$DEST_ARG")"
PROJECT_NAME="$(basename "$DEST")"
TEMPLATE_BASE="$TEMPLATES_DIR/$LANG_TYPE"
TEMPLATE=""

if $PURE; then
    TEMPLATE="$TEMPLATE_BASE/pure"
elif $HYBRID; then
    if [ "$LANG_TYPE" != "c-cpp" ]; then
        echo "Error: --hybrid is only available for --c-cpp"
        show_usage
    fi
    TEMPLATE="$TEMPLATE_BASE/hybrid"
elif $PLATFORMIO && [ -n "$DEVICE" ]; then
    if [ "$LANG_TYPE" != "c-cpp" ]; then
        echo "Error: --platformio is only available for --c-cpp"
        show_usage
    fi
    set_board_metadata
    TEMPLATE="$TEMPLATE_BASE/platformio/$FAMILY"
elif $PLATFORMIO; then
    echo "Error: Specify a device flag (see --help for full list)"
    show_usage
else
    echo "Error: Specify project type: --pure, --hybrid, or --platformio"
    show_usage
fi

if $NATIVE && $ARDUINO; then
    echo "Error: choose one of --arduino and --native"
    show_usage
fi
if { $NATIVE || $ARDUINO; } && ! $PLATFORMIO; then
    echo "Error: --arduino and --native are only for --platformio"
    show_usage
fi

# Validate template exists
if [ ! -d "$TEMPLATE" ]; then
    echo "Error: Template not found: $TEMPLATE"
    echo "Check folder: $TEMPLATES_DIR"
    exit 1
fi

# Create project
if [ -d "$DEST" ]; then
    echo "Error: Directory already exists: $DEST"
    exit 1
fi
echo "Creating project: $PROJECT_NAME"
mkdir -p "$DEST"
CREATED=true
cp -R "$TEMPLATE/." "$DEST/"

# A PlatformIO project is the family folder plus the files shared by all boards.
if $PLATFORMIO; then
    pio="$TEMPLATE_BASE/platformio"
    mkdir -p "$DEST/.devcontainer" "$DEST/.github/workflows" "$DEST/scripts" "$DEST/src" "$DEST/sim"
    cp "$pio/devcontainers/"{Dockerfile,devcontainer.json,run.sh,esp-rom.py} "$DEST/.devcontainer/"
    cp -R "$pio/.vscode" "$DEST/"
    cp "$pio/"{Makefile,.clang-format,.editorconfig,.pre-commit-config.yaml,.gitignore.template} "$DEST/"
    cp "$pio/scripts/sim.sh" "$DEST/scripts/"
    cp "$pio/src/main.cpp" "$DEST/src/"
    cp "$pio/project-ci.yml" "$DEST/.github/workflows/ci.yml"
    SIM_ENGINE=labwired; SIM_WHY=""; PICO_SDK=no
    SIM_FIRMWARE=".pio/build/$BOARD_ENV/firmware.elf"
    if $NATIVE; then
        apply_native_framework
    fi
    set_debug_settings
fi

# Templates driven by a Makefile share one common.mk (single source of truth in
# meta-template); it is copied in as mk/common.mk.
if [ -f "$DEST/Makefile" ] && grep -q 'mk/common.mk' "$DEST/Makefile"; then
    mkdir -p "$DEST/mk"
    cp "$TEMPLATES_DIR/meta-template/common.mk" "$DEST/mk/common.mk"
fi

# The Dev Container's GitHub sign-in prompt, also shared through meta-template.
if grep -qs 'gh-login.sh' "$DEST/.devcontainer/devcontainer.json"; then
    cp "$TEMPLATES_DIR/meta-template/gh-login.sh" "$DEST/.devcontainer/gh-login.sh"
fi

# Dev Container is opt-in; by default keep only the build container (Dockerfile)
if ! $DEV_CONTAINER; then
    rm -f "$DEST/.devcontainer/devcontainer.json" "$DEST/.devcontainer/gh-login.sh"
fi

# No Docker at all: drop the container and run every task on the host
if $NO_CONTAINER; then
    rm -rf "$DEST/.devcontainer"
    if ! $NO_VSCODE; then
        unwrap_container_tasks "$DEST/.vscode/tasks.json"
    fi
fi

# No VS Code specifics: drop .vscode/ and the vscode customizations
if $NO_VSCODE; then
    rm -rf "$DEST/.vscode"
    strip_vscode_customization "$DEST/.devcontainer/devcontainer.json"
fi

# after the flags above, when .devcontainer/ and .vscode/ have their final shape
if $PLATFORMIO && $NATIVE && [ "$FAMILY" = pico ]; then
    adjust_pico_native_editor
fi

cd "$DEST" || exit 1

# Replace placeholders
require_python
CODE_NAME=$(code_name "$PROJECT_NAME")
replace_placeholders "$PROJECT_NAME"
if $PLATFORMIO; then
    replace_board_placeholders
fi

# Create AI agent symlinks
create_agent_symlinks "$PROJECT_NAME"

write_docker_names "$PROJECT_NAME"

# Virtual environments. The Python template works inside its build container, so
# a host environment is created only when there is no container.
if $NO_CONTAINER && { { [ "$LANG_TYPE" = "c-cpp" ] && [ "$HYBRID" = "true" ]; } || \
   { [ "$LANG_TYPE" = "python" ] && [ "$PURE" = "true" ]; }; }; then
    if command -v uv &>/dev/null; then
        echo "Creating virtual environment with uv..."
        uv sync --extra dev
    else
        echo "Creating virtual environment .venv..."
        python -m venv .venv
        source .venv/bin/activate
        pip install --upgrade pip
        [ -f pyproject.toml ] && pip install -e ".[dev]"
    fi
fi

# Container image (before the first commit, which includes what it creates):
# build it at creation unless a Dev Container was requested
# (a Dev Container builds its own image when it opens).
if ! $DEV_CONTAINER && [ -f .devcontainer/Dockerfile ]; then
    rebuild_hint="the VS Code task 'Container: build image'"
    [ -f mk/common.mk ] && rebuild_hint="make image"
    if command -v docker &>/dev/null; then
        NET_FLAG=""
        if $HOST_NETWORK; then NET_FLAG="--network=host"; fi
        echo "Building container image '$(cat mk/image-name 2>/dev/null || echo "${PROJECT_NAME}-dev")' (may take a few minutes)..."
        # Makefile-driven templates build through their own `make image`, which
        # knows the build context, the stage and the build arguments.
        if [ -f mk/common.mk ]; then
            build_cmd=(make image NETWORK="$NET_FLAG")
            rebuild_hint="make image"
        else
            build_cmd=(docker build ${NET_FLAG:+"$NET_FLAG"} -t "${PROJECT_NAME}-dev" .devcontainer/)
        fi
        if "${build_cmd[@]}"; then
            # the exact dependency versions belong in the first commit; uv is in the image
            if [ -f pyproject.toml ] && ! bash .devcontainer/run.sh 'uv lock'; then
                echo "Warning: 'uv lock' failed - commit uv.lock after the first 'make sync' or 'make test'."
            fi
        else
            echo "Warning: image build failed."
            echo "The project was created, but nothing can be built until the image exists."
            echo "Rebuild it with:  $rebuild_hint"
        fi
    else
        echo "Warning: docker not found - build the image later with:  $rebuild_hint"
    fi
fi

# Git
init_git

# ========================================
# Tips
# ========================================

echo ""
echo "Project '$PROJECT_NAME' successfully created in $DEST"
echo ""

if [ "$LANG_TYPE" = "c-cpp" ]; then
    if $PLATFORMIO; then
        echo "Tips for PlatformIO:"
        echo "   make help      # every command"
        echo "   make sim       # build and run it in the simulator"
        echo "   make flash     # flash the board and open the monitor"
        if $NATIVE && [ "$FAMILY" = esp32 ]; then
            echo "After the first build commit sdkconfig.${BOARD_ENV} (the ESP-IDF settings)."
        fi
        echo "   make lint      # all checks"
    elif [ -f mk/common.mk ]; then
        echo "Tips for C/C++:"
        echo "   make help      # every command"
        echo "   make test      # build and run the tests, in the container"
        echo "   make lint      # all checks"
        echo "   make hooks     # install git hooks (once)"
    else
        echo "Tips for C/C++:"
        echo "   cmake --preset linux-debug && cmake --build --preset linux-debug"
        echo "   cd cmake-build-linux-debug && ctest --output-on-failure"
    fi
fi

if [ "$LANG_TYPE" = "python" ]; then
    echo "Tips for Python:"
    echo "   make help      # every command"
    echo "   make test      # tests, in the container"
    echo "   make lint      # all checks"
    echo "   make hooks     # install git hooks (once)"
fi

if [ "$LANG_TYPE" = "godot" ]; then
    echo "Tips for Godot:"
    echo "   make help      # every command"
    echo "   make edit      # open the editor (downloads the pinned Godot once)"
    echo "   make test      # unit tests, in the container"
    echo "   make lint      # all checks"
    echo "   make hooks     # install git hooks (once)"
fi

if [ "$LANG_TYPE" = "verilog" ]; then
    echo "Tips for Verilog:"
    echo "   VS Code task: Container: build image"
    echo "   VS Code task: Sim: iverilog (build + run)"
    echo "   VS Code task: Upload: build + program (full)"
fi

echo ""
echo "Happy coding!"
