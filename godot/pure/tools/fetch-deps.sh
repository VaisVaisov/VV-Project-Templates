#!/usr/bin/env bash
# Fetch dev-only addons (GUT) at the commit pinned in godot.version.
#
# Runs on the HOST and only downloads. The addon code is executed solely inside
# the network-less test container (see Makefile: `make test`).
# Idempotent: does nothing when addons/gut/ is already at the pinned commit.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../godot.version
. "$root/godot.version"

dest="$root/addons/gut"
stamp="$dest/.pinned-commit"

if [ -f "$stamp" ] && [ "$(cat "$stamp")" = "$GUT_COMMIT" ]; then
    exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "Fetching GUT ${GUT_VERSION}..." >&2
git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v${GUT_VERSION}" \
    https://github.com/bitwes/Gut.git "$tmp/gut"

got="$(git -C "$tmp/gut" rev-parse HEAD)"
if [ "$got" != "$GUT_COMMIT" ]; then
    echo "error: GUT tag v${GUT_VERSION} points at an unexpected commit" >&2
    echo "  expected: $GUT_COMMIT" >&2
    echo "  got:      $got" >&2
    exit 1
fi

rm -rf "$dest"
mkdir -p "$root/addons"
cp -R "$tmp/gut/addons/gut" "$dest"
printf '%s\n' "$GUT_COMMIT" > "$stamp"
echo "GUT ${GUT_VERSION} installed in addons/gut" >&2
