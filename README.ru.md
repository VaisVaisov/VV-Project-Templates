# VV Project Templates

<div align="center">

![License](https://img.shields.io/badge/license-MIT-E91E63?style=for-the-badge&labelColor=0D1117)
![Stars](https://img.shields.io/github/stars/VaisVaisov/VV-Project-Templates?style=for-the-badge&labelColor=0D1117&color=E91E63&logo=github&logoColor=white)
![Last Commit](https://img.shields.io/github/last-commit/VaisVaisov/VV-Project-Templates?style=for-the-badge&labelColor=0D1117&color=00BCD4&logo=git&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Linux%20%7C%20WSL2-00BCD4?style=for-the-badge&labelColor=0D1117)

**Готовые шаблоны проектов с Docker-контейнерами для сборки**

*Debian 13 · один интерфейс через `make` · ИИ-агенты в Dev Container*

[Шаблоны](#доступные-шаблоны) • [Быстрый старт](#быстрый-старт) • [Установка](#установка) • [Контейнеры](#контейнеры) • [CI/CD](#качество-кода-и-cicd) • [PlatformIO](#шаблоны-platformio) • [Возможности](#возможности-и-как-ими-пользоваться)

**[🇬🇧 English](README.md)**

</div>

---

## Что это?

Набор шаблонов, с которыми разработку можно начать за несколько минут. Один
скрипт создаёт проект, в котором уже настроены окружение для сборки, проверки, CI
и редактор. Окружение — это контейнер Debian 13, одинаковый на любой машине.

### Зачем это нужно?

- 🚀 **Ставить почти ничего не надо**: Docker, git и Python 3. Компиляторы, SDK и линтеры живут в контейнере
- 🛠️ **Один интерфейс**: `make build`, `make test`, `make lint` — в терминале, в тасках VS Code и в CI
- 🧩 **Редактор не обязателен**: для VS Code есть таски и Dev Container, но всё работает и без него
- 🤖 **Готово для ИИ**: Claude Code и Qwen Code в каждом Dev Container
- 🔒 **Контроль качества**: pre-commit-хуки ловят проблемы до того, как они попадут в репозиторий
- ⚙️ **CI/CD в комплекте**: GitHub Actions для проверок, сборки, тестов, покрытия, документации и релизов
- 📌 **Закреплённые загрузки**: всё, что качается не из пакетного менеджера, проверяется по SHA-256 или берётся с конкретного коммита
- 📝 **Conventional Commits**: commitlint следит за форматом сообщений коммитов

---

## Доступные шаблоны

### C/C++ (`c-cpp/`)

| Шаблон | Описание |
| --- | --- |
| `pure` | C++20 / C11 с Clang 23, CMake, Ninja, GoogleTest, Google Benchmark, санитайзерами, Valgrind, покрытием, Doxygen и кросс-сборкой под Windows |
| `hybrid` | C/C++ + Python/Cython в одном проекте, Sphinx + ReadTheDocs |
| `platformio/` | Встраиваемая разработка (AVR, ESP32, ESP8266, Pico, STM32) с симулятором |

### Python (`python/`)

| Шаблон | Описание |
| --- | --- |
| `pure` | Python 3.15 с uv, pytest, ruff, mypy, профайлерами, Sphinx + ReadTheDocs |

### Godot (`godot/`)

| Шаблон | Описание |
| --- | --- |
| `pure` | Godot 4.8 с тестами GUT, gdtoolkit и экспортом без редактора под Linux и Windows |

### Verilog / FPGA (`verilog/`)

> **Временно не работает.** В шаблонах прошли ломающие изменения (breaking changes), а шаблон
> Verilog на новую схему ещё не переведён. Он будет переписан заново, на FOSS-инструментах.

### Платы PlatformIO (`c-cpp/platformio/`)

| Флаг платы | Плата | Архитектура |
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
| `--stm32f411-blackpill` | STM32F411 Black Pill | Cortex-M4, 100 МГц |
| `--stm32f103-bluepill` | STM32F103 Blue Pill | Cortex-M3, 72 МГц |

Какой симулятор запускает какую плату — в разделе [Симуляция](#симуляция).

---

## Быстрый старт

### Linux

```bash
# Клонируй куда удобно
git clone https://github.com/VaisVaisov/VV-Project-Templates.git ~/VV-Project-Templates

# Ссылка в ~/.local/bin
ln -s ~/VV-Project-Templates/new-project.sh ~/.local/bin/new-project

# Создай проект
new-project --c-cpp --pure ~/Projects/my_cpp_app
new-project --python --pure ~/Projects/my_python_app
new-project --c-cpp --hybrid ~/Projects/my_hybrid_app
new-project --godot --pure ~/Projects/my_game
new-project --c-cpp --platformio --esp32-devkit ~/Projects/sensor_node
```

### Windows (WSL2)

В Windows всё работает через WSL2. Установи
[WSL2](https://learn.microsoft.com/ru-ru/windows/wsl/install), включи его
использование в Docker Desktop и выполняй те же команды **внутри WSL2**:

```bash
git clone https://github.com/VaisVaisov/VV-Project-Templates.git ~/VV-Project-Templates
ln -s ~/VV-Project-Templates/new-project.sh ~/.local/bin/new-project
new-project --c-cpp --pure ~/Projects/my_cpp_app
```

Держи проекты в файловой системе WSL2, а не на `/mnt/c`: сборка идёт гораздо быстрее.

### После создания проекта

```bash
cd ~/Projects/my_cpp_app
make help      # все команды этого проекта
make test      # собрать и запустить тесты
make lint      # все проверки
make hooks     # поставить git-хуки (один раз, на хосте нужен pre-commit)
```

По умолчанию проект создаётся в режиме **только контейнер сборки**: образ
`<проект>-dev` собирается сразу, и все цели `make` выполняются в нём. С флагом
`--dev-container` добавляется ещё и `devcontainer.json`, и проект можно открыть
через «Reopen in Container».

---

## Справка по командам

```text
new-project [--help] <язык> <тип> [плата] <путь>

Язык:
  --c-cpp            проект на C/C++
  --python           проект на Python
  --godot            игра на Godot 4
  --verilog          проект на Verilog / FPGA (временно не работает)

Тип:
  --pure             чистый проект на C/C++, Python, Godot или Verilog
  --hybrid           C/C++ + Python/Cython          (только с --c-cpp)
  --platformio       встраиваемая разработка         (только с --c-cpp)

Фреймворк PlatformIO:
  --arduino          Arduino (по умолчанию)
  --native           SDK производителя, без Arduino, на C

Платы PlatformIO:
  --arduino-nano, --arduino-pro-micro
  --esp32-devkit, --esp32-s2-saola, --esp32-s3-devkitc,
  --esp32-c3-devkitm, --esp32-c6-devkitc
  --esp8266-wemos-d1-mini
  --rpi-pico
  --stm32f411-blackpill, --stm32f103-bluepill

Параметры:
  --dev-container      создать Dev Container (.devcontainer/devcontainer.json)
  --no-dev-container   только контейнер сборки, без Dev Container (по умолчанию)
  --no-vscode          убрать всё для VS Code (.vscode/, customizations.vscode)
  --no-container       без Docker: удалить .devcontainer/, задачи идут на хосте
  --host-network       собирать образ с --network=host (по умолчанию)
  --no-host-network    собирать образ в обычной сети Docker
  --help, -h           показать справку и выйти
```

> **`--no-container`:** проект создаётся вообще без Docker. `make` запускает
> инструменты с хоста, так что там должен стоять весь набор.

> **Имена папок:** папка проекта может называться как угодно. Там, где Docker или
> файл сборки такое имя не принимают (пробелы, кириллица), берётся
> транслитерация: `Умная теплица` превращается в `umnaya-teplitsa`,
> а `Метеостанция (v2)` — в `meteostantsiya-v2`.

---

## Установка

### 1. Клонируй репозиторий

```bash
git clone https://github.com/VaisVaisov/VV-Project-Templates.git ~/VV-Project-Templates
```

### 2. Создай ссылку

```bash
ln -s ~/VV-Project-Templates/new-project.sh ~/.local/bin/new-project
```

> После клонирования `new-project.sh` уже исполняемый. Если нет: `chmod +x new-project.sh`

### 3. Что нужно установить

| Инструмент | Linux | Windows |
| --- | --- | --- |
| **Docker** | Обязательно — [docker.com](https://www.docker.com/) | Обязательно — [Docker Desktop](https://www.docker.com/products/docker-desktop/) |
| **Git**, **Python 3**, **bash** | Обязательно | Обязательно — внутри WSL2 |
| **WSL2** | — | Обязательно — [инструкция](https://learn.microsoft.com/ru-ru/windows/wsl/install) + расширение **WSL** в VS Code |
| **VS Code** | По желанию — [code.visualstudio.com](https://code.visualstudio.com/) | По желанию |
| **Расширение Dev Containers** | Только с `--dev-container` | Только с `--dev-container` |
| **pre-commit** | Только для `make hooks` | Только для `make hooks` |
| **uv** | Только для Python-проектов с `--no-container` — [astral.sh/uv](https://astral.sh/uv) | так же, внутри WSL2 |

Проверяется на Linux. macOS не проверялась: скрипт рассчитан на GNU-утилиты.

---

## Структура репозитория

```text
VV-Project-Templates/
├── .devcontainer/              # Контейнер для работы над самими шаблонами
├── .github/
│   ├── workflows/              # CI этого репозитория
│   └── dependabot.yml          # Автообновление зависимостей
├── c-cpp/
│   ├── pure/                   # Шаблон чистого C/C++
│   │   ├── .devcontainer/      # Dockerfile + run.sh + devcontainer.json
│   │   ├── .github/            # ci.yml, release.yml, шаблоны issue
│   │   ├── .vscode/
│   │   ├── benchmarks/         # пример Google Benchmark
│   │   ├── docs/               # Doxygen
│   │   ├── scripts/            # покрытие, профилирование
│   │   ├── test/               # GoogleTest
│   │   ├── tools/profiler/     # Valgrind, отчёт оптимизатора
│   │   └── Makefile
│   ├── hybrid/                 # C/C++ + Python/Cython: всё то же плюс
│   │   ├── cython/             # мост
│   │   └── python/
│   └── platformio/             # Встраиваемые шаблоны
│       ├── devcontainers/      # один Dockerfile на все платы
│       ├── scripts/sim.sh      # симуляция и отладка в симуляторе
│       ├── src/                # пример на Arduino
│       ├── native/             # примеры без Arduino
│       └── arduino/ esp32/ esp8266/ pico/ stm32/   # по семействам
├── python/pure/                # Шаблон Python
├── godot/pure/                 # Шаблон Godot
├── verilog/pure/               # Шаблон Verilog (ждёт переделки)
├── meta-template/              # Каркас для нового шаблона; common.mk и
│                               # gh-login.sh общие с создаваемыми проектами
├── tests/smoke.sh              # Генерирует все варианты и проверяет их
├── Makefile                    # make lint, make smoke
└── new-project.sh              # Генератор
```

---

## Контейнеры

Все шаблоны построены на **Debian 13 (slim)** по стадиям: в стадии сборки лежат
инструменты (ими пользуется `make`), стадия Dev Container добавляет всё для
работы руками.

### Что добавляет Dev Container

- **Оболочка**: Zsh с Oh My Zsh + Powerlevel10k
- **Редактор**: Neovim
- **Контроль версий**: Git, git-delta, GitHub CLI
- **ИИ-агенты**: Claude Code, Qwen Code
- **Docker**: Docker CLI и lazydocker, работающие с Docker хоста (без привилегированного контейнера)

### Вход в GitHub

При создании контейнера спросят, войти ли в GitHub. Вход хранится в Docker-томе
этого проекта; папка `~/.config/gh` с хоста не монтируется.

- Вошёл: `git` использует этот вход для github.com.
- Пропустил: VS Code, как обычно, пробрасывает учётные данные git с хоста.

Если удалить папку проекта, том со входом останется.

### Инструменты сборки

| Шаблон | Что в контейнере сборки |
| --- | --- |
| C/C++ | Clang 23, LLD, LLDB, GDB, CMake 4.5, Ninja 1.13, cppcheck, Valgrind, lcov, Doxygen, MinGW-w64, pre-commit |
| Гибрид | всё то же плюс Python 3.15 и uv |
| Python | Python 3.15, uv, pre-commit |
| Godot | Godot 4.8, шаблоны экспорта (стадия export), pre-commit |
| PlatformIO | PlatformIO Core 6.2, cppcheck, gdb-multiarch, LabWired и то, что нужно плате: QEMU, simavr, Pico SDK, утилиты ST-Link, picotool |

Python-пакеты (pytest, ruff, mypy, Sphinx, Cython) в образ не зашиты: их ставит uv
из `pyproject.toml`, версии закреплены в `uv.lock`.

---

## Расширения VS Code

В Dev Container расширения ставятся сами; без Docker они предлагаются как
рекомендации.

### Общие (все шаблоны)

| Категория | Расширение | Зачем |
| --- | --- | --- |
| **ИИ** | Claude Code | ИИ-агент (CLI + VS Code) |
| **Контейнеры** | Dev Containers, Docker, Container Tools | Работа с контейнерами |
| **Git** | GitLens | Blame, история |
| | Git Graph | Граф коммитов |
| | GitHub Pull Requests | Pull request и issue |
| **Качество кода** | Better Comments | Цветные TODO/FIXME/NOTE |
| | Code Spell Checker | Орфография в коде и комментариях |
| **Запуск** | Code Runner | Быстрый запуск кода |
| **Markdown** | Markdown All in One, markdownlint, Markdown Table, Markdown Converter | Написание и экспорт |
| **Форматы** | YAML (Red Hat), JSON (Meezilla) | Редактирование YAML и JSON |

### По шаблонам

- **C/C++** — C/C++ Tools, clangd, CMake Tools, CodeLLDB
- **Python** — Python, Pylance, debugpy, Ruff, Python Envs, autoDocstring, Django, Jinja и вспомогательные
- **Гибрид** — наборы C/C++ и Python вместе
- **Godot** — godot-tools
- **PlatformIO** — PlatformIO IDE, C/C++ Tools (у Pico с `--native` вместо PlatformIO IDE стоит CMake Tools)

---

## Качество кода и CI/CD

### Pre-commit-хуки

`make lint` запускает все хуки, тот же набор, что и в CI. `make hooks` ставит их
git-хуками на хосте; в Dev Container это делается при создании.

| Проекты | Хуки |
| --- | --- |
| C/C++ | clang-format, clang-tidy, cppcheck, shellcheck, Valgrind memcheck |
| Python | ruff, ruff-format, mypy, shellcheck |
| Гибрид | хуки C/C++ и Python вместе |
| Godot | gdlint, gdformat, shellcheck |
| PlatformIO | clang-format, cppcheck |
| Все | commitlint ([Conventional Commits](https://www.conventionalcommits.org/ru/)), detect-secrets, проверка YAML, большие файлы, пробелы в конце строк, конец файла, конфликты слияния, переводы строк |

> Если хук не прошёл, коммит не создаётся, пока проблема не исправлена.

### GitHub Actions

В каждом шаблоне есть `.github/workflows/ci.yml` (push и pull request), а во всех,
кроме PlatformIO, ещё и `release.yml` (по тегам `v*`). Раннер только вызывает
Docker и `make`, так что CI запускает ровно то же, что и ты. Actions закреплены
по SHA коммитов.

| Шаблон | Задания |
| --- | --- |
| C/C++ | проверки; debug и release, тесты, бенчмарки, кросс-сборка под Windows; ASan, UBSan, TSan; Valgrind; отчёт о покрытии и Doxygen на GitHub Pages |
| Гибрид | всё то же плюс Python-часть на 3.12–3.15 |
| Python | проверки; тесты на 3.12–3.15; Trivy (поиск CVE); покрытие, бейдж и Sphinx на GitHub Pages |
| Godot | проверки; тесты |
| PlatformIO | проверки; сборка и симуляция; статический анализ |

Релизы собирают список изменений через [git-cliff](https://git-cliff.org/) и
прикладывают результаты сборки к GitHub Release.

### ReadTheDocs (Python и гибрид)

Подключи репозиторий на [readthedocs.org](https://readthedocs.org): он найдёт
`.readthedocs.yaml` и будет собирать каждый push, с версиями.

### Dependabot

`.github/dependabot.yml` этого репозитория раз в неделю открывает pull request с
новыми версиями GitHub Actions и pre-commit-хуков в шаблонах.

### Контекст для ИИ-агентов

В каждом проекте есть файл `<имя>.md`: архитектура, стек, команды и правила для
ИИ-агентов. `CLAUDE.md`, `QWEN.md` и `AGENTS.md` — ссылки на него.

---

## Шаблоны PlatformIO

### Arduino или SDK производителя

```bash
new-project --c-cpp --platformio --esp32-devkit ~/Projects/blink            # Arduino
new-project --c-cpp --platformio --esp32-devkit --native ~/Projects/blink   # ESP-IDF, на C
```

| Платы | `--arduino` | `--native` |
| --- | --- | --- |
| Arduino Nano, Pro Micro | Arduino | avr-libc |
| Семейство ESP32 | Arduino | ESP-IDF |
| Wemos D1 Mini | Arduino | ESP8266 RTOS SDK |
| STM32 | Arduino | STM32Cube HAL |
| Raspberry Pi Pico | Arduino | Pico SDK (проект CMake, без `platformio.ini`) |

Пример с `--native` написан на C; **если хочешь C++, просто переименуй `main.c`
в `main.cpp`.** Команды в обоих вариантах одинаковые.

### Команды

| Команда | Что делает |
| --- | --- |
| `make build` | собрать прошивку (`V=1` покажет полные команды компилятора) |
| `make sim` | запустить в симуляторе и проверить вывод в Serial и мигающий пин |
| `make debug-in-sim` | GDB на симулированной плате |
| `make upload` / `make monitor` / `make flash` | прошить, монитор порта, и то и другое |
| `make debug` | GDB на настоящей плате (нужен отладчик) |
| `make test` | тесты на подключённой плате |
| `make check` / `make size` | статический анализ, размер прошивки |
| `make devices` / `make update` | список портов, обновить библиотеки |

Сам `pio` доступен в `make shell` и в терминале Dev Container.

### Симуляция

| Флаг платы | `make sim`, Arduino | `make sim`, native | `make debug-in-sim` |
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

«—» значит, что такую прошивку не запускает ни один симулятор; команда объяснит
почему. Сборка и прошивка при этом работают.

Все три симулятора открытые:
[LabWired](https://github.com/w1ne/labwired-core),
[simavr](https://github.com/buserror/simavr),
[QEMU от Espressif](https://github.com/espressif/qemu). Симулятор проверяет
программу против своей модели чипа: проводку, питание и настоящие датчики он не
проверяет. QEMU проверяет только вывод в Serial, не пины.

ESP32-S2, S3, C3 и C6 стартуют из заводского ROM Espressif. Образ скачивает его из
[espressif/esp-rom-elfs](https://github.com/espressif/esp-rom-elfs); в этом
репозитории он не хранится.

### Прошивка и отладка настоящей платы

Контейнеру отдаются только USB и последовательные порты, привилегированным он не
запускается. На **хосте** нужны
[udev-правила PlatformIO](https://docs.platformio.org/en/latest/core/installation/udev-rules.html):

```bash
curl -fsSL https://raw.githubusercontent.com/platformio/platformio-core/develop/platformio/assets/system/99-platformio-udev.rules |
    sudo tee /etc/udev/rules.d/99-platformio-udev.rules
sudo udevadm control --reload-rules && sudo udevadm trigger
```

Способ прошивки выбирается в `platformio.ini`, варианты перечислены там
комментариями:

| Платы | По умолчанию | Другие |
| --- | --- | --- |
| Arduino AVR | загрузчик по USB | `usbasp`, `usbtiny` |
| ESP32, ESP8266 | `esptool` (USB UART) | `espota` (по воздуху), `esp-prog` (JTAG, ESP32) |
| STM32 | `stlink` | `dfu` (USB, удерживая BOOT0), `jlink`, `blackmagic` |
| Pico | `picotool` / BOOTSEL | отладчик |

Отладчики для `make debug`: ST-Link для STM32; для Pico с `--native` — CMSIS-DAP
(Raspberry Pi Debug Probe или вторая Pico).

### Что стоит знать

- **Версии платформ плат закреплены** в `platformio.ini` (например,
  `espressif32@9.0.0`), чтобы проект и потом собирался так же. Нужна новее —
  поменяй номер.
- **Первая сборка скачивает тулчейны**, для плат ESP32 это несколько гигабайт.
  Они лежат в `~/.cache/platformio`, а у Dev Container — в общем томе
  `vv-platformio`.
- **`sdkconfig.<плата>`** появляется при первой сборке ESP-IDF. Закоммить его:
  это настройки проекта (меняются через `pio run -t menuconfig`).

---

## Возможности и как ими пользоваться

### Тесты

#### C/C++ (GoogleTest)

```bash
make test                      # debug-сборка + ctest
make shell                     # внутри — для одного теста:
ctest --test-dir cmake-build-linux-debug -R greeting --output-on-failure
```

Каждый `test/cpp/test_*.cpp` собирается и запускается сам: добавил файл, и всё,
`CMakeLists.txt` менять не нужно. Код из `src/` (кроме `main.cpp`) — это
библиотека, к которой подключаются программа, тесты и бенчмарки.

#### Python (pytest)

```bash
make test                      # все тесты
make shell                     # внутри — для одного файла или теста:
uv run pytest test/python/test_main.py -v
```

Файлы тестов — `test/python/test_*.py`, они находятся сами.

#### Godot (GUT)

```bash
make test
```

---

### Покрытие кода

```bash
make coverage      # C/C++: cmake-build-linux-coverage/coverage-html/index.html
make cov           # Python: htmlcov/index.html и coverage.xml
make cov-python    # гибрид: Python-часть
make badge         # Python: бейдж покрытия из coverage.xml
```

HTML-отчёт показывает покрытие по файлам, функциям и строкам.

---

### Google Benchmark

Измеряет производительность отдельных функций с точностью до наносекунд.

```bash
make bench         # release-сборка, запускает все bench_*
make shell         # внутри — для фильтра или вывода в JSON:
cmake-build-linux-release/bin/bench_example --benchmark_filter=BM_MyFunction
cmake-build-linux-release/bin/bench_example --benchmark_out=results.json --benchmark_out_format=json
```

Каждый `benchmarks/bench_*.cpp` становится отдельной программой, `CMakeLists.txt`
менять не нужно.

---

### Санитайзеры

Инструментация компилятора, которая находит ошибки во время выполнения.

```bash
make asan          # AddressSanitizer: выход за границы, use-after-free, double free, утечки
make ubsan         # UndefinedBehaviorSanitizer: переполнения, неверные сдвиги, разыменование null
make tsan          # ThreadSanitizer: гонки данных
```

> Санитайзеры не совмещаются: каждая цель собирается и запускается отдельно, а в
> CI это параллельные задания.

Цели для MemorySanitizer нет: ему нужна инструментированная стандартная
библиотека C++, а в Debian такой нет. Неинициализированную память ищи через
`make memcheck`.

---

### Valgrind

Анализирует обычный debug-бинарник, инструментация не нужна.

```bash
make memcheck                  # все тесты: неверный доступ, утечки, неинициализированная память
make helgrind                  # гонки данных
make drd                       # гонки данных, быстрее и менее точно
make memcheck BIN=my_binary    # один бинарник
```

> **Когда что:** санитайзеры быстрее и удобны во время разработки; Valgrind — для
> финальной проверки или когда пересобрать нельзя.

---

### Профилирование C++

```bash
make callgrind BIN=my_binary   # время CPU и граф вызовов -> profiles/callgrind.out
make cachegrind BIN=my_binary  # промахи кэша             -> profiles/cachegrind.out
make massif BIN=my_binary      # куча во времени          -> profiles/massif.out
make profile                   # всё перечисленное
make opt-report                # что оптимизатор встроил, векторизовал или упустил
                               #                          -> profiles/opt-report/
```

`callgrind.out` открывается в [speedscope.app](https://speedscope.app) как
интерактивный flame graph.

---

### Профилирование Python

| Python | Гибрид | Результат |
| --- | --- | --- |
| `make profile-cpu` | `make profile-py-cpu` | `profiles/profile.prof` (cProfile; смотреть через snakeviz) |
| `make profile-mem` | `make profile-py-mem` | `profiles/memory_stats.txt` (tracemalloc, крупнейшие выделения) |
| `make profile-spy` | `make profile-py-spy` | `profiles/pyspy.svg` (flame graph от py-spy) |

`make profile` запускает всё сразу.

---

### Godot

```bash
make edit          # открыть редактор на хосте (один раз скачает закреплённый Godot)
make run           # запустить игру
make import        # переимпортировать ассеты
make export        # экспорт без редактора под Linux и Windows в build/
```

---

### Документация

```bash
make docs
```

| Шаблон | Чем собирается | Что открыть |
| --- | --- | --- |
| C/C++ | Doxygen | `docs/cpp/generated/html/index.html` |
| Python | Sphinx + furo | `docs/python/_build/html/index.html` |
| Гибрид | Doxygen + Sphinx с Breathe (один сайт) | `docs/python/_build/html/index.html` |

Код на C/C++ документируется комментариями:

```cpp
/// @brief Computes the sum of two numbers
/// @param a first operand
/// @param b second operand
/// @return sum of a and b
int add(int a, int b);
```

CI публикует документацию на GitHub Pages при каждом push в `main`.

---

## Работа над шаблонами

```bash
make lint     # shellcheck и базовые проверки
make smoke    # сгенерировать все шаблоны и варианты флагов и проверить результат
```

У репозитория есть свой Dev Container. CI выполняет эти две команды, а затем
собирает по одному настоящему проекту каждого вида.

---

## Лицензия

**MIT License** — Copyright © 2025–2027 Vais Vaisov. См. [LICENSE](LICENSE).

---

## Участие в проекте

Вклад приветствуется! Прочитай [CONTRIBUTING.md](.github/CONTRIBUTING.md) и
открывай issue или присылай Pull Request.

---

<div align="center">

*IT Project Templates — from zero to coding in minutes*

</div>
