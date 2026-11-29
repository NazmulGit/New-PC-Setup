# New PC Setup

Password-protected menu installer for a fresh Windows 10/11 PC. Pick what to install
(all, a group, or single items), or open the official download pages for manual install.
Uses **winget** (built into Windows 11; the script installs it if missing). Already-installed
items are skipped, every run is logged, and a summary table is printed at the end.

## Use it on a new PC

1. Open the latest release (sign in to GitHub in the browser; the repo is private):
   `https://github.com/NazmulGit/New-PC-Setup/releases/latest`
2. Download `New-PC-Setup-vX.Y.Z.zip`, right-click > Extract All.
3. Double-click **`setup.cmd`**. Enter the password.
4. Pick from the menu. Accept the UAC prompts that some installers show.
5. When it finishes, open a **new** terminal so `git`, `node`, `python`... are on PATH.

From Git Bash / WSL: `./setup.sh` (same flags; it calls `setup.ps1`).

## Menu

```
1) Install ALL        every app + every essential
2) SELECT             choose Apps / Essentials / Both, then pick numbers (1,3,5  2-6  a)
3) MANUAL             open official download pages in the browser
4) STATUS             show what is already installed
5) Change password
Q) Quit
```

## What it installs

| PC Apps (12) | key | PC Essentials (15) | key |
|---|---|---|---|
| Google Drive | gdrive | Git (incl. Git Bash) | git |
| Claude Desktop | claude | GitHub CLI | gh |
| Claude Code (CLI) | claudecode | Node.js LTS | node |
| OpenAI Codex (CLI) | codex | Python 3.13 | python |
| ChatGPT Desktop | chatgpt | uv | uv |
| Ditto Clipboard | ditto | Bun | bun |
| Lightshot | lightshot | PowerShell 7 | pwsh |
| MiniTrayMon (GitHub release, autostart) | minitraymon | Windows Terminal | terminal |
| Tailscale | tailscale | VS Code | vscode |
| Remote Desktop Manager (Devolutions) | rdm | VC++ Redist 2015+ x64 | vcredist |
| Brave Browser | brave | 7-Zip | 7zip |
| Google Chrome | chrome | ripgrep | ripgrep |
| | | jq | jq |
| | | Notepad++ | notepadpp |
| | | Everything | everything |

MiniTrayMon goes to `D:\Programs\MiniTrayMon` when a D: drive exists, otherwise
`%LOCALAPPDATA%\Programs\MiniTrayMon`. The SHA-256 from the release is checked, a Start-menu
shortcut and an HKCU `Run` autostart entry are added.

To add or remove an item, edit the `$Script:Catalog` list at the top of `setup.ps1`
(winget IDs: `winget search <name>`).

## Command-line flags

| Flag | Does |
|---|---|
| `-All` | install everything (still asks for the password and a y/n confirm) |
| `-Apps` / `-Essentials` | install one group |
| `-Only git,node,brave` | install by key |
| `-DryRun` | show the winget commands, change nothing |
| `-Yes` | skip the y/n confirm |
| `-List` | print the catalog (no password needed) |
| `-SetPassword` | set / change the password |

## Password

- Stored only as a salted **PBKDF2-SHA256** hash (200,000 rounds) in `password.hash`. The
  password itself is never stored.
- 3 tries, growing delay, then the script exits.
- Change it: `setup.cmd -SetPassword` (asks for the current one), then commit `password.hash`
  and cut a new release so new downloads carry it.
- Forgot it: delete `password.hash`; the next run asks you to create a new one.
- For automation, the env var `NEWPC_SETUP_PASSWORD` is accepted instead of typing it.

The password stops casual use of the script; it is not a security boundary for someone
who already has the files (they can edit the script).

## Logs

`D:\tmp\new-pc-setup\setup-<time>.log` (or `%TEMP%\new-pc-setup\` without a D: drive).
It has full winget output for every item.

## Tests

```
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run-tests.ps1 -Password <pw>
```

These are offline tests: parsing, selection parser, password check, catalog sanity, and dry runs
of `-All/-Only/-Essentials/-List`. Nothing gets installed.
