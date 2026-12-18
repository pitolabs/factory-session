# Guide

How to use factory-session in a Mastra Factory and live with its versions. Back to the [README](../README.md);
changing the image itself is in [CONTRIBUTING](../CONTRIBUTING.md).

```text
Dockerfile ──CI: build + test/image.sh (arm64, amd64)──> ghcr.io/pitolabs/factory-session:<version>
   └─> your Dockerfile.session: FROM …:<version>@sha256:<digest> + what only your Factory needs
         └─> DockerFactorySandbox: one image per repository on top (checkout + setup), one container per session
```

## Using it in a Factory

Your Factory keeps its own session Dockerfile, a few lines long:

```dockerfile
FROM ghcr.io/pitolabs/factory-session:1.7@sha256:<digest>
LABEL org.example.app=my-factory
# Only what this Factory alone needs, e.g. an environment variable its repositories read.
```

Build it where the Factory runs and pass its tag as `defaults.baseImage` of `DockerFactorySandbox`, with
`owner: "1000:1000"` so the checkout belongs to the session's user `dev`. The image works under the limits a Factory
should give a session: `capDrop: ["ALL"]`, `securityOpt: ["no-new-privileges:true"]`, a memory and a process cap.

The package is public: pulling it needs no login, on any machine.

## Moving to a new version

Every push to `main` publishes `<MAJOR>.<run number>` (for example `1.7`), for arm64 and amd64, and moves the tag
`<MAJOR>` (`1`) to it. The publish job of that CI run ends with the line to paste, also in the run's summary:

```text
FROM ghcr.io/pitolabs/factory-session:1.7@sha256:0123…
```

Put it in your Dockerfile, rebuild, and recreate the sessions that should get it. The digest is what Docker pulls;
the version in front of it is for the reader. `MAJOR` goes up when a session could break: a tool removed, a new Node
major, another user or working directory. Read the commits between your version and the new one before moving across
a major.

To find the digest of a version later:

```bash
docker buildx imagetools inspect ghcr.io/pitolabs/factory-session:1.7 --format '{{.Manifest.Digest}}'
```

## A database: `session-postgres`

PostgreSQL 15's server is installed without a cluster. A session that needs a database runs:

```bash
export DATABASE_URL=$(session-postgres)   # postgresql://dev@127.0.0.1:55432/postgres
```

The first call creates a cluster in `/tmp/session-postgres` and starts it on port 55432 (trust authentication, local
only); later calls find it running and print the same URL. Its log is `/tmp/session-postgres.log`. It has no stop
command: it ends with the container. Name the variable whatever your tests read.

## The browser: one Playwright version

A Playwright release launches only the Chromium revision it was built with. The image installs the Chromium of
`PLAYWRIGHT_VERSION` (an `ARG` in the `Dockerfile`), the `playwright-core` version the Factories' repositories pin,
into `PLAYWRIGHT_BROWSERS_PATH` (`/opt/ms-playwright`), which `dev` owns. Renovate does not move that version: it
follows the repositories, not Playwright's releases.

A repository on another version installs its revision into the same folder at the start of a session:

```bash
bunx playwright-core install chromium
```

Playwright launches Chromium without its own sandbox by default, which is what a container without capabilities
needs; a script that runs the `chrome` binary directly passes `--no-sandbox` itself.

## Shared agent skills

Agents look for skills in `~/.config/opencode/skills/<name>/`. In the image that folder is a link to
`/opt/builder-skills/current`: a Factory mounts a checkout of a skills repository read-only at `/opt/builder-skills`,
with `current` pointing at the commit in use, so a session sees a new commit without a new image:

```ts
new DockerFactorySandbox({
	volumes: { "/srv/skills": "/opt/builder-skills:ro" },
	defaults: { baseImage: "my-factory-session:local", owner: "1000:1000" },
});
```

Without the mount the link dangles and a session has no shared skills; nothing else changes.
