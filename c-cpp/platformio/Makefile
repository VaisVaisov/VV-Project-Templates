# PlatformIO project - the single entry point for everything you run.
# Same commands in every mode (see mk/common.mk).

include mk/common.mk

NETWORK ?= --network=host
# make build V=1 shows the full compiler commands
PIO_V   := $(if $(V),-v)
TESTS   := $(wildcard test/*.c test/*.cpp test/*/*.c test/*/*.cpp)

.PHONY: env image image-if-missing hooks update-hooks shell build sim debug-in-sim size check test upload monitor \
	flash debug devices update lint fmt clean

env: ## Show mode, image and tool versions
	@echo "mode:    $(MODE)"
	@echo "project: $(PROJECT)   image: $(IMAGE)"
	$(call run,,pio --version)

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
	$(call run,,pio run $(PIO_V))

sim: build ## Run the firmware in the simulator and check it
	$(call run,,bash scripts/sim.sh)

debug-in-sim: image-if-missing ## Debug in the simulator, no board needed (GDB)
	$(call run,--tty,bash scripts/sim.sh debug)

size: image-if-missing ## Firmware size
	$(call run,,pio run --target size)

check: image-if-missing ## Static analysis (pio check)
	$(call run,,pio check --skip-packages)

# PlatformIO runs tests on the board itself.
test: image-if-missing ## Unit tests on the connected board
ifeq ($(TESTS),)
	@echo "test: no tests in test/ yet"
else
	$(call run,--usb,pio test)
endif

upload: image-if-missing ## Flash the board
	$(call run,--usb,pio run --target upload)

monitor: image-if-missing ## Serial monitor
	$(call run,--usb --tty,pio device monitor)

flash: image-if-missing ## Flash, then open the serial monitor
	$(call run,--usb --tty,pio run --target upload && pio device monitor)

debug: image-if-missing ## Debugger (needs a debug probe)
	$(call run,--usb --tty,pio debug)

devices: image-if-missing ## List serial ports and devices
	$(call run,--usb,pio device list)

update: image-if-missing ## Update libraries (platform versions are pinned in platformio.ini)
	$(call run,,pio pkg update)

lint: image-if-missing ## Run every check (pre-commit; the same hooks as CI)
	$(call run,,pre-commit run --all-files --show-diff-on-failure)

fmt: image-if-missing ## Format C and C++ sources
	$(call run,,pre-commit run clang-format --all-files || pre-commit run clang-format --all-files)

clean: ## Remove generated files (builds, caches, simulator output)
	rm -rf .pio .cache sim/out build-debug
