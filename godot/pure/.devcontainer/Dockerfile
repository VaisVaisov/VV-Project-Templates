# Build container for a Godot project - Debian 13 (stable, pinned tag).
#
# Stages:
#   base    toolchain for lint and tests      (make image  -> <project>-dev)
#   export  base + Godot export templates     (make image-export -> <project>-export)
#   dev     export + shell, Node, AI agents   (opt-in Dev Container, devcontainer.json)
#
# The build context is the PROJECT ROOT (see .dockerignore: only godot.version is
# sent). Build with:  docker build -f .devcontainer/Dockerfile --target base .
#
# The editor is NOT in this image: it is a GUI tool and runs on the host
# (make edit, see tools/godot-editor.sh). The container only does the
# reproducible, headless work: tests, lint, export.

FROM ghcr.io/astral-sh/uv:0.14.0 AS uv

# Only the Node.js runtime is taken from here (see the dev stage).
FROM node:26-trixie-slim AS node

FROM debian:13-slim AS base

ENV DEBIAN_FRONTEND=noninteractive

# The headless Godot binary links only against fontconfig; the GL and X11
# libraries are dlopen'ed by the editor/game window and never loaded here.
# (Verified: import and tests pass with just libfontconfig1, 129 MB base.)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        git-lfs \
        make \
        python3 \
        unzip \
        libfontconfig1 && \
    rm -rf /var/lib/apt/lists/*

COPY --from=uv /uv /uvx /usr/local/bin/

# pre-commit runs every check (the same hooks locally and in CI). The gdtoolkit
# hooks (gdlint/gdformat) are installed by pre-commit itself, pinned in
# .pre-commit-config.yaml.
ENV UV_TOOL_DIR=/opt/uv-tools \
    UV_TOOL_BIN_DIR=/usr/local/bin \
    UV_PYTHON_PREFERENCE=only-system
RUN uv tool install pre-commit==4.7.0

# Godot: version and SHA-512 come from godot.version (single source of truth).
ARG TARGETARCH
COPY godot.version /tmp/godot.version
RUN set -eu; \
    . /tmp/godot.version; \
    arch="${TARGETARCH:-$(dpkg --print-architecture)}"; \
    case "$arch" in \
        amd64) asset=linux.x86_64; want="$GODOT_SHA512_LINUX_X86_64" ;; \
        arm64) asset=linux.arm64;  want="$GODOT_SHA512_LINUX_ARM64" ;; \
        *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
    esac; \
    tag="${GODOT_VERSION}-${GODOT_CHANNEL}"; \
    zip="Godot_v${tag}_${asset}.zip"; \
    curl -fsSL --retry 3 -o "/tmp/${zip}" \
        "https://github.com/godotengine/godot/releases/download/${tag}/${zip}"; \
    echo "${want}  /tmp/${zip}" | sha512sum -c -; \
    unzip -q "/tmp/${zip}" -d /opt/godot; \
    chmod 755 "/opt/godot/Godot_v${tag}_${asset}"; \
    ln -s "/opt/godot/Godot_v${tag}_${asset}" /usr/local/bin/godot; \
    rm -f "/tmp/${zip}"; \
    godot --headless --version

WORKDIR /workspace


FROM base AS export

# Export templates are big (about 1.3 GiB to download); only the desktop
# templates this template exports to are kept (Linux and Windows).
RUN set -eu; \
    . /tmp/godot.version; \
    tag="${GODOT_VERSION}-${GODOT_CHANNEL}"; \
    tpz="Godot_v${tag}_export_templates.tpz"; \
    curl -fsSL --retry 3 -o "/tmp/${tpz}" \
        "https://github.com/godotengine/godot/releases/download/${tag}/${tpz}"; \
    echo "${GODOT_SHA512_TEMPLATES}  /tmp/${tpz}" | sha512sum -c -; \
    mkdir -p /opt/godot-templates; \
    unzip -q -j "/tmp/${tpz}" \
        'templates/version.txt' \
        'templates/linux_*' \
        'templates/windows_*' \
        -d /opt/godot-templates; \
    rm -f "/tmp/${tpz}"; \
    ls -la /opt/godot-templates


FROM export AS dev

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
    mkdir -p /commandhistory /home/vscode/.claude /home/vscode/.qwen /home/vscode/.config/gh && \
    touch /commandhistory/.zsh_history && \
    chown -R vscode:vscode /commandhistory /home/vscode/.claude /home/vscode/.qwen /home/vscode/.config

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
