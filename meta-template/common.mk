# Shared make plumbing for every VV project template.
#
# The generator (new-project.sh) copies this file into a new project as
# mk/common.mk. It gives a project three things:
#
#   * `make help`, built from the `## comment` written after each target;
#   * MODE, which says WHERE the tools run:
#       container     (default) every command runs via .devcontainer/run.sh
#                     in the project's build container;
#       devcontainer  already inside a Dev Container, run commands directly;
#       host          --no-container: run the tools installed on the host;
#   * $(call run,<run.sh flags>,<command>): run <command> in the right place.
#
# The command interface (make build/test/lint/...) is identical in every mode;
# the generator flags change only HOW a target runs, never WHAT you type.
#
# Rule for commands passed to `run`: no single quotes and no bare commas
# (a comma would be taken as a $(call) argument separator).

SHELL := bash
.SHELLFLAGS := -euo pipefail -c
.DEFAULT_GOAL := help

# The folder name, spaces and all: make's own functions would split it at them.
PROJECT := $(shell basename "$(CURDIR)")
# Docker accepts only a plain name, so new-project.sh derives one once and
# stores it in mk/image-name.
# (:= takes the caller's value now: the export below would otherwise loop)
image_from_env := $(DEVCONTAINER_IMAGE)
IMAGE ?= $(or $(image_from_env),$(shell cat mk/image-name 2>/dev/null),$(PROJECT)-dev)
# .devcontainer/run.sh runs in the same image
export DEVCONTAINER_IMAGE = $(IMAGE)

ifeq ($(DEVCONTAINER),true)
MODE := devcontainer
else ifneq ($(wildcard .devcontainer/run.sh),)
MODE := container
else
MODE := host
endif

ifeq ($(MODE),container)
run = bash .devcontainer/run.sh $(1) '$(2)'
else
run = $(2)
endif

.PHONY: help
help: ## Show this help
	@echo "Usage: make <target>    (mode: $(MODE))"
	@echo
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z0-9_-]+:.*## / {printf "  %-16s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
