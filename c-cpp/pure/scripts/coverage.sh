#!/usr/bin/env bash
# Collect coverage from the linux-coverage build and write an HTML report.
# Run it with: make coverage
set -euo pipefail

cd "$(git rev-parse --show-toplevel)/cmake-build-linux-coverage"

# Clang writes gcov data that the GCC gcov cannot read: use llvm-cov.
gcov_tool="$PWD/llvm-gcov"
printf '#!/bin/sh\nexec llvm-cov gcov "$@"\n' >"$gcov_tool"
chmod +x "$gcov_tool"

lcov --capture --directory . --gcov-tool "$gcov_tool" --output-file coverage.info \
    --ignore-errors mismatch,inconsistent,format,unsupported
# keep only your own sources
lcov --remove coverage.info '/usr/*' '*/libraries/*' '*/_deps/*' '*/test/*' \
    --output-file coverage.info --ignore-errors unused,inconsistent,format,unsupported
lcov --list coverage.info --ignore-errors inconsistent,format,unsupported,category
genhtml coverage.info --output-directory coverage-html --ignore-errors inconsistent,format,unsupported,category
