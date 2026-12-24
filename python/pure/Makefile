# Python project - the single entry point for everything you run.
# Same commands in every mode (see mk/common.mk).

include mk/common.mk

NETWORK ?= --network=host

# Choose a Python version (uv downloads it): make test PYTHON=3.12
PYTHON ?=
export_python = $(if $(PYTHON),export UV_PYTHON=$(PYTHON) &&)

SYNC  = $(export_python) uv sync --extra dev
UVRUN = uv run --no-sync

.PHONY: env image image-if-missing sync hooks update-hooks shell test cov badge lint fmt docs build \
	profile profile-cpu profile-mem profile-spy clean

env: ## Show mode, image and tool versions
	@echo "mode:    $(MODE)"
	@echo "project: $(PROJECT)   image: $(IMAGE)"
	$(call run,,uv --version && pre-commit --version && python3 --version)

image: ## Build the build-container image (Debian 13)
ifeq ($(MODE),container)
	docker build $(NETWORK) --build-arg PYTHON_VERSION=$(shell cat .python-version) --target base -t $(IMAGE) .devcontainer
else
	@echo "image: nothing to build in $(MODE) mode"
endif

image-if-missing:
ifeq ($(MODE),container)
	@docker image inspect $(IMAGE) >/dev/null 2>&1 || $(MAKE) image
endif

sync: image-if-missing ## Install the project dependencies (uv sync)
	$(call run,,$(SYNC))

hooks: ## Install the git hooks (run once, on the host)
	pre-commit install
	pre-commit install --hook-type commit-msg

update-hooks: image-if-missing ## Update the pre-commit hook versions
	$(call run,,pre-commit autoupdate)

shell: image-if-missing ## Open a shell in the build container
	$(call run,--tty,bash)

test: image-if-missing ## Run the tests (pytest)
	$(call run,,$(SYNC) && if [ -n "$$(find test/python -name test_\*.py -print -quit)" ]; then $(UVRUN) pytest -v; else echo "no tests yet"; fi)

cov: image-if-missing ## Run the tests with coverage (coverage.xml, htmlcov/)
	$(call run,,$(SYNC) && $(UVRUN) pytest --cov --cov-report=term --cov-report=xml --cov-report=html)

badge: image-if-missing ## Make a coverage badge from coverage.xml
	$(call run,,$(SYNC) && mkdir -p docs/_site/badges && $(UVRUN) genbadge coverage -i coverage.xml -o docs/_site/badges/coverage.svg)

lint: image-if-missing ## Run every check (pre-commit; the same hooks as CI)
	$(call run,,$(SYNC) && pre-commit run --all-files --show-diff-on-failure)

fmt: image-if-missing ## Format the code and fix what ruff can
	$(call run,,$(SYNC) && $(UVRUN) ruff check --fix . ; $(UVRUN) ruff format .)

docs: image-if-missing ## Build the Sphinx documentation
	$(call run,,$(SYNC) && $(UVRUN) sphinx-build -b html docs/python docs/python/_build/html)

build: image-if-missing ## Build the sdist and wheel into dist/
	$(call run,,$(export_python) uv build)

profile: image-if-missing ## Run all the profilers (results in profiles/)
	$(call run,,$(SYNC) && $(UVRUN) bash scripts/profile.sh)

profile-cpu: image-if-missing ## CPU profile with cProfile
	$(call run,,$(SYNC) && $(UVRUN) bash tools/profiler/profile-python.sh)

profile-mem: image-if-missing ## Memory profile with tracemalloc
	$(call run,,$(SYNC) && $(UVRUN) bash tools/profiler/profile-memory.sh)

profile-spy: image-if-missing ## Flame graph with py-spy
	$(call run,,$(SYNC) && $(UVRUN) bash tools/profiler/profile-spy.sh)

clean: ## Remove generated files (caches, environments, builds)
	rm -rf .venv .cache build dist *.egg-info src/*.egg-info .pytest_cache .ruff_cache .mypy_cache htmlcov coverage.xml .coverage profiles docs/python/_build
