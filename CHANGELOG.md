# Changelog

## v2.0.1 - 2026-11-29

- Fixed: the Git Bash one-liner failed to download (`curl: (23)`) when `MSYS_NO_PATHCONV=1` was set. The temp folder is now passed to curl as a `C:/...` path.

## v2.0.0 - 2026-11-29

**Now for Windows, Linux, macOS and Docker**, with one terminal command per platform and the same password everywhere.

- New bash engine in `setup.sh`:
  - Linux: apt, dnf, pacman, zypper, apk.
  - macOS: Homebrew and casks. Homebrew is installed if missing.
  - Docker containers: CLI items only, works without a terminal.
  - Written for bash 3.2, so the stock macOS bash runs it.
  - Same menu (ALL / SELECT / MANUAL / STATUS / password), the same flags (bash `--all` or PowerShell `-All` spelling), and the same `password.hash`.
- Platform launchers `linux.sh`, `mac.sh` and `docker.sh`. `setup.sh` detects the platform itself, or takes `--target`.
- macOS: ClipFox comes from its universal dmg (SHA-256 checked). Casks: Google Drive, Claude, Claude Code, Codex, ChatGPT, Tailscale, RDM, Brave, Chrome, VS Code, Docker Desktop. Build tools = Xcode Command Line Tools.
- Linux: Claude Code, uv, Bun, Tailscale and Brave use their official installers. Node.js LTS comes from NodeSource on apt/dnf. VS Code comes from the signed Microsoft repo. Chrome comes from Google's .deb/.rpm. Docker uses get.docker.com. CopyQ and Flameshot replace Ditto and Lightshot.
- `--list` shows what is available on this machine, and why the other items are not.
- Flags now add up on both engines: `--essentials --only clipfox` installs the union.
- When an installer exits non-zero but the app is installed, the result is "ok (installer warnings)", e.g. services that can't start in a container.
- Installers never read your keystrokes: package managers get stdin from /dev/null.
- Tests: `tests/docker-matrix.sh` covers real installs on ubuntu:24.04, debian:12-slim, fedora:41, archlinux and alpine:3.20, plus the macOS target under bash 3.2.

## v1.1.0 - 2026-11-29

- The repo is now **public**, so any PC can use it. The password gate stays.
- One-command terminal install:
  - bash: `curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/setup.sh | bash`
  - PowerShell: `irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1 | iex`
  - Both fetch the latest release and run it with the password prompt. Flags pass through.
- `setup.sh` now works when piped from curl (it downloads the engine). It takes prompts from `/dev/tty`, uses winpty only in a plain mintty window, and refuses non-Windows systems.
- New `install.ps1` bootstrap. It runs setup in a child PowerShell, so `exit` never closes your terminal.
- Password rotated to a stronger one, because the hash is now public.

## v1.0.0 - 2026-11-29

First release.

- Menu: Install ALL / SELECT (Apps, Essentials or both, then pick numbers or ranges) / MANUAL (open download pages) / STATUS / change password.
- 13 PC Apps and 15 PC Essentials. All winget IDs were checked against microsoft/winget-pkgs on 2026-11-29.
- ClipFox (our app) comes from its latest GitHub release. The script picks the x64 or arm64 Inno installer, checks it against `SHA256SUMS-windows.txt`, then runs it silently with autostart.
- MiniTrayMon comes from its latest GitHub release. The SHA-256 is checked, and the install adds a Start-menu shortcut and an HKCU Run autostart entry.
- Password gate: salted PBKDF2-SHA256 hash in `password.hash`, 3 tries. Change it with `-SetPassword`.
- Flags: `-All`, `-Apps`, `-Essentials`, `-Only`, `-DryRun`, `-Yes`, `-List`, `-SetPassword`.
- Already-installed items are skipped. When winget is missing, the script installs it.
- A failed item never stops the run: winget stderr is captured, and each item runs in its own try/catch. Exit code 3 means some items failed.
- `D:\Programs` / `D:\tmp` are used only when D: is a writable local fixed disk. TLS 1.2 is turned on for downloads on older Windows 10.
- Every run writes a log and prints a summary table. You can open the download page of each failed item.
- Launchers: `setup.cmd` (double-click) and `setup.sh` (Git Bash / WSL).
