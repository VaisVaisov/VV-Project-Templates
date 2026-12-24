#!/usr/bin/env bash
# Run a project command inside the build container.
#
# Outside a Dev Container it runs `docker run` on the project image with the
# workspace mounted at /workspace and the host uid/gid, so generated files stay
# owned by the user. Inside a Dev Container (DEVCONTAINER=true) the toolchain is
# already local, so the command runs directly - no nested Docker.
#
# Usage: run.sh [--usb] [--tty] '<command>'
#   --usb   give the container the USB and serial devices (upload, monitor,
#           debug). The host needs PlatformIO's udev rules, see README.
#
# Environment:
#   DEVCONTAINER_IMAGE   image to use (default: <project dir name>-dev)
set -euo pipefail

extra=()
while [ "$#" -gt 0 ]; do
    case "$1" in
        --usb)
            # Character devices only, never --privileged: ttyUSB (188),
            # ttyACM (166), raw USB (189) and hidraw (number assigned at boot).
            extra+=(-v /dev:/dev)
            majors=(188 166 189)
            hidraw=$(awk '$2 == "hidraw" { print $1 }' /proc/devices)
            [ -n "$hidraw" ] && majors+=("$hidraw")
            for major in "${majors[@]}"; do
                extra+=(--device-cgroup-rule "c $major:* rmw")
            done
            shift
            ;;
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
    echo "usage: run.sh [--usb] [--tty] '<command>'" >&2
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

# Board platforms and toolchains are downloaded once, into the host cache.
pio_cache="${HOME}/.cache/platformio"
mkdir -p "$pio_cache"

exec docker run --rm --network=host \
    "${extra[@]}" \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp \
    -e PLATFORMIO_CORE_DIR=/tmp/platformio \
    -e PRE_COMMIT_HOME=/workspace/.cache/pre-commit \
    -v "$pio_cache:/tmp/platformio" \
    -v "$PWD:/workspace" \
    -w /workspace \
    --entrypoint bash \
    "$image" -lc "$*"
