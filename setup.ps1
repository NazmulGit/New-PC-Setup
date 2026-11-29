<#
.SYNOPSIS
  New PC Setup - password-protected menu installer for a fresh Windows PC.

.DESCRIPTION
  Shows a menu of PC Apps and PC Essentials (CLI / dev tools) and installs what you pick
  with winget (plus MiniTrayMon from its GitHub release). Already-installed items are skipped.
  Everything is logged; a summary table is printed at the end.

  Modes:  1 = install ALL   2 = SELECT (pick group + items)   3 = MANUAL (open download pages)
          4 = STATUS (what is installed)   5 = change password

.EXAMPLE
  setup.cmd                      # interactive menu
  setup.cmd -All                 # everything, still asks for the password
  setup.cmd -Apps -DryRun        # show what would be installed, change nothing
  setup.cmd -Only git,node,brave # install by key
  setup.cmd -List                # print the catalog
  setup.cmd -SetPassword         # set / change the password (writes password.hash)
#>
[CmdletBinding()]
param(
    [switch]$All,
    [switch]$Apps,
    [switch]$Essentials,
    [string[]]$Only,
    [switch]$DryRun,
    [switch]$List,
    [switch]$SetPassword,
    [switch]$Yes
)

$ErrorActionPreference = 'Stop'
$Script:Version = '1.0.0'
$Script:Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Script:HashFile = Join-Path $Script:Root 'password.hash'
$Script:Iterations = 200000

# ---------------------------------------------------------------- catalog
# Key = short name for -Only. Kind = winget | github-zip. Url = manual download page.
$Script:Catalog = @(
    # ---- PC Apps
    @{ Key='gdrive';      Group='Apps'; Name='Google Drive';              Kind='winget'; Id='Google.GoogleDrive';               Url='https://www.google.com/drive/download/' }
    @{ Key='claude';      Group='Apps'; Name='Claude Desktop';            Kind='winget'; Id='Anthropic.Claude';                 Url='https://claude.ai/download' }
    @{ Key='claudecode';  Group='Apps'; Name='Claude Code (CLI)';         Kind='winget'; Id='Anthropic.ClaudeCode';             Url='https://docs.claude.com/en/docs/claude-code/setup' }
    @{ Key='codex';       Group='Apps'; Name='OpenAI Codex (CLI)';        Kind='winget'; Id='OpenAI.Codex';                     Url='https://github.com/openai/codex/releases' }
    @{ Key='chatgpt';     Group='Apps'; Name='ChatGPT Desktop';           Kind='winget'; Id='OpenAI.ChatGPT';                   Url='https://openai.com/chatgpt/desktop/' }
    @{ Key='ditto';       Group='Apps'; Name='Ditto Clipboard';           Kind='winget'; Id='Ditto.Ditto';                      Url='https://ditto-cp.sourceforge.io/' }
    @{ Key='lightshot';   Group='Apps'; Name='Lightshot';                 Kind='winget'; Id='Skillbrains.Lightshot';            Url='https://app.prntscr.com/en/download.html' }
    @{ Key='minitraymon'; Group='Apps'; Name='MiniTrayMon';               Kind='github-zip'; Repo='NazmulGit/MiniTrayMon'; Exe='MiniTrayMon.exe'; Url='https://github.com/NazmulGit/MiniTrayMon/releases/latest' }
    @{ Key='tailscale';   Group='Apps'; Name='Tailscale';                 Kind='winget'; Id='Tailscale.Tailscale';              Url='https://tailscale.com/download/windows' }
    @{ Key='rdm';         Group='Apps'; Name='Remote Desktop Manager';    Kind='winget'; Id='Devolutions.RemoteDesktopManager'; Url='https://devolutions.net/remote-desktop-manager/home/download/' }
    @{ Key='brave';       Group='Apps'; Name='Brave Browser';             Kind='winget'; Id='Brave.Brave';                      Url='https://brave.com/download/' }
    @{ Key='chrome';      Group='Apps'; Name='Google Chrome';             Kind='winget'; Id='Google.Chrome';                    Url='https://www.google.com/chrome/' }
    # ---- PC Essentials (CLI / runtimes / dev)
    @{ Key='git';         Group='Essentials'; Name='Git (incl. Git Bash)';  Kind='winget'; Id='Git.Git';                        Url='https://git-scm.com/download/win' }
    @{ Key='gh';          Group='Essentials'; Name='GitHub CLI';            Kind='winget'; Id='GitHub.cli';                     Url='https://cli.github.com/' }
    @{ Key='node';        Group='Essentials'; Name='Node.js LTS';           Kind='winget'; Id='OpenJS.NodeJS.LTS';              Url='https://nodejs.org/en/download' }
    @{ Key='python';      Group='Essentials'; Name='Python 3.13';           Kind='winget'; Id='Python.Python.3.13';             Url='https://www.python.org/downloads/windows/' }
    @{ Key='uv';          Group='Essentials'; Name='uv (Python manager)';   Kind='winget'; Id='astral-sh.uv';                   Url='https://docs.astral.sh/uv/' }
    @{ Key='bun';         Group='Essentials'; Name='Bun';                   Kind='winget'; Id='Oven-sh.Bun';                    Url='https://bun.sh/' }
    @{ Key='pwsh';        Group='Essentials'; Name='PowerShell 7';          Kind='winget'; Id='Microsoft.PowerShell';           Url='https://aka.ms/powershell-release?tag=stable' }
    @{ Key='terminal';    Group='Essentials'; Name='Windows Terminal';      Kind='winget'; Id='Microsoft.WindowsTerminal';      Url='https://aka.ms/terminal' }
    @{ Key='vscode';      Group='Essentials'; Name='VS Code';               Kind='winget'; Id='Microsoft.VisualStudioCode';     Url='https://code.visualstudio.com/download' }
    @{ Key='vcredist';    Group='Essentials'; Name='VC++ Redist 2015+ x64'; Kind='winget'; Id='Microsoft.VCRedist.2015+.x64';   Url='https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist' }
    @{ Key='7zip';        Group='Essentials'; Name='7-Zip';                 Kind='winget'; Id='7zip.7zip';                      Url='https://www.7-zip.org/download.html' }
    @{ Key='ripgrep';     Group='Essentials'; Name='ripgrep (rg)';          Kind='winget'; Id='BurntSushi.ripgrep.MSVC';        Url='https://github.com/BurntSushi/ripgrep/releases' }
    @{ Key='jq';          Group='Essentials'; Name='jq';                    Kind='winget'; Id='jqlang.jq';                      Url='https://jqlang.org/download/' }
    @{ Key='notepadpp';   Group='Essentials'; Name='Notepad++';             Kind='winget'; Id='Notepad++.Notepad++';            Url='https://notepad-plus-plus.org/downloads/' }
    @{ Key='everything';  Group='Essentials'; Name='Everything (search)';   Kind='winget'; Id='voidtools.Everything';           Url='https://www.voidtools.com/downloads/' }
)

# ---------------------------------------------------------------- output / log
$logDir = if (Test-Path 'D:\') { 'D:\tmp\new-pc-setup' } else { Join-Path $env:TEMP 'new-pc-setup' }
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$Script:Log = Join-Path $logDir ("setup-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))

function Write-Log([string]$msg) {
    Add-Content -Path $Script:Log -Value ("{0}  {1}" -f (Get-Date -Format 'HH:mm:ss'), $msg)
}
function Say([string]$msg, [string]$color = 'Gray') { Write-Host $msg -ForegroundColor $color; Write-Log $msg }
function Head([string]$msg) { Write-Host ''; Write-Host ('=' * 60) -ForegroundColor DarkCyan; Write-Host "  $msg" -ForegroundColor Cyan; Write-Host ('=' * 60) -ForegroundColor DarkCyan }

# ---------------------------------------------------------------- password
function ConvertFrom-Secure([Security.SecureString]$s) {
    $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
    try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
}
function Get-Pbkdf2([string]$pw, [byte[]]$salt, [int]$iter) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($pw)
    $kdf = New-Object Security.Cryptography.Rfc2898DeriveBytes($bytes, $salt, $iter, [Security.Cryptography.HashAlgorithmName]::SHA256)
    try { $kdf.GetBytes(32) } finally { $kdf.Dispose() }
}
function Test-SameBytes([byte[]]$a, [byte[]]$b) {
    if ($a.Length -ne $b.Length) { return $false }
    $diff = 0
    for ($i = 0; $i -lt $a.Length; $i++) { $diff = $diff -bor ($a[$i] -bxor $b[$i]) }
    return ($diff -eq 0)
}
function Test-Password([string]$pw) {
    $parts = (Get-Content -Raw $Script:HashFile).Trim().Split('$')
    if ($parts.Count -ne 4 -or $parts[0] -ne 'pbkdf2-sha256') { throw "password.hash is damaged. Run: setup.cmd -SetPassword" }
    $calc = Get-Pbkdf2 $pw ([Convert]::FromBase64String($parts[2])) ([int]$parts[1])
    return (Test-SameBytes $calc ([Convert]::FromBase64String($parts[3])))
}
function Set-NewPassword {
    Head 'Set password'
    if (Test-Path $Script:HashFile) {
        $old = ConvertFrom-Secure (Read-Host 'Current password' -AsSecureString)
        if (-not (Test-Password $old)) { Say 'Wrong current password. Nothing changed.' Red; return $false }
    }
    $p1 = ConvertFrom-Secure (Read-Host 'New password (min 6 chars)' -AsSecureString)
    $p2 = ConvertFrom-Secure (Read-Host 'Repeat new password' -AsSecureString)
    if ($p1 -ne $p2) { Say 'Passwords do not match. Nothing changed.' Red; return $false }
    if ($p1.Length -lt 6) { Say 'Too short. Nothing changed.' Red; return $false }
    $salt = New-Object byte[] 16
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create(); $rng.GetBytes($salt); $rng.Dispose()
    $hash = Get-Pbkdf2 $p1 $salt $Script:Iterations
    $line = 'pbkdf2-sha256${0}${1}${2}' -f $Script:Iterations, [Convert]::ToBase64String($salt), [Convert]::ToBase64String($hash)
    Set-Content -Path $Script:HashFile -Value $line -Encoding ASCII
    Say "Password saved to $Script:HashFile (salted PBKDF2-SHA256, $Script:Iterations rounds)." Green
    Say 'Commit password.hash to the repo so the next release carries it.' Yellow
    return $true
}
function Unlock {
    if (-not (Test-Path $Script:HashFile)) {
        Say 'No password.hash found - create a password first.' Yellow
        if (-not (Set-NewPassword)) { exit 1 }
        return
    }
    # Non-interactive input for automation/tests; the password itself is still required.
    if ($env:NEWPC_SETUP_PASSWORD) {
        if (Test-Password $env:NEWPC_SETUP_PASSWORD) { Write-Log 'unlocked (env)'; return }
        Say 'Wrong password (NEWPC_SETUP_PASSWORD).' Red; exit 1
    }
    for ($try = 1; $try -le 3; $try++) {
        $pw = ConvertFrom-Secure (Read-Host "Password ($try/3)" -AsSecureString)
        if (Test-Password $pw) { Say 'Unlocked.' Green; return }
        Say 'Wrong password.' Red
        Start-Sleep -Seconds (2 * $try)
    }
    Say 'Too many wrong tries. Bye.' Red
    exit 1
}

# ---------------------------------------------------------------- helpers
function Update-PathEnv {
    $m = [Environment]::GetEnvironmentVariable('Path', 'Machine'); $u = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$m;$u"
}
function Test-Winget { [bool](Get-Command winget -ErrorAction SilentlyContinue) }
function Install-Winget {
    Say 'winget not found - installing App Installer (winget) from Microsoft...' Yellow
    if ($DryRun) { Say '[dry-run] would install App Installer from https://aka.ms/getwinget' DarkYellow; return }
    try {
        $tmp = Join-Path $env:TEMP 'AppInstaller.msixbundle'
        Invoke-WebRequest -UseBasicParsing -Uri 'https://aka.ms/getwinget' -OutFile $tmp
        Add-AppxPackage -Path $tmp
        Update-PathEnv
    } catch { Say "Auto-install failed: $($_.Exception.Message)" Red }
    if (-not (Test-Winget)) {
        Say 'Opening Microsoft Store "App Installer" page - install it, then run setup again.' Yellow
        Start-Process 'ms-windows-store://pdp/?productid=9NBLGGH4NNS1'
        exit 1
    }
}
function Get-MiniTrayMonDir {
    if (Test-Path 'D:\') { 'D:\Programs\MiniTrayMon' } else { Join-Path $env:LOCALAPPDATA 'Programs\MiniTrayMon' }
}
function Test-Installed($item) {
    if ($item.Kind -eq 'github-zip') { return (Test-Path (Join-Path (Get-MiniTrayMonDir) $item.Exe)) }
    if (-not (Test-Winget)) { return $false }
    $null = & winget list --id $item.Id -e --accept-source-agreements --disable-interactivity 2>&1
    return ($LASTEXITCODE -eq 0)
}

# winget exit codes treated as success
$Script:OkCodes = @(0, 3010, -1978335189, -1978335135, -1978334963)   # ok, reboot-needed, no-upgrade, already-installed, installed-newer
function Install-Item($item) {
    if ($item.Kind -eq 'github-zip') { return (Install-GithubZip $item) }
    $wgArgs = @('install', '--id', $item.Id, '-e', '--source', 'winget', '--silent',
              '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
    if ($DryRun) { Say ("[dry-run] winget {0}" -f ($wgArgs -join ' ')) DarkYellow; return 'dry-run' }
    & winget @wgArgs 2>&1 | ForEach-Object { Write-Log "  winget> $_" }
    $code = $LASTEXITCODE
    if ($Script:OkCodes -contains $code) { if ($code -eq 3010) { return 'ok (reboot)' } else { return 'ok' } }
    return ("FAILED (winget exit $code)")
}
function Install-GithubZip($item) {
    $dir = Get-MiniTrayMonDir
    if ($DryRun) { Say "[dry-run] download latest $($item.Repo) release zip -> $dir, autostart on login" DarkYellow; return 'dry-run' }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $rel = Invoke-RestMethod -UseBasicParsing -Uri "https://api.github.com/repos/$($item.Repo)/releases/latest" -Headers @{ 'User-Agent' = 'new-pc-setup' }
        $zipAsset = $rel.assets | Where-Object { $_.name -like '*.zip' } | Select-Object -First 1
        if (-not $zipAsset) { return 'FAILED (no zip in latest release)' }
        $tmp = Join-Path $env:TEMP $zipAsset.name
        Invoke-WebRequest -UseBasicParsing -Uri $zipAsset.browser_download_url -OutFile $tmp
        $shaAsset = $rel.assets | Where-Object { $_.name -eq ($zipAsset.name + '.sha256') } | Select-Object -First 1
        if ($shaAsset) {
            $want = ((Invoke-WebRequest -UseBasicParsing -Uri $shaAsset.browser_download_url).Content -split '\s+')[0].Trim().ToLower()
            $got = (Get-FileHash -Algorithm SHA256 $tmp).Hash.ToLower()
            if ($want -ne $got) { return "FAILED (sha256 mismatch)" }
        }
        Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($item.Exe)) -ErrorAction SilentlyContinue |
            Where-Object { $_.Path -and $_.Path.StartsWith($dir, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Expand-Archive -Path $tmp -DestinationPath $dir -Force
        $exe = Get-ChildItem -Path $dir -Recurse -Filter $item.Exe | Select-Object -First 1
        if (-not $exe) { return "FAILED ($($item.Exe) not in zip)" }
        if ($exe.DirectoryName -ne $dir) { Copy-Item -Path (Join-Path $exe.DirectoryName '*') -Destination $dir -Recurse -Force; $exe = Get-Item (Join-Path $dir $item.Exe) }
        $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
        Set-ItemProperty -Path $runKey -Name 'MiniTrayMon' -Value ('"{0}"' -f $exe.FullName)
        $lnk = Join-Path ([Environment]::GetFolderPath('Programs')) 'MiniTrayMon.lnk'
        $sh = New-Object -ComObject WScript.Shell; $s = $sh.CreateShortcut($lnk); $s.TargetPath = $exe.FullName; $s.WorkingDirectory = $dir; $s.Save()
        Start-Process -FilePath $exe.FullName -WorkingDirectory $dir
        return "ok ($($rel.tag_name))"
    } catch { return "FAILED ($($_.Exception.Message))" }
}

# ---------------------------------------------------------------- selection UI
function Expand-Selection([string]$text, [int]$max) {
    $text = $text.Trim().ToLower()
    if ($text -in @('a', 'all', '*')) { return 1..$max }
    $out = New-Object System.Collections.Generic.List[int]
    foreach ($tok in ($text -split '[,\s]+' | Where-Object { $_ })) {
        if ($tok -match '^(\d+)-(\d+)$') { $a = [int]$matches[1]; $b = [int]$matches[2]; if ($a -gt $b) { $t = $a; $a = $b; $b = $t }; $a..$b | ForEach-Object { $out.Add($_) } }
        elseif ($tok -match '^\d+$') { $out.Add([int]$tok) }
    }
    return @($out | Where-Object { $_ -ge 1 -and $_ -le $max } | Select-Object -Unique)
}
function Show-List($items, [switch]$WithStatus) {
    $i = 0
    foreach ($it in $items) {
        $i++
        $tag = ''
        if ($WithStatus) { if (Test-Installed $it) { $tag = '  [installed]' } }
        Write-Host ("  {0,2}) {1,-26} {2,-12}{3}" -f $i, $it.Name, $it.Key, $tag) -ForegroundColor $(if ($tag) { 'DarkGray' } else { 'White' })
    }
}
function Read-Choice([string]$prompt, [string[]]$valid) {
    while ($true) {
        $c = (Read-Host $prompt).Trim().ToLower()
        if ($valid -contains $c) { return $c }
        Write-Host "  Pick one of: $($valid -join ', ')" -ForegroundColor Yellow
    }
}
function Select-Group {
    Write-Host ''
    Write-Host '  1) PC Apps        (Drive, Claude, Codex, ChatGPT, Ditto, Lightshot, MiniTrayMon, Tailscale, RDM, Brave, Chrome)'
    Write-Host '  2) PC Essentials  (Git, Node.js, Python, uv, Bun, PowerShell 7, Terminal, VS Code, 7-Zip, rg, jq, ...)'
    Write-Host '  3) Both lists'
    Write-Host '  B) Back'
    switch (Read-Choice 'Group' @('1', '2', '3', 'b')) {
        '1' { return @($Script:Catalog | Where-Object { $_.Group -eq 'Apps' }) }
        '2' { return @($Script:Catalog | Where-Object { $_.Group -eq 'Essentials' }) }
        '3' { return @($Script:Catalog) }
        'b' { return $null }
    }
}
function Select-Items {
    $pool = Select-Group
    if (-not $pool) { return $null }
    Head 'Pick items  (examples: 1,3,5   2-6   a = all in this list)'
    Write-Host '  checking what is already installed...' -ForegroundColor DarkGray
    Show-List $pool -WithStatus
    $idx = Expand-Selection (Read-Host 'Numbers') $pool.Count
    if (-not $idx -or $idx.Count -eq 0) { Say 'Nothing picked.' Yellow; return $null }
    return @($idx | ForEach-Object { $pool[$_ - 1] })
}
function Open-Manual {
    Head 'Manual mode - open official download pages in the browser'
    Show-List $Script:Catalog
    $idx = Expand-Selection (Read-Host 'Numbers to open (a = all)') $Script:Catalog.Count
    foreach ($n in $idx) { $it = $Script:Catalog[$n - 1]; Say "open $($it.Name): $($it.Url)"; if (-not $DryRun) { Start-Process $it.Url } }
}
function Show-Status {
    Head 'Status'
    foreach ($g in 'Apps', 'Essentials') {
        Write-Host "  -- $g" -ForegroundColor Cyan
        foreach ($it in ($Script:Catalog | Where-Object { $_.Group -eq $g })) {
            if (Test-Installed $it) { Write-Host ("     [x] {0}" -f $it.Name) -ForegroundColor Green } else { Write-Host ("     [ ] {0}" -f $it.Name) -ForegroundColor DarkGray }
        }
    }
}

# ---------------------------------------------------------------- run
function Invoke-Install($items) {
    Head ("Will install {0} item(s){1}" -f $items.Count, $(if ($DryRun) { '  [DRY RUN - nothing changes]' } else { '' }))
    $items | ForEach-Object { Write-Host "   - $($_.Name)" }
    if (-not $Yes) { if ((Read-Choice 'Continue? (y/n)' @('y', 'n')) -ne 'y') { Say 'Cancelled.' Yellow; return } }
    if (-not (Test-Winget)) { Install-Winget }
    $results = @()
    $n = 0
    foreach ($it in $items) {
        $n++
        Write-Host ''
        Say ("[{0}/{1}] {2}" -f $n, $items.Count, $it.Name) Cyan
        if ((-not $DryRun) -and (Test-Installed $it)) { $r = 'skipped (already installed)' }
        else { $r = Install-Item $it }
        $color = if ($r -like 'FAILED*') { 'Red' } elseif ($r -like 'skipped*') { 'DarkGray' } else { 'Green' }
        Say "   -> $r" $color
        $results += [pscustomobject]@{ Item = $it.Name; Result = $r; Url = $it.Url }
    }
    Update-PathEnv
    Head 'Summary'
    $results | Format-Table Item, Result -AutoSize | Out-String | ForEach-Object { Write-Host $_; Write-Log $_ }
    $failed = @($results | Where-Object { $_.Result -like 'FAILED*' })
    if ($failed.Count -gt 0 -and -not $Yes) {
        if ((Read-Choice "$($failed.Count) failed. Open their download pages for manual install? (y/n)" @('y', 'n')) -eq 'y') {
            $failed | ForEach-Object { Start-Process $_.Url }
        }
    }
    if ($results | Where-Object { $_.Result -like '*reboot*' }) { Say 'Some installs need a reboot to finish.' Yellow }
    Say "Log: $Script:Log" DarkGray
    Say 'Open a NEW terminal so PATH changes (git, node, python, ...) are picked up.' Yellow
}

Write-Host ''
Write-Host "  New PC Setup v$Script:Version" -ForegroundColor Cyan
Write-Log "start v$Script:Version args: $($PSBoundParameters.Keys -join ',') dry=$DryRun"

if ($List) {
    foreach ($g in 'Apps', 'Essentials') { Write-Host "-- $g"; $Script:Catalog | Where-Object { $_.Group -eq $g } | ForEach-Object { Write-Host ("  {0,-12} {1,-26} {2}" -f $_.Key, $_.Name, $(if ($_.Id) { $_.Id } else { $_.Repo })) } }
    exit 0
}
if ($SetPassword) { if (Set-NewPassword) { exit 0 } else { exit 1 } }

Unlock

# non-interactive selections
$picked = $null
if ($All) { $picked = @($Script:Catalog) }
elseif ($Only) {
    $keys = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
    $unknown = @($keys | Where-Object { $k = $_; -not ($Script:Catalog | Where-Object { $_.Key -eq $k }) })
    if ($unknown.Count) { Say "Unknown key(s): $($unknown -join ', ')  (see setup.cmd -List)" Red; exit 2 }
    $picked = @($Script:Catalog | Where-Object { $keys -contains $_.Key })
}
elseif ($Apps -or $Essentials) {
    $picked = @($Script:Catalog | Where-Object { ($Apps -and $_.Group -eq 'Apps') -or ($Essentials -and $_.Group -eq 'Essentials') })
}
if ($picked) { Invoke-Install $picked; exit 0 }

# interactive menu
while ($true) {
    Head 'Main menu'
    Write-Host '  1) Install ALL        (every app + every essential)'
    Write-Host '  2) SELECT             (choose Apps / Essentials, then pick items)'
    Write-Host '  3) MANUAL             (open official download pages instead)'
    Write-Host '  4) STATUS             (show what is already installed)'
    Write-Host '  5) Change password'
    Write-Host '  Q) Quit'
    switch (Read-Choice 'Choice' @('1', '2', '3', '4', '5', 'q')) {
        '1' { Invoke-Install @($Script:Catalog) }
        '2' { $sel = Select-Items; if ($sel) { Invoke-Install $sel } }
        '3' { Open-Manual }
        '4' { Show-Status }
        '5' { [void](Set-NewPassword) }
        'q' { Say 'Bye.'; exit 0 }
    }
}
