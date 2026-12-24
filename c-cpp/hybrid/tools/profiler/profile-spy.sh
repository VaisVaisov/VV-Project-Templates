#!/usr/bin/env bash
# Python CPU profiling using py-spy (sampling profiler, no code changes needed)
# Output: profiles/pyspy.svg — open in browser
# Usage: ./tools/profiler/profile-spy.sh [python_script]

ROOT="$(git rev-parse --show-toplevel)"
SCRIPT="${1:-$ROOT/python/main.py}"
OUT="$ROOT/profiles/pyspy.svg"
mkdir -p "$ROOT/profiles"
export PYTHONPATH="$ROOT/python:$ROOT/cmake-build-linux-debug/python"
: >"$OUT"

py-spy record -o "$OUT" -- python "$SCRIPT"

if [ -s "$OUT" ]; then
    echo "Saved: profiles/pyspy.svg — open in browser"
else
    rm -f "$OUT"
    echo "No flame graph: py-spy took no samples (see its message above)."
    echo "A program that finishes instantly cannot be sampled."
fi
