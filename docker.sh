#!/usr/bin/env bash
# New PC Setup for Docker containers (CLI essentials only, non-interactive friendly)
#   curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/docker.sh | NEWPC_SETUP_PASSWORD=... bash -s -- --essentials --yes
#   flags: ... | bash -s -- --apps --dry-run      (see setup.sh --help)
# Fetches setup.sh of the latest release and runs it with --target docker. The password is still asked.
set -eu
export NEWPC_TARGET=docker
repo="NazmulGit/New-PC-Setup"
get() { if command -v curl >/dev/null 2>&1; then curl -fsSL -H 'User-Agent: new-pc-setup' "$1"; elif command -v wget >/dev/null 2>&1; then wget -qO- "$1"; else echo "Need curl or wget." >&2; return 1; fi; }
ref="${NEWPC_REF:-}"
if [ -z "$ref" ]; then
  ref="$(get "https://api.github.com/repos/$repo/releases/latest" 2>/dev/null | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1 || true)"
  ref="${ref:-main}"
fi
export NEWPC_REF="$ref"
base="${NEWPC_BASE:-https://raw.githubusercontent.com/$repo/$ref}"
script="$(get "$base/setup.sh")"
exec bash -c "$script" new-pc-setup "$@"
