#!/usr/bin/env bash
# New PC Setup - bash entry point (Git Bash / WSL on Windows). Same flags as setup.cmd.
# Windows-only: the installer itself is setup.ps1 (winget). This wrapper just calls it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ps1="$here/setup.ps1"
if command -v cygpath >/dev/null 2>&1; then ps1="$(cygpath -w "$ps1")";
elif command -v wslpath >/dev/null 2>&1; then ps1="$(wslpath -w "$ps1")"; fi
exec powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ps1" "$@"
