# Project - the single entry point for everything you run.
# Same commands in every mode (see mk/common.mk).

include mk/common.mk

NETWORK ?= --network=host

.PHONY: env image image-if-missing hooks update-hooks shell build test lint clean

env: ## Show mode and image
	@echo "mode:    $(MODE)"
	@echo "project: $(PROJECT)   image: $(IMAGE)"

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

# ADAPT: replace with the real commands of the template.
build: ## Build the project
	@echo "build: nothing to build yet"

test: ## Run the tests
	@echo "test: no tests yet"

lint: image-if-missing ## Run every check (pre-commit; the same hooks as CI)
	$(call run,,pre-commit run --all-files --show-diff-on-failure)

clean: ## Remove generated files
	rm -rf build .cache
