# Contributing

How to change the image, check it and publish it. Using it is in the [guide](docs/guide.md).

## Setup

```bash
sh scripts/setup.sh
```

It turns on the hooks (`.githooks/`: a privacy and secret scan before every commit and every push) and installs the
check tools `mise.toml` pins, verified against `mise.lock`. It needs Docker and [mise](https://mise.jdx.dev).

## A change to the image

- A new tool: install it in the `Dockerfile`, add its command to the list in `test/image.sh`, and add it to the
  README's "What you get".
- A new base image or binary copied from one: pin it by digest (`image:tag@sha256:…`), so Renovate keeps both.
- `PLAYWRIGHT_VERSION` moves only when the repositories that use the browser move their `playwright-core`
  ([guide](docs/guide.md#the-browser-one-playwright-version)).

## Checks

```bash
docker build -t factory-session:test . && test/image.sh factory-session:test   # prints "… ok"
mise run check   # gitleaks, jactionlint + zizmor, shellcheck, osv-scanner
```

CI runs both on every pull request, the image on arm64 and amd64.

## Releasing

There is no release step. A push to `main` (a merged pull request) builds and tests the image on both architectures,
pushes `ghcr.io/pitolabs/factory-session:<MAJOR>.<run number>`, moves `:<MAJOR>`, and prints the `FROM …@sha256:…`
line in the run's summary. Raise `MAJOR` in `.github/workflows/ci.yml` in the same pull request when a session could
break on the change: a tool removed, a new Node major, another user or working directory.
