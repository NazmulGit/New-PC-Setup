# Changelog

## v1.0.0 - 2026-11-29

First release.

- Menu: Install ALL / SELECT (Apps, Essentials or both, then pick numbers or ranges) / MANUAL (open download pages) / STATUS / change password.
- 12 PC Apps and 15 PC Essentials. All winget IDs were checked against microsoft/winget-pkgs on 2026-11-29.
- MiniTrayMon comes from its latest GitHub release. The SHA-256 is checked, and the install adds a Start-menu shortcut and an HKCU Run autostart entry.
- Password gate: salted PBKDF2-SHA256 hash in `password.hash`, 3 tries. Change it with `-SetPassword`.
- Flags: `-All`, `-Apps`, `-Essentials`, `-Only`, `-DryRun`, `-Yes`, `-List`, `-SetPassword`.
- Already-installed items are skipped. When winget is missing, the script installs it.
- Every run writes a log and prints a summary table. You can open the download page of each failed item.
- Launchers: `setup.cmd` (double-click) and `setup.sh` (Git Bash / WSL).
