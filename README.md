# VV Project Templates

<div align="center">

![License](https://img.shields.io/badge/license-MIT-E91E63?style=for-the-badge&labelColor=0D1117)
![Stars](https://img.shields.io/github/stars/VaisVaisov/VV-Project-Templates?style=for-the-badge&labelColor=0D1117&color=E91E63&logo=github&logoColor=white)
![Last Commit](https://img.shields.io/github/last-commit/VaisVaisov/VV-Project-Templates?style=for-the-badge&labelColor=0D1117&color=00BCD4&logo=git&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Linux%20%7C%20WSL2-00BCD4?style=for-the-badge&labelColor=0D1117)

**Ready-to-use project templates with Docker build containers**

*Debian 13 · one `make` interface · AI coding agents in the Dev Container*

[Templates](#available-templates) • [Quick Start](#quick-start) • [Installation](#installation) • [Dev Containers](#containers) • [CI/CD](#code-quality--cicd) • [PlatformIO](#platformio-templates) • [Features](#features--how-to-use)

**[🇷🇺 Русский](README.ru.md)**

</div>

---

## What is this?

A collection of project templates that let you start developing in minutes. One
script creates a project whose build environment, checks, CI and editor setup are
already in place. The environment is a Debian 13 container, the same on any
machine.

### Why use this?

- 🚀 **Little to install**: Docker, git and Python 3. Compilers, SDKs and linters live in the container
- 🛠️ **One interface**: `make build`, `make test`, `make lint` in the terminal, in VS Code tasks and in CI
- 🧩 **The editor is optional**: VS Code gets tasks and a Dev Container, everything also works without it
- 🤖 **AI-ready**: Claude Code and Qwen Code in every Dev Container
- 🔒 **Quality gates**: pre-commit hooks catch issues before they reach the repository
- ⚙️ **CI/CD included**: GitHub Actions for linting, building, testing, coverage, docs and releases
- 📌 **Pinned downloads**: what is fetched outside the package manager is checked by SHA-256 or taken at a fixed commit
- 📝 **Conventional Commits**: commitlint enforces the commit message format

---

## Available Templates

### C/C++ (`c-cpp/`)

| Template | Description |
| --- | --- |
| `pure` | C++20 / C11 with Clang 23, CMake, Ninja, GoogleTest, Google Benchmark, sanitizers, Valgrind, coverage, Doxygen, cross-compile to Windows |
| `hybrid` | C/C++ + Python/Cython in one project, Sphinx + ReadTheDocs |
| `platformio/` | Embedded development (AVR, ESP32, ESP8266, Pico, STM32) with a simulator |

### Python (`python/`)

| Template | Description |
| --- | --- |
| `pure` | Python 3.15 with uv, pytest, ruff, mypy, profilers, Sphinx + ReadTheDocs |

### Godot (`godot/`)

| Template | Description |
| --- | --- |
| `pure` | Godot 4.8 with GUT tests, gdtoolkit, headless export for Linux and Windows |

### Verilog / FPGA (`verilog/`)

> **Temporarily not working.** The templates went through breaking changes, and the Verilog
> template has not been moved over yet. It is going to be rewritten on a FOSS toolchain.

### PlatformIO Devices (`c-cpp/platformio/`)

| Device flag | Board | Architecture |
| --- | --- | --- |
| `--arduino-nano` | Arduino Nano | ATmega328P (AVR) |
| `--arduino-pro-micro` | Arduino Pro Micro | ATmega32U4 (AVR, USB HID) |
| `--esp32-devkit` | ESP32 DevKit V1 | Xtensa LX6, WiFi + BT |
| `--esp32-s2-saola` | ESP32-S2 Saola | Xtensa LX7, USB OTG |
| `--esp32-s3-devkitc` | ESP32-S3 DevKitC | Xtensa LX7, AI+IoT |
| `--esp32-c3-devkitm` | ESP32-C3 DevKitM | RISC-V, WiFi + BT |
| `--esp32-c6-devkitc` | ESP32-C6 DevKitC | RISC-V, WiFi 6 + Zigbee |
| `--esp8266-wemos-d1-mini` | Wemos D1 Mini | ESP8266, WiFi |
| `--rpi-pico` | Raspberry Pi Pico | RP2040, ARM Cortex-M0+ |
| `--stm32f411-blackpill` | STM32F411 Black Pill | Cortex-M4, 100 MHz |
| `--stm32f103-bluepill` | STM32F103 Blue Pill | Cortex-M3, 72 MHz |

Which simulator runs which board is in [Simulation](#simulation).

---

## Quick Start

### Linux

```bash
# Clone anywhere you like
git clone https://github.com/VaisVaisov/VV-Project-Templates.git ~/VV-Project-Templates

# Create a symlink in ~/.local/bin
ln -s ~/VV-Project-Templates/new-project.sh ~/.local/bin/new-project

# Create a new project
new-project --c-cpp --pure ~/Projects/my_cpp_app
new-project --python --pure ~/Projects/my_python_app
new-project --c-cpp --hybrid ~/Projects/my_hybrid_app
new-project --godot --pure ~/Projects/my_game
new-project --c-cpp --platformio --esp32-devkit ~/Projects/sensor_node
```

### Windows (WSL2)

On Windows everything runs through WSL2. Install
[WSL2](https://learn.microsoft.com/en-us/windows/wsl/install), let Docker Desktop
use it, then run the same commands **inside WSL2**:

```bash
git clone https://github.com/VaisVaisov/VV-Project-Templates.git ~/VV-Project-Templates
ln -s ~/VV-Project-Templates/new-project.sh ~/.local/bin/new-project
new-project --c-cpp --pure ~/Projects/my_cpp_app
```

Keep the projects in the WSL2 file system, not on `/mnt/c`: builds are much faster.

### After creating a project

```bash
cd ~/Projects/my_cpp_app
make help      # every command of this project
make test      # build and run the tests
make lint      # all checks
make hooks     # install the git hooks (once, needs pre-commit on the host)
```

By default a project is created in **build-only container** mode: the image
`<project>-dev` is built right away and every `make` target runs in it. Pass
`--dev-container` to also get `devcontainer.json` and open the project with
"Reopen in Container".

---

## Usage Reference

```text
new-project [--help] <language> <type> [device] <path>

Language:
  --c-cpp            C/C++ project
  --python           Python project
  --godot            Godot 4 game
  --verilog          Verilog / FPGA project (temporarily not working)

Type:
  --pure             Pure C/C++, Python, Godot or Verilog project
  --hybrid           C/C++ + Python/Cython          (--c-cpp only)
  --platformio       Embedded development            (--c-cpp only)

PlatformIO framework:
  --arduino          Arduino framework (default)
  --native           The vendor's own SDK, without Arduino, in C

PlatformIO devices:
  --arduino-nano, --arduino-pro-micro
  --esp32-devkit, --esp32-s2-saola, --esp32-s3-devkitc,
  --esp32-c3-devkitm, --esp32-c6-devkitc
  --esp8266-wemos-d1-mini
  --rpi-pico
  --stm32f411-blackpill, --stm32f103-bluepill

Options:
  --dev-container      Generate a Dev Container (.devcontainer/devcontainer.json)
  --no-dev-container   Build-only container, no Dev Container (default)
  --no-vscode          Remove VS Code specifics (.vscode/, customizations.vscode)
  --no-container       No Docker: drop .devcontainer/ and run tasks on the host
  --host-network       Build the image with --network=host (default)
  --no-host-network    Build the image with the default Docker network
  --help, -h           Show help and exit
```

> **`--no-container`:** the project is generated without Docker at all. `make`
> runs the tools installed on the host, so the whole toolchain has to be there.

> **Folder names:** the project folder can be called anything. Where Docker or a
> build file cannot take the name (spaces, Cyrillic), a transliterated form is
> used: `Умная теплица` becomes `umnaya-teplitsa`, `Метеостанция (v2)` becomes
> `meteostantsiya-v2`.

---

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/VaisVaisov/VV-Project-Templates.git ~/VV-Project-Templates
```

### 2. Create a symlink

```bash
ln -s ~/VV-Project-Templates/new-project.sh ~/.local/bin/new-project
```

> `new-project.sh` is executable after cloning. If not: `chmod +x new-project.sh`

### 3. Prerequisites

| Tool | Linux | Windows |
| --- | --- | --- |
| **Docker** | Required — [docker.com](https://www.docker.com/) | Required — [Docker Desktop](https://www.docker.com/products/docker-desktop/) |
| **Git**, **Python 3**, **bash** | Required | Required — inside WSL2 |
| **WSL2** | — | Required — [install guide](https://learn.microsoft.com/en-us/windows/wsl/install) + the **WSL** extension in VS Code |
| **VS Code** | Optional — [code.visualstudio.com](https://code.visualstudio.com/) | Optional |
| **Dev Containers extension** | Only with `--dev-container` | Only with `--dev-container` |
| **pre-commit** | Only for `make hooks` | Only for `make hooks` |
| **uv** | Only for Python projects with `--no-container` — [astral.sh/uv](https://astral.sh/uv) | the same, inside WSL2 |

Linux is what gets tested. macOS is not tested: the script expects GNU tools.

---

## Project Structure

```text
VV-Project-Templates/
├── .devcontainer/              # Container for working on the templates themselves
├── .github/
│   ├── workflows/              # CI of this repository
│   └── dependabot.yml          # Automated dependency updates
├── c-cpp/
│   ├── pure/                   # Pure C/C++ template
│   │   ├── .devcontainer/      # Dockerfile + run.sh + devcontainer.json
│   │   ├── .github/            # ci.yml, release.yml, issue templates
│   │   ├── .vscode/
│   │   ├── benchmarks/         # Google Benchmark example
│   │   ├── docs/               # Doxygen
│   │   ├── scripts/            # coverage, profiling
│   │   ├── test/               # GoogleTest
│   │   ├── tools/profiler/     # Valgrind, optimizer report
│   │   └── Makefile
│   ├── hybrid/                 # C/C++ + Python/Cython: the above plus
│   │   ├── cython/             # the bridge
│   │   └── python/
│   └── platformio/             # Embedded templates
│       ├── devcontainers/      # one Dockerfile for every board
│       ├── scripts/sim.sh      # simulation and debugging in a simulator
│       ├── src/                # the Arduino example
│       ├── native/             # the examples without Arduino
│       └── arduino/ esp32/ esp8266/ pico/ stm32/   # per family
├── python/pure/                # Python template
├── godot/pure/                 # Godot template
├── verilog/pure/               # Verilog template (waiting for a rewrite)
├── meta-template/              # Skeleton for a new template; common.mk and
│                               # gh-login.sh are shared with generated projects
├── tests/smoke.sh              # Generates every variant and checks it
├── Makefile                    # make lint, make smoke
└── new-project.sh              # The generator
```

---

## Containers

Every template builds on **Debian 13 (slim)** in stages: the build stage holds the
toolchain (`make` uses it), the Dev Container stage adds the tools for working by
hand.

### What the Dev Container adds

- **Shell**: Zsh with Oh My Zsh + Powerlevel10k
- **Editor**: Neovim
- **VCS**: Git, git-delta, GitHub CLI
- **AI agents**: Claude Code, Qwen Code
- **Docker**: Docker CLI and lazydocker, using the host's Docker (no privileged container)

### GitHub sign-in

When the container is created you are asked whether to sign in to GitHub. The
login stays in a Docker volume of that project; nothing from the host's
`~/.config/gh` is mounted.

- Signed in: `git` uses this login for github.com.
- Skipped: VS Code forwards the host's git credentials, as it normally does.

Removing the project folder does not remove the volume with the login.

### Toolchains

| Template | In the build container |
| --- | --- |
| C/C++ | Clang 23, LLD, LLDB, GDB, CMake 4.5, Ninja 1.13, cppcheck, Valgrind, lcov, Doxygen, MinGW-w64, pre-commit |
| Hybrid | the same plus Python 3.15 and uv |
| Python | Python 3.15, uv, pre-commit |
| Godot | Godot 4.8, export templates (export stage), pre-commit |
| PlatformIO | PlatformIO Core 6.2, cppcheck, gdb-multiarch, LabWired, plus what the board needs: QEMU, simavr, Pico SDK, ST-Link tools, picotool |

Python packages (pytest, ruff, mypy, Sphinx, Cython) are not baked into the image:
uv installs them from `pyproject.toml`, pinned by `uv.lock`.

---

## VS Code Extensions

Dev Containers install the extensions; without Docker they are offered as
recommendations.

### Common (all templates)

| Category | Extension | Purpose |
| --- | --- | --- |
| **AI** | Claude Code | AI agent (CLI + VS Code) |
| **Containers** | Dev Containers, Docker, Container Tools | Container management |
| **Git** | GitLens | Blame, history |
| | Git Graph | Visual commit graph |
| | GitHub Pull Requests | Pull requests and issues |
| **Code Quality** | Better Comments | Colorful TODO/FIXME/NOTE comments |
| | Code Spell Checker | Spelling in code and comments |
| **Running** | Code Runner | Quick code execution |
| **Markdown** | Markdown All in One, markdownlint, Markdown Table, Markdown Converter | Writing and exporting |
| **Formats** | YAML (Red Hat), JSON (Meezilla) | YAML and JSON editing |

### By template

- **C/C++** — C/C++ Tools, clangd, CMake Tools, CodeLLDB
- **Python** — Python, Pylance, debugpy, Ruff, Python Envs, autoDocstring, Django, Jinja and helpers
- **Hybrid** — the C/C++ and Python sets together
- **Godot** — godot-tools
- **PlatformIO** — PlatformIO IDE, C/C++ Tools (the Pico with `--native` gets CMake Tools instead of PlatformIO IDE)

---

## Code Quality & CI/CD

### Pre-commit Hooks

`make lint` runs every hook, the same set as CI. `make hooks` installs them as git
hooks on the host; a Dev Container does it on creation.

| Projects | Hooks |
| --- | --- |
| C/C++ | clang-format, clang-tidy, cppcheck, shellcheck, Valgrind memcheck |
| Python | ruff, ruff-format, mypy, shellcheck |
| Hybrid | the C/C++ and Python hooks together |
| Godot | gdlint, gdformat, shellcheck |
| PlatformIO | clang-format, cppcheck |
| All | commitlint ([Conventional Commits](https://www.conventionalcommits.org/)), detect-secrets, YAML validation, large files, trailing whitespace, end of file, merge conflicts, line endings |

> If a hook fails, the commit is blocked until the issue is fixed.

### GitHub Actions

Every template has `.github/workflows/ci.yml` (push and pull request); all but
PlatformIO also have `release.yml` (on `v*` tags). The runner only calls Docker and
`make`, so CI runs exactly what you run. Actions are pinned to commit SHAs.

| Template | Jobs |
| --- | --- |
| C/C++ | lint; debug and release build, tests, benchmarks, Windows cross-compile; ASan, UBSan, TSan; Valgrind; coverage report and Doxygen on GitHub Pages |
| Hybrid | the same plus the Python side on 3.12–3.15 |
| Python | lint; tests on 3.12–3.15; Trivy (CVE scan); coverage, badge and Sphinx on GitHub Pages |
| Godot | lint; tests |
| PlatformIO | lint; build and simulate; static analysis |

Releases use [git-cliff](https://git-cliff.org/) for the changelog and attach the
build results to a GitHub Release.

### ReadTheDocs (Python and Hybrid)

Connect the repository at [readthedocs.org](https://readthedocs.org); it finds
`.readthedocs.yaml` and builds every push, with versions.

### Dependabot

`.github/dependabot.yml` of this repository opens pull requests weekly for the
GitHub Actions versions and pre-commit hook revisions of the templates.

### AI Agent Context

Every project gets a `<name>.md` file: architecture, stack, commands and rules for
AI agents. `CLAUDE.md`, `QWEN.md` and `AGENTS.md` are symlinks to it.

---

## PlatformIO Templates

### Arduino or the vendor's SDK

```bash
new-project --c-cpp --platformio --esp32-devkit ~/Projects/blink            # Arduino
new-project --c-cpp --platformio --esp32-devkit --native ~/Projects/blink   # ESP-IDF, in C
```

| Boards | `--arduino` | `--native` |
| --- | --- | --- |
| Arduino Nano, Pro Micro | Arduino | avr-libc |
| ESP32 family | Arduino | ESP-IDF |
| Wemos D1 Mini | Arduino | ESP8266 RTOS SDK |
| STM32 | Arduino | STM32Cube HAL |
| Raspberry Pi Pico | Arduino | Pico SDK (a CMake project, no `platformio.ini`) |

The example is written in C with `--native`; **if you want C++, just rename
`main.c` to `main.cpp`.** The commands are the same in both variants.

### Commands

| Command | What it does |
| --- | --- |
| `make build` | build the firmware (`V=1` shows the full compiler commands) |
| `make sim` | run it in a simulator and check serial output and the blink pin |
| `make debug-in-sim` | GDB on the simulated board |
| `make upload` / `make monitor` / `make flash` | flash, serial monitor, both |
| `make debug` | GDB on the real board (needs a debug probe) |
| `make test` | unit tests on the connected board |
| `make check` / `make size` | static analysis, firmware size |
| `make devices` / `make update` | list ports, update libraries |

`pio` itself is available in `make shell` and in the Dev Container terminal.

### Simulation

| Device flag | `make sim`, Arduino | `make sim`, native | `make debug-in-sim` |
| --- | --- | --- | --- |
| `--arduino-nano` | LabWired | LabWired | simavr |
| `--arduino-pro-micro` | LabWired | LabWired | simavr |
| `--esp32-devkit` | LabWired | QEMU | QEMU |
| `--esp32-s2-saola` | LabWired | — | — |
| `--esp32-s3-devkitc` | LabWired | LabWired | QEMU |
| `--esp32-c3-devkitm` | LabWired | LabWired | QEMU |
| `--esp32-c6-devkitc` | LabWired | QEMU | QEMU |
| `--esp8266-wemos-d1-mini` | LabWired | — | — |
| `--rpi-pico` | LabWired | LabWired | LabWired |
| `--stm32f411-blackpill` | LabWired | LabWired | LabWired |
| `--stm32f103-bluepill` | LabWired | LabWired | LabWired |

"—" means no simulator runs it; the command says why. Building and flashing work.

All three simulators are open source:
[LabWired](https://github.com/w1ne/labwired-core),
[simavr](https://github.com/buserror/simavr),
[Espressif's QEMU](https://github.com/espressif/qemu). A simulator checks your
program against its model of the chip: it does not check wiring, power or real
sensors. QEMU checks the serial output only, not the pins.

ESP32-S2, S3, C3 and C6 boot through Espressif's mask ROM. The image downloads it
from [espressif/esp-rom-elfs](https://github.com/espressif/esp-rom-elfs); it is
not stored in this repository.

### Uploading and debugging a real board

The container gets the USB and serial devices only; it does not run privileged.
The **host** needs PlatformIO's
[udev rules](https://docs.platformio.org/en/latest/core/installation/udev-rules.html):

```bash
curl -fsSL https://raw.githubusercontent.com/platformio/platformio-core/develop/platformio/assets/system/99-platformio-udev.rules |
    sudo tee /etc/udev/rules.d/99-platformio-udev.rules
sudo udevadm control --reload-rules && sudo udevadm trigger
```

The upload protocol is chosen in `platformio.ini`, where the alternatives are
listed as comments:

| Boards | Default | Alternatives |
| --- | --- | --- |
| Arduino AVR | bootloader over USB | `usbasp`, `usbtiny` |
| ESP32, ESP8266 | `esptool` (USB UART) | `espota` (over the air), `esp-prog` (JTAG, ESP32) |
| STM32 | `stlink` | `dfu` (USB, hold BOOT0), `jlink`, `blackmagic` |
| Pico | `picotool` / BOOTSEL | a debug probe |

Probes for `make debug`: ST-Link for STM32; a CMSIS-DAP probe (Raspberry Pi Debug
Probe or a second Pico) for the Pico with `--native`.

### Good to know

- **Board platforms are pinned** in `platformio.ini` (for example
  `espressif32@9.0.0`), so a project builds the same way later. Change the number
  when you want a newer one.
- **The first build downloads toolchains**, several gigabytes for ESP32 boards.
  They are cached in `~/.cache/platformio`; Dev Containers share the
  `vv-platformio` volume.
- **`sdkconfig.<board>`** appears on the first ESP-IDF build. Commit it: these are
  the project's settings (`pio run -t menuconfig` changes them).

---

## Features & How to Use

### Tests

#### C/C++ (GoogleTest)

```bash
make test                      # debug build + ctest
make shell                     # inside it, for a single test:
ctest --test-dir cmake-build-linux-debug -R greeting --output-on-failure
```

Every `test/cpp/test_*.cpp` is built and run on its own: add a file, no changes to
`CMakeLists.txt`. The code in `src/` (all but `main.cpp`) is a library that the
program, the tests and the benchmarks link to.

#### Python (pytest)

```bash
make test                      # all tests
make shell                     # inside it, for one file or test:
uv run pytest test/python/test_main.py -v
```

Test files are `test/python/test_*.py` and are found automatically.

#### Godot (GUT)

```bash
make test
```

---

### Code Coverage

```bash
make coverage      # C/C++: cmake-build-linux-coverage/coverage-html/index.html
make cov           # Python: htmlcov/index.html and coverage.xml
make cov-python    # Hybrid: the Python side
make badge         # Python: a coverage badge from coverage.xml
```

The HTML report shows coverage per file, function and line.

---

### Google Benchmark

Measures the performance of individual functions with nanosecond precision.

```bash
make bench         # release build, runs every bench_* binary
make shell         # inside it, for a filter or JSON output:
cmake-build-linux-release/bin/bench_example --benchmark_filter=BM_MyFunction
cmake-build-linux-release/bin/bench_example --benchmark_out=results.json --benchmark_out_format=json
```

Every `benchmarks/bench_*.cpp` becomes a program of its own, with no changes to
`CMakeLists.txt`.

---

### Sanitizers

Compiler instrumentation that detects runtime errors.

```bash
make asan          # AddressSanitizer: out-of-bounds, use-after-free, double free, leaks
make ubsan         # UndefinedBehaviorSanitizer: integer overflow, bad shifts, null dereference
make tsan          # ThreadSanitizer: data races
```

> Sanitizers are not combined: each target builds and runs separately, and in CI
> they are parallel jobs.

There is no MemorySanitizer target: it needs an instrumented C++ standard library,
which Debian does not ship. Use `make memcheck` for uninitialized memory.

---

### Valgrind

Analyses a normal debug binary, no instrumentation needed.

```bash
make memcheck                  # all tests: bad accesses, leaks, uninitialized memory
make helgrind                  # data races
make drd                       # data races, faster and less precise
make memcheck BIN=my_binary    # one binary
```

> **When to use what:** sanitizers are faster and convenient while developing;
> Valgrind is for a final check or when rebuilding is not an option.

---

### C++ Profiling

```bash
make callgrind BIN=my_binary   # CPU time and call graph  -> profiles/callgrind.out
make cachegrind BIN=my_binary  # cache misses             -> profiles/cachegrind.out
make massif BIN=my_binary      # heap usage over time     -> profiles/massif.out
make profile                   # all of the above
make opt-report                # what the optimizer inlined, vectorized or missed
                               #                          -> profiles/opt-report/
```

`callgrind.out` opens in [speedscope.app](https://speedscope.app) as an
interactive flame graph.

---

### Python Profiling

| Python | Hybrid | Output |
| --- | --- | --- |
| `make profile-cpu` | `make profile-py-cpu` | `profiles/profile.prof` (cProfile; view with snakeviz) |
| `make profile-mem` | `make profile-py-mem` | `profiles/memory_stats.txt` (tracemalloc, top allocations) |
| `make profile-spy` | `make profile-py-spy` | `profiles/pyspy.svg` (py-spy flame graph) |

`make profile` runs all of them.

---

### Godot

```bash
make edit          # open the editor on the host (downloads the pinned Godot once)
make run           # run the game
make import        # re-import the assets
make export        # headless export for Linux and Windows into build/
```

---

### Documentation

```bash
make docs
```

| Template | Built with | Open |
| --- | --- | --- |
| C/C++ | Doxygen | `docs/cpp/generated/html/index.html` |
| Python | Sphinx + furo | `docs/python/_build/html/index.html` |
| Hybrid | Doxygen + Sphinx with Breathe (one site) | `docs/python/_build/html/index.html` |

Document C/C++ code with comments:

```cpp
/// @brief Computes the sum of two numbers
/// @param a first operand
/// @param b second operand
/// @return sum of a and b
int add(int a, int b);
```

CI publishes the documentation to GitHub Pages on every push to `main`.

---

## Working on the Templates

```bash
make lint     # shellcheck and the basic checks
make smoke    # generate every template and flag variant and check the result
```

The repository has its own Dev Container. CI runs the two commands above and then
builds one real project of each kind.

---

## License

**MIT License** — Copyright © 2025–2027 Vais Vaisov. See [LICENSE](LICENSE).

---

## Contributing

Contributions are welcome! Read [CONTRIBUTING.md](.github/CONTRIBUTING.md) and feel free to open an issue or submit a Pull Request.

---

<div align="center">

*IT Project Templates — from zero to coding in minutes*

</div>
