#!/usr/bin/env bash
# Fetch, verify and run the pinned Godot editor binary.
#
# The editor is a single self-contained executable, so it is NOT installed
# system-wide: it is downloaded into a per-user cache, checked against the
# SHA-512 pinned in godot.version, and run from there. Nothing touches the host.
#
# Usage:
#   tools/godot-editor.sh path          print the binary path (downloads it if missing)
#   tools/godot-editor.sh run [args]    run the editor (extra args go to Godot)
#
# Environment:
#   GODOT_CACHE_DIR   override the cache directory
#                     (default: ${XDG_CACHE_HOME:-$HOME/.cache}/godot-pinned)
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../godot.version
. "$root/godot.version"

cache="${GODOT_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/godot-pinned}"
tag="${GODOT_VERSION}-${GODOT_CHANNEL}"
dir="$cache/$tag"

sha512_of() {
    if command -v sha512sum >/dev/null 2>&1; then
        sha512sum "$1" | cut -d' ' -f1
    else
        shasum -a 512 "$1" | cut -d' ' -f1
    fi
}

# Pick the asset for this OS and CPU. Windows users run this inside WSL2,
# which is Linux, so no native Windows asset is needed.
os="$(uname -s)"
arch="$(uname -m)"
case "$os/$arch" in
    Linux/x86_64)
        asset="linux.x86_64"; want="$GODOT_SHA512_LINUX_X86_64"
        bin_rel="Godot_v${tag}_linux.x86_64" ;;
    Linux/aarch64|Linux/arm64)
        asset="linux.arm64"; want="$GODOT_SHA512_LINUX_ARM64"
        bin_rel="Godot_v${tag}_linux.arm64" ;;
    Darwin/arm64)
        asset="macos.arm64"; want="$GODOT_SHA512_MACOS_ARM64"
        bin_rel="Godot.app/Contents/MacOS/Godot" ;;
    Darwin/x86_64)
        asset="macos.x86_64"; want="$GODOT_SHA512_MACOS_X86_64"
        bin_rel="Godot.app/Contents/MacOS/Godot" ;;
    *)
        echo "error: unsupported platform: $os/$arch" >&2
        exit 1 ;;
esac

bin="$dir/$bin_rel"

fetch() {
    local zip="Godot_v${tag}_${asset}.zip"
    local url="https://github.com/godotengine/godot/releases/download/${tag}/${zip}"
    local tmp
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' RETURN

    echo "Downloading Godot ${tag} (${asset})..." >&2
    # Progress bar only on a terminal; in CI and logs keep the output to one line.
    local progress=(-sS)
    if [ -t 2 ]; then progress=(--progress-bar); fi
    curl -fL --retry 3 "${progress[@]}" -o "$tmp/$zip" "$url" >&2

    local got
    got="$(sha512_of "$tmp/$zip")"
    if [ "$got" != "$want" ]; then
        echo "error: SHA-512 mismatch for $zip" >&2
        echo "  expected: $want" >&2
        echo "  got:      $got" >&2
        exit 1
    fi

    mkdir -p "$dir"
    unzip -q -o "$tmp/$zip" -d "$dir"
    chmod +x "$bin"
}

[ -x "$bin" ] || fetch

case "${1:-path}" in
    path)
        printf '%s\n' "$bin"
        ;;
    run)
        shift
        exec "$bin" --path "$root" "$@"
        ;;
    *)
        echo "usage: $0 {path|run [godot args]}" >&2
        exit 2
        ;;
esac
