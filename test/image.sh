#!/bin/sh
# test/image.sh <image>: the image runs as dev (uid 1000) in /workspace, has every tool a session calls, and starts
# PostgreSQL and Chromium in a restricted container (no capabilities, no new privileges, 2 GB, 512 processes).
set -eu
image=${1:?usage: test/image.sh <image>}
run() { docker run --rm --memory 2g --pids-limit 512 --cap-drop ALL --security-opt no-new-privileges:true "$image" "$@"; }

test "$(run id -u)" = 1000
test "$(run pwd)" = /workspace
# shellcheck disable=SC2016 # the container's shell expands these
run sh -euc '
  for tool in git gh rg fd jq curl unzip xz python3 ssh ps pgrep pkill top free time node npx bun bunx mise cloudflared psql session-postgres; do
    command -v "$tool" >/dev/null || { echo "missing: $tool" >&2; exit 1; }
  done
  git --version && gh --version && rg --version && fd --version && jq --version && xz --version && python3 --version \
    && node --version && bun --version && mise --version && cloudflared --version
  gh pr view --help | grep -q closingIssuesReferences
  gh pr view --help | grep -q autoMergeRequest
  gh repo view --help | grep -q visibility
  /usr/bin/time -f %x -o /tmp/status ps -p "$$" -o pid= | grep -qw "$$"
  test "$(cat /tmp/status)" = 0
  touch /workspace/.probe
  test "$(readlink "$HOME/.config/opencode/skills")" = /opt/builder-skills/current
  url=$(session-postgres) && test "$(session-postgres)" = "$url"
  test "$(psql "$url" -tAc "select 1")" = 1
  chrome=$(find "$PLAYWRIGHT_BROWSERS_PATH" -path "*/chromium-[0-9]*" -name chrome -type f | head -1)
  "$chrome" --headless --no-sandbox --disable-dev-shm-usage --dump-dom "data:text/html,<p>chromium-ok</p>" 2>/dev/null | grep -q chromium-ok
' >/dev/null
echo "test/image.sh: $image ok"
