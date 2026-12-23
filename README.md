<p align="center"><img src="docs/hero.svg" alt="factory-session: one Dockerfile, built and tested in CI for arm64 and amd64, published to ghcr.io and pinned by digest by each Factory, which runs one container per coding session" width="100%"></p>

<p align="center">
  <a href="https://github.com/pitolabs/factory-session/actions/workflows/ci.yml"><img src="https://github.com/pitolabs/factory-session/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license"></a>
</p>

# 👋 Welcome to factory-session

factory-session is the base image of a [Mastra](https://mastra.ai) Factory coding session: the container a coding
agent works in, with the tools it reaches for already there. *Can the agent run my repository's browser tests and the
tests that need a real PostgreSQL?* Yes: Chromium and a PostgreSQL server are in the image, and one command starts a
throwaway database. Your Factory builds its own session image `FROM` it, pinned by digest, and adds only what it alone
needs.

## ✨ What you get

- 🟢 **Runtimes and their tools**: Node 26 (`node`, `npx`), Bun (`bun`, `bunx`) and [mise](https://mise.jdx.dev),
  which installs whatever a repository's `mise.toml` pins.
- 🧰 **The usual CLI tools**: `git`, the pinned GitHub CLI (`gh`), `ripgrep`, `fd`, `jq`, `curl`, `unzip`, `xz`,
  `python3`, `ssh`, `procps` (`ps`, `pgrep`, `pkill`, `top`, `free`) and GNU `time`.
- 🌐 **A browser for UI tests**: Playwright's Chromium with its system libraries, at `PLAYWRIGHT_BROWSERS_PATH`
  (`/opt/ms-playwright`), owned by the session's user.
- 🐘 **PostgreSQL 15 on demand**: `export DATABASE_URL=$(session-postgres)` starts a throwaway server in `/tmp` and
  prints its URL.
- 🔗 **Preview links**: `cloudflared` for a quick tunnel to a session's dev server.
- 👤 **A non-root session**: user `dev` (uid 1000) in `/workspace`; it works under `--cap-drop ALL` and
  `no-new-privileges`.
- 🏗️ **Two architectures**: one tag for `linux/arm64` and `linux/amd64`.

## 🪶 Why it is light

- **One Dockerfile and one test script**: `test/image.sh` checks every tool, PostgreSQL and Chromium in a container as
  restricted as a session's (2 GB, 512 processes, no capabilities), on both architectures, before anything is
  published.
- **Nothing to run**: no service, no registry of your own; a public package on GitHub's registry, pulled without a
  login.
- **Pinned**: every base image (Node, Bun, mise, cloudflared) by digest; your Factory pins this one by digest too, so
  a new version reaches your sessions only when you move the pin.

## 🚀 Quick start

Your Factory's session Dockerfile:

```dockerfile
FROM ghcr.io/pitolabs/factory-session:1
LABEL org.example.app=my-factory
```

Build it (`docker build -f Dockerfile.session -t my-factory-session:local .`) and give its tag to the Factory's
sandbox:

```ts
import { DockerFactorySandbox } from "@mastra/docker";

const sandbox = new DockerFactorySandbox({
	defaults: { baseImage: "my-factory-session:local", owner: "1000:1000" },
});
```

In production, pin `:<version>@sha256:<digest>` instead of `:1`: the publish job's summary prints that `FROM` line for
every version. The [guide](docs/guide.md) covers moving to a new version, the database, the browser and shared skills.

## 📚 Learn more

| Page | Answers |
|---|---|
| 📘 [Guide](docs/guide.md) | How do I use it in a Factory, move to a new version, start the database, match the browser? |
| 🤝 [Contributing](CONTRIBUTING.md) | How do I add a tool, check a change and publish a version? |
| 🔒 [Security](SECURITY.md) | How do I report a vulnerability? |

## 💜 Who made it

Made by [Pito Labs](https://github.com/pitolabs) for the Factories it runs, and shared so yours can start from the same
base. MIT licensed ([LICENSE](LICENSE)); issues and pull requests are welcome.
