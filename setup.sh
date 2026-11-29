#!/usr/bin/env bash
# New PC Setup - bash entry point (Git Bash / WSL on Windows). Same flags as setup.cmd.
#
#   one-liner:   curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/setup.sh | bash
#   with flags:  curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/setup.sh | bash -s -- -Apps -DryRun
#   local:       ./setup.sh [-All|-Apps|-Essentials|-Only a,b|-DryRun|-List|-SetPassword]
#
# Installs Windows apps, so it needs Windows (Git Bash, MSYS2 or WSL). The installer engine is setup.ps1 (winget);
# when this file runs from a pipe it downloads setup.ps1 + password.hash of the latest release first.
# Env overrides (testing): NEWPC_REF = git ref/tag, NEWPC_BASE = base URL instead of raw.githubusercontent.
set -euo pipefail
repo="NazmulGit/New-PC-Setup"

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) env_kind=msys ;;
  Linux) if grep -qi microsoft /proc/version 2>/dev/null; then env_kind=wsl; else env_kind=none; fi ;;
  *) env_kind=none ;;
esac
if [ "$env_kind" = none ]; then
  echo "New PC Setup installs Windows apps: run it on Windows (Git Bash, WSL, PowerShell or cmd)." >&2
  exit 1
fi
command -v powershell.exe >/dev/null 2>&1 || { echo "powershell.exe not found on PATH." >&2; exit 1; }

here=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [ -n "$here" ] && [ -f "$here/setup.ps1" ]; then
  ps1="$here/setup.ps1"                                   # running from an extracted copy
else
  ref="${NEWPC_REF:-}"
  if [ -z "$ref" ]; then
    ref="$(curl -fsSL -H 'User-Agent: new-pc-setup' "https://api.github.com/repos/$repo/releases/latest" 2>/dev/null \
           | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)" || true
    ref="${ref:-main}"
  fi
  base="${NEWPC_BASE:-https://raw.githubusercontent.com/$repo/$ref}"
  if [ "$env_kind" = wsl ]; then
    tmp="$(wslpath "$(powershell.exe -NoProfile -c '[IO.Path]::GetTempPath()' | tr -d '\r')")new-pc-setup-run"
  else
    tmp="${TEMP:-/tmp}/new-pc-setup-run"
  fi
  mkdir -p "$tmp"
  echo "New PC Setup: fetching $ref ..."
  for f in setup.ps1 password.hash; do curl -fsSL "$base/$f" -o "$tmp/$f"; done
  ps1="$tmp/setup.ps1"
fi

if command -v cygpath >/dev/null 2>&1; then ps1="$(cygpath -w "$ps1")";
elif command -v wslpath >/dev/null 2>&1; then ps1="$(wslpath -w "$ps1")"; fi

cmd=(powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ps1" "$@")
# A Git Bash (mintty) window has no real console, so Read-Host needs winpty there.
if [ "$env_kind" = msys ] && [ -z "${WT_SESSION:-}" ] && [ "${TERM_PROGRAM:-}" != vscode ] && command -v winpty >/dev/null 2>&1 && [ -e /dev/tty ]; then
  cmd=(winpty "${cmd[@]}")
fi
# Under `curl ... | bash` stdin is the pipe: give the prompts the real terminal.
if [ ! -t 0 ] && [ -e /dev/tty ] && { : </dev/tty; } 2>/dev/null; then
  exec "${cmd[@]}" </dev/tty
fi
exec "${cmd[@]}"
