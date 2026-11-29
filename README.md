# New PC Setup

Password-protected menu installer for a fresh Windows 10/11 PC. Pick what to install
(all, a group, or single items), or open the official download pages for manual install.
Uses **winget** (built into Windows 11; the script installs it if missing). Already-installed
items are skipped, every run is logged, and a summary table is printed at the end.

## Run it (any Windows PC, one command in a terminal)

The password is asked before anything is installed.

**bash** (Git Bash / WSL):

```bash
curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/setup.sh | bash
```

**PowerShell** (a fresh PC has no bash, so use this there):

```powershell
irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1 | iex
```

**cmd**:

```bat
powershell -NoProfile -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1 | iex"
```

You can pass flags too:

```bash
curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/setup.sh | bash -s -- -Apps -DryRun
```

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1))) -Only git,node,clipfox
```

The one-liners download `setup.ps1` + `password.hash` of the **latest release** to `%TEMP%\new-pc-setup-run`
and run them. The installer engine is PowerShell + winget, which every Windows 10/11 PC has.

**Offline / from the zip:** download `New-PC-Setup-vX.Y.Z.zip` from
[Releases](https://github.com/NazmulGit/New-PC-Setup/releases/latest), extract it, then double-click `setup.cmd`
(or run `./setup.sh` in Git Bash).

When it finishes, open a **new** terminal so `git`, `node`, `python`... are on PATH.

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

| PC Apps (13) | key | PC Essentials (15) | key |
|---|---|---|---|
| Google Drive | gdrive | Git (incl. Git Bash) | git |
| Claude Desktop | claude | GitHub CLI | gh |
| Claude Code (CLI) | claudecode | Node.js LTS | node |
| OpenAI Codex (CLI) | codex | Python 3.13 | python |
| ChatGPT Desktop | chatgpt | uv | uv |
| Ditto Clipboard | ditto | Bun | bun |
| Lightshot | lightshot | PowerShell 7 | pwsh |
| MiniTrayMon (our app, GitHub release) | minitraymon | Windows Terminal | terminal |
| ClipFox (our app, GitHub release) | clipfox | VS Code | vscode |
| Tailscale | tailscale | VC++ Redist 2015+ x64 | vcredist |
| Remote Desktop Manager (Devolutions) | rdm | 7-Zip | 7zip |
| Brave Browser | brave | ripgrep | ripgrep |
| Google Chrome | chrome | jq | jq |
| | | Notepad++ | notepadpp |
| | | Everything | everything |

Our own apps come from their latest public GitHub release, and the SHA-256 is always checked
(a release without a checksum is refused):

- **MiniTrayMon**: the zip is unpacked to `D:\Programs\MiniTrayMon`. The script adds a Start-menu shortcut and an HKCU `Run` autostart entry.
- **ClipFox**: the `-win-x64-setup.exe` (or `-win-arm64-` on ARM PCs) runs silently into `D:\Programs\ClipFox` and starts with Windows.
  The `SHA256SUMS-windows.txt` from the release is checked first.

`D:\` is used only when it is a local fixed disk that the script can write to. Otherwise it uses
`%LOCALAPPDATA%\Programs\...`, so a USB stick or DVD mounted as D: is never used.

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

Exit codes: `0` ok, `1` wrong password, `2` unknown `-Only` key, `3` one or more items failed.

Requires Windows 10 1809+ or Windows 11 (Windows PowerShell 5.1 is enough).

## Password

- Stored only as a salted **PBKDF2-SHA256** hash (200,000 rounds) in `password.hash`. The
  password itself is never stored.
- 3 tries, growing delay, then the script exits.
- Change it: `setup.cmd -SetPassword` (asks for the current one), then commit `password.hash`
  and cut a new release so new downloads carry it.
- Forgot it: delete `password.hash`; the next run asks you to create a new one.
- For automation, the env var `NEWPC_SETUP_PASSWORD` is accepted instead of typing it.

**Limits (public repo):** the password stops casual use of the one-liner. It cannot stop someone who
reads the public code: they can remove the check, and the script only installs public apps anyway.
The hash is public too, so use a long password (the default is 4 groups of 4 random characters).

## Logs

`D:\tmp\new-pc-setup\setup-<time>.log` (or `%TEMP%\new-pc-setup\` without a D: drive).
It has full winget output for every item.

## Tests

```
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run-tests.ps1 -Password <pw>
```

These are offline tests: parsing, selection parser, password check, catalog sanity, and dry runs
of `-All/-Only/-Essentials/-List`. Nothing gets installed.
