# New PC Setup

Password-protected menu installer for a new machine: **Windows, Linux, macOS and Docker containers**.
Pick what to install (everything, a group, or single items), or open the official download pages.
Already-installed items are skipped, every run is logged, and a summary table is printed at the end.

## Run it: one command per platform

The password is asked before anything is installed.

| Platform | Run this in a terminal |
|---|---|
| **Windows**, PowerShell (fresh PC) | `irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1 \| iex` |
| **Windows**, cmd | `powershell -NoProfile -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1 \| iex"` |
| **Windows**, Git Bash | `curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/setup.sh \| bash` |
| **Linux** (Ubuntu, Debian, Fedora, Arch, openSUSE, Alpine) | `curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/linux.sh \| bash` |
| **macOS** (Intel + Apple silicon) | `curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/mac.sh \| bash` |
| **Docker** container | see [Docker](#docker) below |

Pass flags after `bash -s --`:

```bash
curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/linux.sh | bash -s -- --essentials --dry-run
```

`setup.sh` detects the platform by itself. `linux.sh`, `mac.sh` and `docker.sh` are small launchers that
force the platform. Every one-liner downloads the **latest release** and runs it.

## Menu

```
1) Install ALL        everything available on this platform
2) SELECT             choose Apps / Essentials / Both, then pick numbers (1,3,5  2-6  a)
3) MANUAL             open (or print) the official download pages
4) STATUS             show what is already installed
5) Change password
Q) Quit
```

## What it installs

| Item | key | Windows (winget) | macOS (Homebrew) | Linux | Docker |
|---|---|---|---|---|---|
| **Apps** | | | | | |
| Google Drive | gdrive | yes | cask | no client | - |
| Claude Desktop | claude | yes | cask | no app | - |
| Claude Code (CLI) | claudecode | yes | cask | official installer | yes |
| OpenAI Codex (CLI) | codex | yes | cask | npm | yes |
| ChatGPT Desktop | chatgpt | yes | cask | no app | - |
| Ditto Clipboard | ditto | yes | - | - | - |
| Lightshot | lightshot | yes | - | - | - |
| MiniTrayMon (ours) | minitraymon | GitHub release | - | - | - |
| ClipFox (ours) | clipfox | GitHub release | GitHub release (dmg) | no build yet | - |
| CopyQ / Flameshot | copyq / flameshot | - | - (use ClipFox) | distro package | - |
| Tailscale | tailscale | yes | cask | official installer | - |
| Remote Desktop Manager | rdm | yes | cask | download page | - |
| Brave | brave | yes | cask | official installer | - |
| Google Chrome | chrome | yes | cask | .deb / .rpm (x86_64) | - |
| **Essentials** | | | | | |
| Git, GitHub CLI | git, gh | yes | brew | distro package | yes |
| Node.js + npm | node | LTS | brew | NodeSource LTS (apt/dnf), distro | yes |
| Python 3 + pip | python | 3.13 | brew | distro package | yes |
| uv, Bun | uv, bun | yes | brew | official installers | yes |
| Build tools | build | VC++ Redist | Xcode CLT | build-essential / base-devel / ... | yes |
| jq, ripgrep, 7-Zip | jq, ripgrep, 7zip | yes | brew | distro package | yes |
| curl+wget, zip, htop+tmux | curl, unzip, tmux | - | brew | distro package | yes |
| PowerShell 7, Windows Terminal, Notepad++, Everything | pwsh, terminal, notepadpp, everything | yes | - | - | - |
| VS Code | vscode | yes | cask | .deb / .rpm / pacman | - |
| Docker | docker | - | Docker Desktop | get.docker.com / distro | - |

`--list` shows exactly what is available on the machine you run it on, and why the other items are not.

Our own apps come from their latest public GitHub release, and the SHA-256 is always checked. A release
without a checksum is refused.
- **MiniTrayMon** (Windows) is unpacked to `D:\Programs\MiniTrayMon` and starts with Windows.
- **ClipFox, Windows**: the `-win-x64-setup.exe` (or `-arm64-`) runs silently into `D:\Programs\ClipFox` and starts with Windows.
- **ClipFox, macOS**: the universal `.dmg` is copied to `/Applications`.

`D:\` is used only when it is a local fixed disk that can be written to. Otherwise the script uses
`%LOCALAPPDATA%\Programs`.

## Docker

Inside a container only the CLI items are offered: Essentials, Claude Code and Codex. There is no terminal,
so pass the password as an env var and add `--yes`:

```bash
docker run --rm -it -e NEWPC_SETUP_PASSWORD ubuntu:24.04 bash -c \
  "apt-get update -qq && apt-get install -y -qq curl ca-certificates >/dev/null && \
   curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/docker.sh | bash -s -- --essentials --yes"
```

In a Dockerfile, keep the password out of the image layers by passing it as a build secret:

```dockerfile
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y curl ca-certificates
RUN --mount=type=secret,id=newpc,env=NEWPC_SETUP_PASSWORD \
    curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/docker.sh | bash -s -- --essentials --yes
```

```bash
NEWPC_SETUP_PASSWORD=... docker build --secret id=newpc,env=NEWPC_SETUP_PASSWORD .
```

Tested images: `ubuntu:24.04`, `debian:12-slim`, `fedora:41`, `archlinux`, `alpine:3.20` (Alpine needs `apk add bash curl` first).

## Flags (same on every platform)

| bash | PowerShell | Does |
|---|---|---|
| `--all` | `-All` | everything available here |
| `--apps` / `--essentials` | `-Apps` / `-Essentials` | one group (flags add up) |
| `--only git,node` | `-Only git,node` | by key |
| `--dry-run` | `-DryRun` | show the commands, change nothing |
| `--yes` | `-Yes` | no y/n confirm |
| `--list` | `-List` | catalog for this platform (no password) |
| `--set-password` | `-SetPassword` | set / change the password |
| `--target windows\|linux\|mac\|docker` | | force a platform |

Exit codes: `0` ok, `1` wrong password, `2` bad option or unknown key, `3` one or more items failed.

## Password

- Stored only as a salted **PBKDF2-SHA256** hash (200,000 rounds) in `password.hash`. The same file is
  used on every platform. You get 3 tries.
- Change it: run `setup.sh --set-password` or `setup.cmd -SetPassword` in a clone, commit `password.hash`,
  and cut a release.
- `NEWPC_SETUP_PASSWORD` lets automation (Docker, CI) unlock it without a prompt.
- **Limits:** the repo is public. The password stops casual use of the one-liners, but anyone can read the
  code and remove the check, and the script only installs public software anyway.

## Requirements

- **Windows:** 10 1809+ or 11. Windows PowerShell 5.1 is enough. winget is installed if missing.
- **macOS:** 12+. Homebrew is installed if missing (it asks for your Mac password).
- **Linux:** apt, dnf, pacman, zypper or apk, plus `sudo` (or run as root).
- **All:** `curl` (or `wget`) to download.

## Logs

- Windows: `D:\tmp\new-pc-setup\` (or `%TEMP%\new-pc-setup\`).
- Linux / macOS: `~/.cache/new-pc-setup/`.

## Tests

```bash
# Windows engine (offline, dry runs)
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run-tests.ps1 -Password <pw>
# bash engine: real installs in throwaway containers + macOS target under bash 3.2
NEWPC_SETUP_PASSWORD=<pw> bash tests/docker-matrix.sh
```
