# Hybrid C/C++ + Python project - the single entry point for everything you run.
# Same commands in every mode (see mk/common.mk).
#
# Each CMake preset has its own build folder, binaries included:
# cmake-build-<preset>/bin/

include mk/common.mk

NETWORK ?= --network=host
# Binary for the profiling targets: make callgrind BIN=my_binary
BIN     ?= $(PROJECT)

# Choose a Python version (uv downloads it): make test PYTHON=3.12
PYTHON ?=
export_python = $(if $(PYTHON),export UV_PYTHON=$(PYTHON) &&)
SYNC  = $(export_python) uv sync --extra dev
UVRUN = uv run --no-sync

# $(call preset,name): configure and build one CMake preset, Cython included
preset = $(SYNC) && $(UVRUN) cmake --preset $(1) && $(UVRUN) cmake --build --preset $(1)
test_in = ctest --test-dir cmake-build-$(1) --output-on-failure

.PHONY: sync test-cpp test-python cov-python profile-py-cpu profile-py-mem profile-py-spy env image image-if-missing hooks update-hooks shell build release windows test bench \
	asan ubsan tsan coverage memcheck helgrind drd callgrind cachegrind massif profile \
	lint fmt docs clean opt-report

env: ## Show mode, image and tool versions
	@echo "mode:    $(MODE)"
	@echo "project: $(PROJECT)   image: $(IMAGE)"
	$(call run,,clang --version | head -n 1 && cmake --version | head -n 1 && ninja --version)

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

hooks: ## Install the git hooks (run once, on the host)
	pre-commit install
	pre-commit install --hook-type commit-msg

update-hooks: image-if-missing ## Update the pre-commit hook versions
	$(call run,,pre-commit autoupdate)

shell: image-if-missing ## Open a shell in the build container
	$(call run,--tty,bash)

build: image-if-missing ## Debug build
	$(call run,,$(call preset,linux-debug))

release: image-if-missing ## Release build
	$(call run,,$(call preset,linux-release))

windows: image-if-missing ## Cross-compile to Windows (.exe)
	$(call run,,$(call preset,windows-cross))

sync: image-if-missing ## Install the Python dependencies (uv sync)
	$(call run,,$(SYNC))

test: image-if-missing ## Debug build, then the C++ and Python tests
	$(call run,,$(call preset,linux-debug) && $(call test_in,linux-debug) && $(UVRUN) pytest -v)

test-cpp: image-if-missing ## C++ tests only
	$(call run,,$(call preset,linux-debug) && $(call test_in,linux-debug))

test-python: image-if-missing ## Python tests only (builds the module first)
	$(call run,,$(call preset,linux-debug) && $(UVRUN) pytest -v)

cov-python: image-if-missing ## Python coverage (coverage.xml, htmlcov/)
	$(call run,,$(call preset,linux-debug) && $(UVRUN) pytest --cov --cov-report=term --cov-report=xml --cov-report=html)

bench: image-if-missing ## Release build and benchmarks
	$(call run,,$(call preset,linux-release) && find cmake-build-linux-release/bin -name bench_\* -type f -executable -exec {} \;)

asan: image-if-missing ## Tests under AddressSanitizer
	$(call run,,$(call preset,linux-asan) && $(call test_in,linux-asan))

ubsan: image-if-missing ## Tests under UndefinedBehaviorSanitizer
	$(call run,,$(call preset,linux-ubsan) && $(call test_in,linux-ubsan))

tsan: image-if-missing ## Tests under ThreadSanitizer
	$(call run,,$(call preset,linux-tsan) && $(call test_in,linux-tsan))

coverage: image-if-missing ## Tests with coverage (HTML report)
	$(call run,,$(call preset,linux-coverage) && $(call test_in,linux-coverage) && bash scripts/coverage.sh)

memcheck: image-if-missing ## Valgrind memcheck: all tests (BIN=name for one binary)
	$(call run,,$(call preset,linux-debug) && tools/profiler/run-memcheck.sh $(if $(filter command line,$(origin BIN)),$(BIN)))

helgrind: image-if-missing ## Valgrind helgrind: all tests (BIN=name for one binary)
	$(call run,,$(call preset,linux-debug) && tools/profiler/run-helgrind.sh $(if $(filter command line,$(origin BIN)),$(BIN)))

drd: image-if-missing ## Valgrind drd: all tests (BIN=name for one binary)
	$(call run,,$(call preset,linux-debug) && tools/profiler/run-drd.sh $(if $(filter command line,$(origin BIN)),$(BIN)))

callgrind: image-if-missing ## CPU profile of BIN
	$(call run,,$(call preset,linux-debug) && tools/profiler/run-callgrind.sh $(BIN))

cachegrind: image-if-missing ## Cache profile of BIN
	$(call run,,$(call preset,linux-debug) && tools/profiler/run-cachegrind.sh $(BIN))

massif: image-if-missing ## Heap profile of BIN
	$(call run,,$(call preset,linux-debug) && tools/profiler/run-massif.sh $(BIN))

profile: image-if-missing ## Every profiler: valgrind on BIN, then Python
	$(call run,,$(call preset,linux-debug) && $(UVRUN) bash scripts/profile.sh $(BIN))

profile-py-cpu: image-if-missing ## Python CPU profile (cProfile)
	$(call run,,$(call preset,linux-debug) && $(UVRUN) bash tools/profiler/profile-python.sh)

profile-py-mem: image-if-missing ## Python memory profile (tracemalloc)
	$(call run,,$(call preset,linux-debug) && $(UVRUN) bash tools/profiler/profile-memory.sh)

profile-py-spy: image-if-missing ## Python flame graph (py-spy)
	$(call run,,$(call preset,linux-debug) && $(UVRUN) bash tools/profiler/profile-spy.sh)

opt-report: image-if-missing ## HTML report: what the optimizer inlined, vectorized or missed
	$(call run,,$(call preset,linux-opt-report) && bash tools/profiler/opt-report.sh)

# clang-tidy reads compile_commands.json and the valgrind hook runs the tests,
# so lint builds first.
lint: image-if-missing ## Run every check (pre-commit; the same hooks as CI)
	$(call run,,$(call preset,linux-debug) && pre-commit run --all-files --show-diff-on-failure)

fmt: image-if-missing ## Format C++ and Python sources
	$(call run,,$(SYNC) && $(UVRUN) ruff check --fix . ; pre-commit run clang-format --all-files ; $(UVRUN) ruff format .)

docs: image-if-missing ## Doxygen (C++) and Sphinx (Python + C++ API)
	$(call run,,$(call preset,linux-debug) && mkdir -p docs/cpp/generated && doxygen docs/cpp/Doxyfile && $(UVRUN) sphinx-build -b html docs/python docs/python/_build/html)

clean: ## Remove generated files (builds, caches, reports)
	rm -rf cmake-build-* build bin lib .venv .cache profiles docs/cpp/generated docs/python/_build htmlcov coverage.xml .coverage .pytest_cache .ruff_cache .mypy_cache
