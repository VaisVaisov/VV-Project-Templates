# Godot project - the single entry point for everything you run.
#
# Same commands in every mode (see mk/common.mk): headless work (tests, lint,
# export) runs in the build container; the editor is a GUI tool and always runs
# on the host from a pinned, SHA-512-verified binary (make edit).

include mk/common.mk
include godot.version

PROJECT      := $(notdir $(CURDIR))
IMAGE        ?= $(PROJECT)-dev
IMAGE_EXPORT ?= $(PROJECT)-export
NETWORK      ?= --network=host

ifeq ($(MODE),host)
GODOT = "$$(tools/godot-editor.sh path)"
else
GODOT = godot
endif

# Export templates are baked into the export image; this links them to where
# Godot looks for them (HOME is a scratch dir inside the container).
TEMPLATES_DIR = $$HOME/.local/share/godot/export_templates
LINK_TEMPLATES = mkdir -p $(TEMPLATES_DIR) && ln -sfn /opt/godot-templates $(TEMPLATES_DIR)/$(GODOT_VERSION).$(GODOT_CHANNEL)

.PHONY: env image image-export image-if-missing deps hooks edit run import test lint fmt export clean

env: ## Show mode, image and tool versions
	@echo "mode:    $(MODE)"
	@echo "project: $(PROJECT)   image: $(IMAGE)"
	@echo "pinned:  Godot $(GODOT_VERSION)-$(GODOT_CHANNEL), GUT $(GUT_VERSION)"
	$(call run,,$(GODOT) --version && pre-commit --version)

image: ## Build the build-container image (Debian 13)
ifeq ($(MODE),container)
	docker build $(NETWORK) --target base -t $(IMAGE) -f .devcontainer/Dockerfile .
else
	@echo "image: nothing to build in $(MODE) mode"
endif

image-export: ## Build the export image (adds the ~1.3 GiB export templates)
ifeq ($(MODE),container)
	docker build $(NETWORK) --target export -t $(IMAGE_EXPORT) -f .devcontainer/Dockerfile .
else
	@echo "image-export: nothing to build in $(MODE) mode"
endif

image-if-missing:
ifeq ($(MODE),container)
	@docker image inspect $(IMAGE) >/dev/null 2>&1 || $(MAKE) image
endif

deps: ## Fetch dev dependencies (GUT) at the pinned commit
	@tools/fetch-deps.sh

hooks: ## Install the git hooks (run once, on the host)
	pre-commit install
	pre-commit install --hook-type commit-msg

edit: ## Open the project in the pinned Godot editor (host, GUI)
	@tools/godot-editor.sh run --editor

run: ## Run the game from the pinned Godot binary (host, GUI)
	@tools/godot-editor.sh run

import: image-if-missing ## Import assets (creates .godot/, needed before tests)
	$(call run,--offline,$(GODOT) --headless --path . --import)

test: deps import ## Run the unit tests (GUT); the container has no network
	@mkdir -p reports
	$(call run,--offline,$(GODOT) --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -ginclude_subdirs -gjunit_xml_file=res://reports/junit.xml -gexit)

lint: image-if-missing ## Run every check (pre-commit; the same hooks as CI)
	$(call run,,pre-commit run --all-files --show-diff-on-failure)

fmt: image-if-missing ## Format GDScript and fix whitespace
	$(call run,,pre-commit run gdformat --all-files || pre-commit run gdformat --all-files)

export: ## Export release builds (Linux and Windows) into build/
ifeq ($(MODE),container)
	@docker image inspect $(IMAGE_EXPORT) >/dev/null 2>&1 || $(MAKE) image-export
endif
	@mkdir -p build/linux build/windows
	DEVCONTAINER_IMAGE=$(IMAGE_EXPORT) $(call run,,$(LINK_TEMPLATES) && $(GODOT) --headless --path . --import && $(GODOT) --headless --path . --export-release Linux build/linux/$(PROJECT).x86_64 && $(GODOT) --headless --path . --export-release Windows build/windows/$(PROJECT).exe)

clean: ## Remove generated files (.godot, build, reports)
	rm -rf .godot build reports
