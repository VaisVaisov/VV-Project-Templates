#!/usr/bin/env bash
# Run a project command inside the build container.
#
# Outside a Dev Container it runs `docker run` on the project image with the
# workspace mounted at /workspace and the host uid/gid, so generated files stay
# owned by the user. Inside a Dev Container (DEVCONTAINER=true) the toolchain is
# already local, so the command runs directly - no nested Docker.
#
# Usage: run.sh [--tty] '<command>'
#
# Environment:
#   DEVCONTAINER_IMAGE   image to use (default: <project dir name>-dev)
set -euo pipefail

extra=()
while [ "$#" -gt 0 ]; do
    case "$1" in
        --tty)
            extra+=(-it)
            shift
            ;;
        *)
            break
            ;;
    esac
done

if [ "$#" -eq 0 ]; then
    echo "usage: run.sh [--tty] '<command>'" >&2
    exit 2
fi

if [ "${DEVCONTAINER:-}" = "true" ]; then
    exec bash -lc "$*"
fi

image="${DEVCONTAINER_IMAGE:-$(cat mk/image-name 2>/dev/null || echo "$(basename "$PWD")-dev")}"

if ! docker image inspect "$image" >/dev/null 2>&1; then
    echo "error: Docker image '$image' not found." >&2
    echo "Build it with:  make image" >&2
    exit 1
fi

# The container keeps its environment, Python builds and caches inside the
# project (.cache/, ignored by git), never shared with the host's ~/.cache or a
# host .venv: both store absolute paths.
exec docker run --rm --network=host \
    "${extra[@]}" \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp \
    -e UV_PROJECT_ENVIRONMENT=/workspace/.cache/venv \
    -e UV_CACHE_DIR=/workspace/.cache/uv \
    -e UV_PYTHON_INSTALL_DIR=/workspace/.cache/python \
    -e PRE_COMMIT_HOME=/workspace/.cache/pre-commit \
    -v "$PWD:/workspace" \
    -w /workspace \
    --entrypoint bash \
    "$image" -lc "$*"
