# Raspberry Pi Pico project (Pico SDK, CMake) - the single entry point.
# Same commands in every mode (see mk/common.mk).

include mk/common.mk

NETWORK ?= --network=host
# make build V=1 shows the full compiler commands
BUILD_V := $(if $(V),--verbose)
# Serial port of the board (USB-UART adapter or debug probe).
PORT    ?= /dev/ttyACM0

.PHONY: env image image-if-missing hooks update-hooks shell build sim debug-in-sim size check upload monitor \
	flash debug devices lint fmt clean

env: ## Show mode, image and tool versions
	@echo "mode:    $(MODE)"
	@echo "project: $(PROJECT)   image: $(IMAGE)"
	$(call run,,cmake --version | head -n 1 && arm-none-eabi-gcc --version | head -n 1)

image: ## Build the build-container image (Debian 13)
ifeq ($(MODE),container)
	docker build $(NETWORK) --target base -t $(IMAGE) .devcontainer
else
	@echo "image: nothing to build in $(MODE) mode"
endif

image-if-missing:
ifeq ($(MODE),container)
	@docker image inspect $(IMAGE) >/dev/null 2>&1 || $(MAKE) image
endif

hooks: ## Install the git hooks (run once, on the host)
	pre-commit install
	pre-commit install --hook-type commit-msg

update-hooks: image-if-missing ## Update the pre-commit hook versions
	$(call run,,pre-commit autoupdate)

shell: image-if-missing ## Open a shell in the build container
	$(call run,--tty,bash)

build: image-if-missing ## Build the firmware (V=1 for the full commands)
	$(call run,,cmake -S . -B build -G Ninja && cmake --build build $(BUILD_V))

sim: build ## Run the firmware in the simulator and check it
	$(call run,,bash scripts/sim.sh)

debug-in-sim: image-if-missing ## Debug in the simulator, no board needed (GDB)
	$(call run,--tty,bash scripts/sim.sh debug)

size: build ## Firmware size
	$(call run,,arm-none-eabi-size build/firmware.elf)

check: image-if-missing ## Static analysis (cppcheck)
	$(call run,,cppcheck --enable=warning --error-exitcode=1 --suppress=missingIncludeSystem src)

upload: build ## Flash the board (hold BOOTSEL while plugging it in)
	$(call run,--usb,picotool load -f -x build/firmware.uf2)

monitor: image-if-missing ## Serial monitor (PORT=/dev/ttyUSB0 to change)
	$(call run,--usb --tty,picocom -b 115200 $(PORT))

flash: upload ## Flash, then open the serial monitor
	$(MAKE) monitor

# GDB starts OpenOCD itself and talks to the probe through it.
debug: build ## Debugger (needs a CMSIS-DAP debug probe)
	$(call run,--usb --tty,gdb-multiarch build/firmware.elf -ex "target extended-remote | openocd -f interface/cmsis-dap.cfg -f target/rp2040.cfg -c \"gdb_port pipe; log_output build/openocd.log\"")

devices: image-if-missing ## List the board in BOOTSEL mode
	$(call run,--usb,picotool info || true)

lint: image-if-missing ## Run every check (pre-commit; the same hooks as CI)
	$(call run,,pre-commit run --all-files --show-diff-on-failure)

fmt: image-if-missing ## Format C and C++ sources
	$(call run,,pre-commit run clang-format --all-files || pre-commit run clang-format --all-files)

clean: ## Remove generated files (builds, caches, simulator output)
	rm -rf build .cache sim/out build-debug
