#!/usr/bin/env bash
# Generate every template variant and check what comes out: the generator
# succeeds, no placeholder is left, the JSON parses and make can read the
# Makefile. Nothing is built. Docker is not used.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# the generator commits the new project: give it an identity of its own
export GIT_CONFIG_GLOBAL="$work/gitconfig"
git config --global user.name "smoke test"
git config --global user.email "smoke@example.invalid"
git config --global init.defaultBranch main

# only the files are checked: no container image is built (docker fails) and no
# Python environment is created (uv does nothing)
mkdir "$work/bin"
printf '#!/bin/sh\nexit 1\n' >"$work/bin/docker"
printf '#!/bin/sh\nexit 0\n' >"$work/bin/uv"
chmod +x "$work/bin/docker" "$work/bin/uv"

boards="arduino-nano arduino-pro-micro esp32-devkit esp32-s2-saola esp32-s3-devkitc \
esp32-c3-devkitm esp32-c6-devkitc esp8266-wemos-d1-mini rpi-pico stm32f411-blackpill stm32f103-bluepill"

# verilog is waiting for a rewrite: only its generation is checked
variants=("--python --pure" "--godot --pure" "--c-cpp --pure" "--c-cpp --hybrid"
    "--verilog --pure" "--verilog --pure --dev-container")
for board in $boards; do
    variants+=("--c-cpp --platformio --$board" "--c-cpp --platformio --$board --native")
done

failed=0
number=0
check() { # <flags of new-project.sh>
    number=$((number + 1))
    local project="$work/p$number" log="$work/p$number.log" problems=""
    # shellcheck disable=SC2086 # the flags are words on purpose
    if ! PATH="$work/bin:$PATH" "$root/new-project.sh" $1 "$project" >"$log" 2>&1 </dev/null; then
        echo "FAIL $1: the generator failed"
        tail -n 5 "$log"
        failed=1
        return
    fi
    if grep -rIl -E '@[A-Z][A-Z_]+@' "$project" --exclude-dir=.git --exclude-dir=libraries >/dev/null; then
        problems+=" placeholder-left"
    fi
    while IFS= read -r -d '' file; do
        python3 -c 'import json, re, sys; json.loads(re.sub(r"(?m)^\s*//.*$", "", open(sys.argv[1]).read()))' "$file" \
            >/dev/null 2>&1 || problems+=" bad-json:${file#"$project"/}"
    done < <(find "$project" -name '*.json' -not -path '*/libraries/*' -print0)
    for link in CLAUDE.md QWEN.md AGENTS.md; do
        [ -L "$project/$link" ] && [ -e "$project/$link" ] || problems+=" link:$link"
    done
    [ "$(git -C "$project" branch --show-current)" = main ] || problems+=" branch"
    [ -z "$(git -C "$project" status --porcelain)" ] || problems+=" uncommitted-files"

    local dev="$project/.devcontainer"
    case " $1 " in
        *" --no-container "*)
            [ ! -e "$dev" ] || problems+=" has-.devcontainer"
            if [ -f "$project/.vscode/tasks.json" ] && grep -q 'run\.sh' "$project/.vscode/tasks.json"; then
                problems+=" tasks-use-the-container"
            fi
            ;;
        *" --dev-container "*)
            [ -f "$dev/devcontainer.json" ] || problems+=" no-devcontainer.json"
            ;;
        *)
            [ -f "$dev/Dockerfile" ] && [ -x "$dev/run.sh" ] || problems+=" no-build-container"
            [ ! -f "$dev/devcontainer.json" ] || problems+=" unexpected-devcontainer.json"
            ;;
    esac
    case " $1 " in
        *" --no-vscode "*)
            [ ! -e "$project/.vscode" ] || problems+=" has-.vscode"
            if [ -f "$dev/devcontainer.json" ] && grep -q customizations "$dev/devcontainer.json"; then
                problems+=" customizations-left"
            fi
            ;;
    esac

    if [ -f "$project/Makefile" ]; then
        make -C "$project" help >/dev/null 2>&1 || problems+=" make-help"
    fi
    if [ -n "$problems" ]; then
        echo "FAIL $1:$problems"
        failed=1
    else
        echo "OK   $1"
    fi
}

for variant in "${variants[@]}"; do
    check "$variant"
done
# the editor and container flags change which files are kept
for flags in "--dev-container" "--no-vscode" "--no-container" "--no-vscode --dev-container"; do
    check "--python --pure $flags"
    check "--c-cpp --platformio --rpi-pico --native $flags"
done

# flags that contradict each other must be refused, leaving nothing behind
for flags in "--godot --pure --no-container --dev-container" "--c-cpp --platformio --rpi-pico --arduino --native" \
    "--python --pure --native"; do
    number=$((number + 1))
    # shellcheck disable=SC2086
    if PATH="$work/bin:$PATH" "$root/new-project.sh" $flags "$work/refused" >/dev/null 2>&1 </dev/null ||
        [ -e "$work/refused" ]; then
        echo "FAIL accepted conflicting flags: $flags"
        failed=1
    else
        echo "OK   refused: $flags"
    fi
    rm -rf "$work/refused"
done

# a folder Docker would not accept as a name: spaces, Cyrillic, capitals
odd="$work/Аппаратные интерфейсы/Метеостанция (v2)"
mkdir -p "$(dirname "$odd")"
for flags in "--python --pure" "--godot --pure" "--c-cpp --pure"; do
    rm -rf "$odd"
    number=$((number + 1))
    problems=""
    # shellcheck disable=SC2086 # the flags are words on purpose
    if ! PATH="$work/bin:$PATH" "$root/new-project.sh" $flags --dev-container "$odd" >"$work/odd.log" 2>&1 </dev/null; then
        problems=" the-generator-failed"
        tail -n 5 "$work/odd.log"
    else
        [ "$(cat "$odd/mk/image-name")" = "meteostantsiya-v2-dev" ] || problems+=" image-name:$(cat "$odd/mk/image-name")"
        grep -q -- "-t meteostantsiya-v2-dev " <<<"$(make -C "$odd" -n image DEVCONTAINER=false 2>/dev/null)" ||
            problems+=" make-image"
        grep -q 'source=meteostantsiya-v2-' "$odd/.devcontainer/devcontainer.json" || problems+=" volume-names"
        # names that end up inside code must be plain
        if grep -qP '[^\x00-\x7F]' <<<"$(grep -hE '^name = |^project\(|add_executable\(' "$odd"/pyproject.toml "$odd"/CMakeLists.txt 2>/dev/null)"; then
            problems+=" name-in-code"
        fi
    fi
    if [ -n "$problems" ]; then
        echo "FAIL odd folder name, $flags:$problems"
        failed=1
    else
        echo "OK   odd folder name, $flags"
    fi
done

echo "checked $number variants"
exit $failed
