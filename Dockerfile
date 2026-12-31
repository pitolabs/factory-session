# The base image of a Mastra Factory coding session: every session's container is built on it and runs as the user
# dev (uid 1000) in /workspace. A tool a session needs goes here and in test/image.sh; a push to main publishes
# ghcr.io/pitolabs/factory-session:<MAJOR>.<run number> for arm64 and amd64 (.github/workflows/ci.yml).
FROM node:26-bookworm-slim@sha256:5df79989ed685e09f0a98019db4cebfb22fb9df1a53c0161664a011f7ff6b0f1
LABEL org.opencontainers.image.source=https://github.com/pitolabs/factory-session \
      org.opencontainers.image.description="Base image of a Mastra Factory coding session" \
      org.opencontainers.image.licenses=MIT
# PostgreSQL's server is installed without a cluster: a session that needs a database starts a throwaway one with
# `session-postgres` (bin/session-postgres.sh), which prints its URL.
RUN mkdir -p /etc/postgresql-common/createcluster.d \
    && echo 'create_main_cluster = false' > /etc/postgresql-common/createcluster.d/no-main-cluster.conf \
    && apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates curl jq ripgrep fd-find unzip xz-utils python3 \
      openssh-client procps time postgresql-15 \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && rm -rf /var/lib/apt/lists/*
COPY --chmod=755 bin/session-postgres.sh /usr/local/bin/session-postgres
# Bookworm's gh predates the retirement of Projects (classic) and cannot edit pull requests on GitHub.com.
ARG GH_VERSION=2.108.0
ARG TARGETARCH
RUN case "$TARGETARCH" in \
      amd64) sha=09e70fd99387e52be0194131aafbac111d3404970ccc0a936f77654bba5f691e ;; \
      arm64) sha=46bb1b078dc84ce817b6a14dc1eeb3e1d7c7e6c16f61a84b73ed8a2f4466df02 ;; \
      *) exit 1 ;; \
    esac \
    && archive="gh_${GH_VERSION}_linux_${TARGETARCH}" \
    && curl -fsSL "https://github.com/cli/cli/releases/download/v${GH_VERSION}/${archive}.tar.gz" -o /tmp/gh.tar.gz \
    && echo "$sha  /tmp/gh.tar.gz" | sha256sum -c - \
    && tar -xzf /tmp/gh.tar.gz -C /usr/local/bin --strip-components=2 "$archive/bin/gh" \
    && rm /tmp/gh.tar.gz
# Playwright's Chromium with the system libraries it needs, in a folder dev owns. PLAYWRIGHT_VERSION is the
# playwright-core the sessions' repositories pin (a Playwright release launches only its own browser revision), so
# Renovate does not manage it. A repository on another version installs its revision into the same folder itself:
# `bunx playwright-core install chromium`. playwright-core stays installed (npm -g): an install deletes the browsers of
# that folder no installed playwright-core uses, so without it the first other version would delete this revision.
ARG PLAYWRIGHT_VERSION=1.65.2
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/ms-playwright
# docker-layers: ok, playwright-core creates /opt/ms-playwright in this RUN
RUN npm install -g "playwright-core@$PLAYWRIGHT_VERSION" \
    && playwright-core install --with-deps chromium \
    && chown -R 1000:1000 /opt/ms-playwright \
    && rm -rf /var/lib/apt/lists/* /root/.npm
COPY --from=oven/bun:1.4.5@sha256:3aa040e5445efa09d75bb428a64ba50db13e2b3ac9b6b0c7f145615f62b2ee18 /usr/local/bin/bun /usr/local/bin/bun
# mise runs the repositories' pinned tools (mise.toml, `mise install`, `mise run check`). A session trusts the mise config
# of its own checkouts under /workspace (it runs their code anyway), and the shims put installed tools on PATH for
# commands that never run `mise activate`.
COPY --from=jdxcode/mise:2026.12.6@sha256:69dd5e24afd791466468353c293028f47ec9e6cf198f27924285c539db8d01ee /usr/local/bin/mise /usr/local/bin/mise
# cloudflared, for a quick tunnel to a session's dev server (a preview link).
COPY --from=cloudflare/cloudflared:2026.12.2@sha256:1984c699f48667554b8249e4f4953bf3d217ec20a9f6974a3770fb79712087e4 --chown=0:0 /usr/local/bin/cloudflared /usr/local/bin/cloudflared
ENV MISE_TRUSTED_CONFIG_PATHS=/workspace \
    PATH=/home/dev/.local/share/mise/shims:$PATH:/usr/lib/postgresql/15/bin
# The Node image's user uid 1000 ("node") becomes "dev"; the checkout and every command of a session run as it.
RUN groupmod -n dev node && usermod -l dev -d /home/dev -m node \
    && ln -s /usr/local/bin/bun /usr/local/bin/bunx \
    && install -d -o 1000 -g 1000 /workspace
# Shared agent skills where they expect to be (~/.config/opencode/skills/<name>/): a Factory mounts a checkout of them
# read-only at /opt/builder-skills, whose `current` is the commit in use, so a session sees a new commit without a new
# image. Without the mount the link dangles and a session has no shared skills.
RUN install -d -o 1000 -g 1000 /home/dev/.config /home/dev/.config/opencode \
    && ln -s /opt/builder-skills/current /home/dev/.config/opencode/skills
WORKDIR /workspace
USER dev
