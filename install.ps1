# New PC Setup - one-line bootstrap for any Windows terminal (PowerShell or cmd).
#
#   PowerShell:  irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1 | iex
#   cmd:         powershell -NoProfile -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1 | iex"
#   with flags:  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/install.ps1))) -Apps -DryRun
#
# Downloads setup.ps1 + password.hash of the LATEST RELEASE into %TEMP%\new-pc-setup-run and runs it in a
# child PowerShell, so the password prompt and menu work and `exit` never closes your terminal.
# Env overrides (testing): NEWPC_REF = git ref/tag to use, NEWPC_BASE = base URL instead of raw.githubusercontent.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$SetupArgs)

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
$repo = 'NazmulGit/New-PC-Setup'

$ref = $env:NEWPC_REF
if (-not $ref) {
    try { $ref = (Invoke-RestMethod -UseBasicParsing -Uri "https://api.github.com/repos/$repo/releases/latest" -Headers @{ 'User-Agent' = 'new-pc-setup' }).tag_name }
    catch { $ref = 'main' }
}
$base = if ($env:NEWPC_BASE) { $env:NEWPC_BASE.TrimEnd('/') } else { "https://raw.githubusercontent.com/$repo/$ref" }

$dir = Join-Path $env:TEMP 'new-pc-setup-run'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Write-Host "New PC Setup: fetching $ref ..." -ForegroundColor Cyan
foreach ($f in 'setup.ps1', 'password.hash') {
    $resp = Invoke-WebRequest -UseBasicParsing -Uri "$base/$f"
    $text = if ($resp.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($resp.Content) } else { [string]$resp.Content }
    [IO.File]::WriteAllText((Join-Path $dir $f), $text, (New-Object Text.UTF8Encoding($false)))
}

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dir 'setup.ps1') @SetupArgs
$global:LASTEXITCODE = $LASTEXITCODE
