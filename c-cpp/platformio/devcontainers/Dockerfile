# Build container for a PlatformIO firmware project - Debian 13.
#
# Stages:
#   base    PlatformIO, cppcheck, the simulator   (make image -> <project>-dev)
#   dev     base + shell, Node, AI agents         (opt-in Dev Container)
#
# Board toolchains are not in the image: PlatformIO downloads them into its
# cache on the first build. The build context is .devcontainer/.

FROM ghcr.io/astral-sh/uv:0.14.0 AS uv

# Only the Node.js runtime is taken from here (see the dev stage).
FROM node:26-trixie-slim AS node

FROM debian:13-slim AS base

ENV DEBIAN_FRONTEND=noninteractive

# Extra packages for this board family (filled in by new-project.sh).
ARG EXTRA_PACKAGES="@EXTRA_PACKAGES@"
# shellcheck disable=SC2086
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        cppcheck \
        gdb-multiarch \
        curl \
        git \
        libusb-1.0-0 \
        make \
        python3 \
        python3-venv \
        ${EXTRA_PACKAGES} && \
    rm -rf /var/lib/apt/lists/*

COPY --from=uv /uv /uvx /usr/local/bin/

# --with pip: some board platforms install their own Python tools with it.
ENV UV_TOOL_DIR=/opt/uv-tools \
    UV_TOOL_BIN_DIR=/usr/local/bin \
    UV_PYTHON_PREFERENCE=only-system
RUN uv tool install platformio==6.2.0 --with pip && \
    uv tool install pre-commit==4.7.0

# LabWired, the open-source firmware simulator behind `make sim` (MIT),
# checked by SHA-256.
ARG TARGETARCH
ARG LABWIRED_VERSION=0.27.0
ARG LABWIRED_SHA256_AMD64=4a82c8e5d507b04ca808c7248a72bfa1cf98171d33dca5219d6d0860820d543d
ARG LABWIRED_SHA256_ARM64=90181db0c7e1ab8e5a3ed63fa36e4b03e68c03968430c3244de11f3c9267a0b4
RUN set -eu; \
    case "${TARGETARCH:-$(dpkg --print-architecture)}" in \
        amd64) la=x86_64; sum="$LABWIRED_SHA256_AMD64" ;; \
        arm64) la=aarch64; sum="$LABWIRED_SHA256_ARM64" ;; \
        *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac; \
    curl -fsSL --retry 3 -o /tmp/labwired.tar.gz \
        "https://github.com/w1ne/labwired-core/releases/download/v${LABWIRED_VERSION}/labwired-v${LABWIRED_VERSION}-linux-${la}.tar.gz"; \
    echo "$sum  /tmp/labwired.tar.gz" | sha256sum -c -; \
    tar -xzf /tmp/labwired.tar.gz -C /usr/local/bin labwired; \
    rm /tmp/labwired.tar.gz

# ESP32-S2/S3/C3/C6 start in the chip's mask ROM. Espressif publishes it; the
# images the simulator needs are cut here and are not shipped with the project.
ARG SIM_ROM="@SIM_ROM@"
ARG ESP_ROM_ELFS_VERSION=20260528
ARG ESP_ROM_ELFS_SHA256=caa463d3cbef2430a5a35847c1d9f2f152403b17a802050927ff60c8da54fe46
COPY esp-rom.py /usr/local/lib/esp-rom.py
RUN set -eu; \
    mkdir -p /opt/sim/rom; \
    [ -n "$SIM_ROM" ] || exit 0; \
    chip="${SIM_ROM%:*}"; rev="${SIM_ROM#*:}"; \
    curl -fsSL --retry 3 -o /tmp/roms.tar.gz \
        "https://github.com/espressif/esp-rom-elfs/releases/download/${ESP_ROM_ELFS_VERSION}/esp-rom-elfs-${ESP_ROM_ELFS_VERSION}.tar.gz"; \
    echo "$ESP_ROM_ELFS_SHA256  /tmp/roms.tar.gz" | sha256sum -c -; \
    mkdir /tmp/roms && tar -xzf /tmp/roms.tar.gz -C /tmp/roms; \
    python3 /usr/local/lib/esp-rom.py "$chip" "/tmp/roms/${chip}_${rev}_rom.elf" /opt/sim/rom; \
    rm -rf /tmp/roms /tmp/roms.tar.gz

# Espressif's QEMU for ESP32 boards (`make debug-in-sim`, and `make sim` where
# LabWired cannot run the firmware), with the esptool that builds its flash
# image. SIM_QEMU is "xtensa", "riscv32" or empty, filled in by new-project.sh.
ARG SIM_QEMU="@SIM_QEMU@"
ARG QEMU_RELEASE=esp-develop-9.2.2-20261109
ARG QEMU_XTENSA_SHA256_AMD64=fbc3bffa9fa71192847969a627a584aabe2e86d85bed4902a096ff06c2b8a815
ARG QEMU_XTENSA_SHA256_ARM64=dad4a8f44b5649b1f110963d479a77edb0ad2484cde79403e3a19c50efdd5281
ARG QEMU_RISCV32_SHA256_AMD64=afa59465495295b8aa4f804768983fa30b0bbf33d0f68a047f9caa436b9164c0
ARG QEMU_RISCV32_SHA256_ARM64=4038e03d6e312b2372106516855a2c72eda02b49f6480917c55e56e04d958781
RUN set -eu; \
    [ -n "$SIM_QEMU" ] || exit 0; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        libgcrypt20 libglib2.0-0t64 libpixman-1-0 libsdl2-2.0-0 libslirp0 xz-utils; \
    rm -rf /var/lib/apt/lists/*; \
    case "${TARGETARCH:-$(dpkg --print-architecture)}" in \
        amd64) qa=x86_64; a=AMD64 ;; \
        arm64) qa=aarch64; a=ARM64 ;; \
        *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac; \
    eval "sum=\$QEMU_$(echo "$SIM_QEMU" | tr a-z A-Z)_SHA256_$a"; \
    file="qemu-${SIM_QEMU}-softmmu-$(echo "$QEMU_RELEASE" | tr '-' '_')-${qa}-linux-gnu.tar.xz"; \
    curl -fsSL --retry 3 -o /tmp/qemu.tar.xz \
        "https://github.com/espressif/qemu/releases/download/${QEMU_RELEASE}/${file}"; \
    echo "$sum  /tmp/qemu.tar.xz" | sha256sum -c -; \
    tar -xJf /tmp/qemu.tar.xz -C /opt; \
    rm /tmp/qemu.tar.xz; \
    ln -s /opt/qemu/bin/qemu-system-${SIM_QEMU} /usr/local/bin/; \
    uv tool install esptool==4.8.1

# Raspberry Pi Pico SDK, for the Pico without Arduino (filled in by
# new-project.sh). The compiler is Debian's arm-none-eabi.
ARG PICO_SDK="@PICO_SDK@"
ARG PICO_SDK_VERSION=2.3.1
# picotool comes prebuilt from Raspberry Pi: this SDK needs a newer one than
# Debian's. Checked by SHA-256.
ARG PICOTOOL_SHA256_AMD64=878a1a1e7d8336b8be60300c7218f366d9790c0d3a211b181d6d172e80b1248e
ARG PICOTOOL_SHA256_ARM64=8cce5579c92e77c0439f34d4f49d37b1dc7d1e7c455233398f2e7b49599f67aa
ENV PICO_SDK_PATH=/opt/pico-sdk \
    picotool_DIR=/opt/picotool
RUN set -eu; \
    [ "$PICO_SDK" = "yes" ] || exit 0; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        cmake g++ gcc gcc-arm-none-eabi libnewlib-arm-none-eabi \
        libstdc++-arm-none-eabi-newlib ninja-build picocom \
        openocd; \
    rm -rf /var/lib/apt/lists/*; \
    git clone --depth 1 --branch "$PICO_SDK_VERSION" \
        https://github.com/raspberrypi/pico-sdk.git "$PICO_SDK_PATH"; \
    case "${TARGETARCH:-$(dpkg --print-architecture)}" in \
        amd64) pa=x86_64; sum="$PICOTOOL_SHA256_AMD64" ;; \
        arm64) pa=aarch64; sum="$PICOTOOL_SHA256_ARM64" ;; \
        *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac; \
    curl -fsSL --retry 3 -o /tmp/picotool.tar.gz \
        "https://github.com/raspberrypi/pico-sdk-tools/releases/download/v${PICO_SDK_VERSION}-0/picotool-${PICO_SDK_VERSION}-${pa}-lin.tar.gz"; \
    echo "$sum  /tmp/picotool.tar.gz" | sha256sum -c -; \
    tar -xzf /tmp/picotool.tar.gz -C /opt; \
    ln -s /opt/picotool/picotool /usr/local/bin/picotool; \
    rm /tmp/picotool.tar.gz

WORKDIR /workspace


FROM base AS dev

# Qwen Code needs Node 22 or newer and Debian 13 ships Node 20, so the runtime
# comes from the official node image (LTS) instead of apt. That binary links
# against libatomic, which the slim base lacks (libatomic1 is installed below).
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && \
    ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

# gh comes from GitHub's own apt repository: Debian's version is far behind.
RUN curl -fsSL --retry 3 -o /usr/share/keyrings/githubcli.gpg \
        https://cli.github.com/packages/githubcli-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli.gpg] https://cli.github.com/packages stable main" \
        > /etc/apt/sources.list.d/github-cli.list

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        fzf \
        gh \
        git-delta \
        less \
        libatomic1 \
        openssh-client \
        ripgrep \
        sudo \
        wget \
        zsh && \
    rm -rf /var/lib/apt/lists/*

# lazydocker (terminal UI for Docker; the Docker daemon itself comes from the
# docker-in-docker feature in devcontainer.json). Checked against the release's
# checksums.txt.
ARG TARGETARCH
ARG LAZYDOCKER_VERSION=0.25.2
RUN set -eu; \
    arch="${TARGETARCH:-$(dpkg --print-architecture)}"; \
    case "$arch" in \
        amd64) la=x86_64 ;; \
        arm64) la=arm64 ;; \
        *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
    esac; \
    base="https://github.com/jesseduffield/lazydocker/releases/download/v${LAZYDOCKER_VERSION}"; \
    tgz="lazydocker_${LAZYDOCKER_VERSION}_Linux_${la}.tar.gz"; \
    curl -fsSL --retry 3 -o "/tmp/${tgz}" "${base}/${tgz}"; \
    curl -fsSL --retry 3 -o /tmp/checksums.txt "${base}/checksums.txt"; \
    (cd /tmp && grep " ${tgz}\$" checksums.txt | sha256sum -c -); \
    tar -xzf "/tmp/${tgz}" -C /usr/local/bin lazydocker; \
    rm -f "/tmp/${tgz}" /tmp/checksums.txt

# Neovim from the upstream release (Debian's is far behind), checked by SHA-256.
ARG NEOVIM_VERSION=0.13.0
ARG NEOVIM_SHA256_AMD64=c5729f72f4e1928b5a986237f6b9e0751471724734389c3d6110dab857a805a0
ARG NEOVIM_SHA256_ARM64=2b7008f7f7dbf794b5d9e9a21422d629b4e46df98954b67eca1e0700c21f98b8
RUN set -eu; \
    case "${TARGETARCH:-$(dpkg --print-architecture)}" in \
        amd64) na=x86_64; sum="$NEOVIM_SHA256_AMD64" ;; \
        arm64) na=arm64; sum="$NEOVIM_SHA256_ARM64" ;; \
        *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac; \
    curl -fsSL --retry 3 -o /tmp/nvim.tar.gz \
        "https://github.com/neovim/neovim/releases/download/v${NEOVIM_VERSION}/nvim-linux-${na}.tar.gz"; \
    echo "$sum  /tmp/nvim.tar.gz" | sha256sum -c -; \
    mkdir -p /opt/nvim; \
    tar -xzf /tmp/nvim.tar.gz -C /opt/nvim --strip-components=1; \
    ln -s /opt/nvim/bin/nvim /usr/local/bin/nvim; \
    rm /tmp/nvim.tar.gz

# AI agents: Claude Code, and Qwen Code (works with OpenAI, Anthropic, Gemini and
# Qwen APIs and with local models). `latest` follows the agents' fast release
# cadence; pin a version with --build-arg for a reproducible image.
# npm no longer runs dependency install scripts unless a package is allowed by
# name. Only claude-code is allowed: its postinstall puts the native binary in
# place. Qwen Code's audio-capture (microphone input for voice mode) stays
# blocked: a container has no microphone and qwen works without it.
ARG CLAUDE_CODE_VERSION=latest
ARG QWEN_CODE_VERSION=latest
RUN npm install -g \
        --allow-scripts=@anthropic-ai/claude-code \
        "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
        "@qwen-code/qwen-code@${QWEN_CODE_VERSION}" && \
    npm cache clean --force

# ~/.config/gh is created here, owned by vscode, on purpose: devcontainer.json
# mounts a volume on it, and a folder missing from the image would be owned by
# root, so gh could not save the login (nor other tools use ~/.config).
RUN useradd -m -u 1000 -s /usr/bin/zsh vscode && \
    echo "vscode ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/vscode && \
    chmod 0440 /etc/sudoers.d/vscode && \
    mkdir -p /commandhistory /home/vscode/.claude /home/vscode/.qwen /home/vscode/.config/gh /home/vscode/.platformio && \
    usermod -aG dialout vscode && \
    touch /commandhistory/.zsh_history && \
    chown -R vscode:vscode /commandhistory /home/vscode/.claude /home/vscode/.qwen /home/vscode/.config /home/vscode/.platformio

USER vscode

# oh-my-zsh and Powerlevel10k, each fetched at an exact commit (a branch or a
# tag can move, a commit cannot) instead of piping an install script from master.
ARG OMZ_COMMIT=85eb471f60886ff4344dc7ede65b247640ccb287
ARG P10K_COMMIT=50a35cc8d9f1488d18fb8aea6cddcfc31189cc9f
RUN set -eu; \
    fetch_commit() { \
        git init -q "$3" && git -C "$3" remote add origin "$1" && \
        git -C "$3" fetch -q --depth 1 origin "$2" && \
        git -C "$3" checkout -q FETCH_HEAD; \
    }; \
    fetch_commit https://github.com/ohmyzsh/ohmyzsh.git "$OMZ_COMMIT" "$HOME/.oh-my-zsh"; \
    fetch_commit https://github.com/romkatv/powerlevel10k.git "$P10K_COMMIT" \
        "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"

RUN printf '%s\n' \
        'export ZSH="$HOME/.oh-my-zsh"' \
        'ZSH_THEME="powerlevel10k/powerlevel10k"' \
        'plugins=(git)' \
        'POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true' \
        'typeset -g POWERLEVEL9K_MODE=nerdfont-v3' \
        'typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(os_icon dir vcs)' \
        'typeset -g POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(status command_execution_time background_jobs time)' \
        'typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_THRESHOLD=0' \
        'source "$ZSH/oh-my-zsh.sh"' \
        'export HISTFILE=/commandhistory/.zsh_history' \
        'export HISTSIZE=10000' \
        'export SAVEHIST=10000' \
        'setopt SHARE_HISTORY' > "$HOME/.zshrc"

ENV DEVCONTAINER=true \
    SHELL=/usr/bin/zsh \
    EDITOR=nvim \
    VISUAL=nvim

WORKDIR /workspaces
