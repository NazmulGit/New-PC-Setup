# Changelog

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
