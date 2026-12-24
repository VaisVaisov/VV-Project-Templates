#!/usr/bin/env bash
# Python CPU profiling using cProfile
# Visualize: snakeviz profiles/profile.prof

ROOT="$(git rev-parse --show-toplevel)"
mkdir -p "$ROOT/profiles"
export PYTHONPATH="$ROOT/python:$ROOT/cmake-build-linux-debug/python"

python -m cProfile -o "$ROOT/profiles/profile.prof" "$ROOT/python/main.py"

echo "Saved: profiles/profile.prof — visualize: snakeviz profiles/profile.prof"
