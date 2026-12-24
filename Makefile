# VV Project Templates - the repository's own commands.
# The plumbing is the same file the generated projects get.

include meta-template/common.mk

IMAGE   := vv-project-templates-dev
NETWORK ?= --network=host

.PHONY: image image-if-missing hooks shell lint smoke clean

image: ## Build the container image (Debian 13)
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

shell: image-if-missing ## Open a shell in the container
	bash .devcontainer/run.sh --tty bash

lint: image-if-missing ## Run every check (pre-commit)
	$(call run,,pre-commit run --all-files --show-diff-on-failure)

smoke: image-if-missing ## Generate every template variant and check the result
	$(call run,,bash tests/smoke.sh)

clean: ## Remove caches
	rm -rf .cache
