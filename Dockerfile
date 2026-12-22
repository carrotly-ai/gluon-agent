# Dockerfile for gluon-agent
# Multi-stage build: Stage 1 builds web-ui, Stage 2 sets up Python runtime

# ========== Stage 1: Build web-ui ==========
FROM --platform=$BUILDPLATFORM oven/bun:1 AS web-builder

WORKDIR /app

# Accept version info as build arguments (passed from build script)
ARG VITE_APP_VERSION=dev
ARG VITE_APP_FULL_VERSION=development
ARG VITE_APP_BUILD_TIME

# Create version.env file from build arguments
RUN echo "VITE_APP_VERSION=${VITE_APP_VERSION}" > /tmp/version.env && \
    echo "VITE_APP_FULL_VERSION=${VITE_APP_FULL_VERSION}" >> /tmp/version.env && \
    echo "VITE_APP_BUILD_TIME=${VITE_APP_BUILD_TIME:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}" >> /tmp/version.env && \
    cat /tmp/version.env

# Copy web-ui source and create target directory structure
COPY web-ui/package.json web-ui/bun.lock* web-ui/
RUN cd web-ui && bun install --frozen-lockfile

# Copy rest of web-ui source
COPY web-ui/ web-ui/

# Create the output directory (vite outputs to ../src/gluon/web/dist relative to web-ui)
RUN mkdir -p src/gluon/web/dist

# Build the frontend with version info
RUN set -a && . /tmp/version.env && set +a && cd web-ui && bun run build

# Export version for next stage
RUN cp /tmp/version.env /app/version.env

# ========== Stage 2: Python runtime ==========
FROM oven/bun:1-alpine@sha256:7e147893b5d516a55e86dddb9e2613c9ff255533f43d88ae870f5fc86e897645 AS bun-runtime
FROM node:24-alpine3.25@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f AS node-runtime

FROM python:3.12-alpine3.25@sha256:3ed2b2d6f92e4b4fce1ae0ea0e6759f05799626387ec288962e947565ab7d3dc

RUN apk upgrade --no-cache && apk add --no-cache \
    bash \
    bubblewrap \
    build-base \
    ca-certificates \
    chromium \
    curl \
    font-dejavu \
    font-freefont \
    font-liberation \
    font-noto-cjk \
    font-noto-emoji \
    fontconfig \
    github-cli \
    git \
    gnupg \
    gosu \
    openssh-client \
    redis \
    ripgrep \
    shadow \
    sqlite \
    unzip \
    zstd-libs \
    && gosu nobody true \
    && fc-cache -f

COPY --from=bun-runtime /usr/local/bin/bun /usr/local/bin/bun
COPY --from=node-runtime /usr/local/bin/node /usr/local/bin/node
COPY --from=node-runtime /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
RUN ln -s bun /usr/local/bin/bunx && \
    ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && \
    ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx && \
    npm install -g npm@11.21.3 && \
    npm install -g agent-browser@0.45.1 @biomejs/biome@2.6.11 @anthropic-ai/claude-code@2.1.353

# Replace npm's bundled tar before installing locked tooling.
RUN npm install --prefix /opt/npm-tar --ignore-scripts tar@8.1.12 && \
    rm -rf /usr/local/lib/node_modules/npm/node_modules/tar && \
    ln -s /opt/npm-tar/adapter.cjs /usr/local/lib/node_modules/npm/node_modules/tar.js
COPY tooling/npm/tar.cjs /opt/npm-tar/adapter.cjs

# The SDK's Linux wheels are glibc-only. Use the musl CLI installed above.
ENV USE_BUILTIN_RIPGREP=0

# Layer 6: Create non-root user and directories (rarely changes)
RUN groupadd -g 1000 gluon && \
    useradd -m -u 1000 -g gluon -s /bin/bash gluon && \
    mkdir -p /home/gluon/.claude \
             /home/gluon/.gluon \
             /home/gluon/.gluon/logs \
             /home/gluon/.gluon/images \
             /home/gluon/workspaces \
             /home/gluon/.cache/gluon \
             /home/gluon/.ssh \
             /app && \
    chown -R gluon:gluon /home/gluon /app && \
    ssh-keyscan -t ed25519,rsa github.com >> /home/gluon/.ssh/known_hosts && \
    chown gluon:gluon /home/gluon/.ssh/known_hosts && \
    chmod 644 /home/gluon/.ssh/known_hosts

# Layer 6b: Point agent-browser at system Chromium (no download needed on ARM64)
ENV AGENT_BROWSER_EXECUTABLE_PATH=/usr/bin/chromium

# Use uv pip for runtime installs. System pip vendors setuptools 70.3.0.
RUN python -m pip install --no-cache-dir --upgrade setuptools wheel && \
    python -m pip uninstall -y pip

# Use a fixed template interface for npm init until npm replaces promzard.
RUN rm -rf /usr/local/lib/node_modules/npm/node_modules/promzard
COPY tooling/npm/init-template.cjs /usr/local/lib/node_modules/npm/node_modules/promzard.js

# Keep Vercel's reviewed transitive patches isolated from other global tools.
# Preserve both CLI aliases and all builders/platform optional dependencies.
COPY tooling/vercel/package.json tooling/vercel/package-lock.json /opt/gluon-vercel/
# Vercel 69 selects native binaries on Linux and downloads builders at run
# time. Install its JS CLI from the same lock to use the audited builders offline.
WORKDIR /opt/gluon-vercel
RUN node -e "const lock = require('./package-lock.json'); \
    lock.packages['node_modules/@vercel/cli-support'].os.push('linux'); \
    require('node:fs').writeFileSync('package-lock.json', JSON.stringify(lock))" && \
    npm ci --include=optional --registry=https://registry.npmjs.org/ --userconfig=/dev/null --cache=/tmp/gluon-vercel-npm-cache && \
    rm -rf /tmp/gluon-vercel-npm-cache && \
    test -f node_modules/@vercel/cli-support/dist/vc.js && \
    printf '%s\n' '#!/usr/bin/env node' 'import "@vercel/cli-support/dist/vc.js"' > node_modules/vercel/dist/vc.js && \
    ln -s /opt/gluon-vercel/node_modules/.bin/vercel /usr/bin/vercel && \
    ln -s /opt/gluon-vercel/node_modules/.bin/vc /usr/bin/vc

WORKDIR /app

# Layer 7c: Use the same pinned dependency installer as CI
COPY --from=ghcr.io/astral-sh/uv:0.13.3 /uv /uvx /usr/local/bin/
ENV UV_PROJECT_ENVIRONMENT=/home/gluon/.venv
ENV UV_PYTHON_DOWNLOADS=never
ENV PATH="/home/gluon/.venv/bin:/home/gluon/.local/bin:$PATH"

# Layer 8: Copy dependency metadata first for dependency caching
# Dependencies change less frequently than source code
COPY --chown=gluon:gluon pyproject.toml uv.lock README.md LICENSE* ./

# Layer 9: Install Python dependencies BEFORE source copy
# This layer is cached as long as the manifest and lock don't change.
# Keep all runtime extras, exclude dev tooling, and fail on stale lock metadata.
USER gluon
RUN uv sync --locked --extra all --no-dev --no-install-project --no-cache

# Layer 10: Copy Python source (changes with backend code)
USER root
COPY --chown=gluon:gluon src/ src/
COPY --chown=gluon:gluon docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Layer 11: Re-install in editable mode (fast - deps already cached)
USER gluon
RUN uv sync --locked --extra all --no-dev --no-cache

# Layer 12: Copy built web-ui LAST (changes most frequently with frontend work)
# Using --link to avoid invalidating subsequent layers
COPY --from=web-builder --chown=gluon:gluon /app/src/gluon/web/dist/ src/gluon/web/dist/

# Layer 13: Version info LAST (changes every build but doesn't invalidate anything important)
USER root
COPY --from=web-builder /app/version.env /tmp/version.env
RUN . /tmp/version.env && \
    echo "GLUON_VERSION=${VITE_APP_VERSION}" >> /etc/environment && \
    echo "GLUON_FULL_VERSION=${VITE_APP_FULL_VERSION}" >> /etc/environment && \
    echo "GLUON_BUILD_TIME=${VITE_APP_BUILD_TIME}" >> /etc/environment

# Final setup — entrypoint runs as root to adjust UID/GID, then drops to gluon via gosu
USER root
ENV HOME=/home/gluon
ENV GLUON_DATA_DIR=$HOME/.gluon

# Entrypoint adjusts UID/GID from PUID/PGID env vars, then drops privileges
ENTRYPOINT ["docker-entrypoint.sh"]

# Default command (can be overridden by docker-compose or docker run)
CMD ["gluon", "--help"]
