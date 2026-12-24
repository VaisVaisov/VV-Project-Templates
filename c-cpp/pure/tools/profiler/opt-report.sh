#!/usr/bin/env bash
# Turn the optimizer's records into an HTML report: what was inlined or
# vectorized, what was not, and why. Only your own targets are analyzed, not
# third-party libraries; there are also pages for the standard headers your code
# instantiates. Run it with: make opt-report
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
records=cmake-build-linux-opt-report/CMakeFiles
out=profiles/opt-report

rm -rf "$out"
mkdir -p "$out"
# the system Python: it has the libraries opt-viewer needs
/usr/bin/python3 /usr/lib/llvm-23/share/opt-viewer/opt-viewer.py \
    --source-dir "$PWD" --output-dir "$out" "$records"

echo "Saved: $out/index.html — open in a browser"
