# Offline tests for setup.ps1. Run: powershell -NoProfile -ExecutionPolicy Bypass -File tests\run-tests.ps1 -Password <pw>
# Nothing is installed: install paths run only with -DryRun.
param([Parameter(Mandatory = $true)][string]$Password)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$setup = Join-Path $root 'setup.ps1'
$fail = 0; $pass = 0
function Check([string]$name, [bool]$ok) {
    if ($ok) { $script:pass++; Write-Host "PASS $name" -ForegroundColor Green } else { $script:fail++; Write-Host "FAIL $name" -ForegroundColor Red }
}
function Run([string[]]$a, [string]$pw) {
    $env:NEWPC_SETUP_PASSWORD = $pw
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $setup @a 2>&1 | Out-String
    $code = $LASTEXITCODE
    Remove-Item Env:\NEWPC_SETUP_PASSWORD -ErrorAction SilentlyContinue
    return @{ Out = $out; Code = $code }
}

# 1. parses cleanly
$tok = $null; $err = $null
$ast = [Management.Automation.Language.Parser]::ParseFile($setup, [ref]$tok, [ref]$err)
Check 'setup.ps1 parses' ($err.Count -eq 0)

# 2. load the functions only (not the main body) and unit-test them
$ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] }, $false) | ForEach-Object { . ([scriptblock]::Create($_.Extent.Text)) }
$Script:HashFile = Join-Path $root 'password.hash'
Check 'Expand-Selection 1,3,5-7'   ((@(Expand-Selection '1,3,5-7' 10) -join ',') -eq '1,3,5,6,7')
Check 'Expand-Selection a'         ((@(Expand-Selection 'a' 4) -join ',') -eq '1,2,3,4')
Check 'Expand-Selection range rev' ((@(Expand-Selection '4-2' 9) -join ',') -eq '2,3,4')
Check 'Expand-Selection clamps'    ((@(Expand-Selection '0, 2, 99, x' 5) -join ',') -eq '2')
Check 'Expand-Selection dupes'     ((@(Expand-Selection '2 2 1-2' 5) -join ',') -eq '2,1')
Check 'Expand-Selection huge range'  ((@(Expand-Selection '1-99999999999 3-999999' 5) -join ',') -eq '3,4,5')
Check 'Get-TextContent byte[]'     ((Get-TextContent @{ Content = [Text.Encoding]::ASCII.GetBytes("abc123 *f.zip`n") }) -eq 'abc123 *f.zip')
Check 'Test-Password right'      (Test-Password $Password)
Check 'Test-Password wrong'        (-not (Test-Password ($Password + 'x')))
Check 'Test-SameBytes len'         (-not (Test-SameBytes ([byte[]](1, 2)) ([byte[]](1, 2, 3))))

# 3. catalog sanity
$cat = Invoke-Expression ($ast.FindAll({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq '$Script:Catalog' }, $true) | Select-Object -First 1).Right.Extent.Text
$keys = @($cat | ForEach-Object { $_.Key })
Check 'catalog has 13 apps'        (@($cat | Where-Object { $_.Group -eq 'Apps' }).Count -eq 13)
Check 'catalog keys unique'        (($keys | Select-Object -Unique).Count -eq $keys.Count)
Check 'every item has Url'         (-not ($cat | Where-Object { -not $_.Url }))
Check 'winget items have Id'       (-not ($cat | Where-Object { $_.Kind -eq 'winget' -and -not $_.Id }))

# 4. end-to-end (dry-run / no install)
$r = Run @('-List') ''
Check '-List exit 0 + shows brave' ($r.Code -eq 0 -and $r.Out -match 'Brave.Brave')
$r = Run @('-All', '-DryRun', '-Yes') ($Password + 'nope')
Check 'wrong password -> exit 1'   ($r.Code -eq 1 -and $r.Out -match 'Wrong password')
$r = Run @('-All', '-DryRun', '-Yes') $Password
Check '-All dry-run exit 0'        ($r.Code -eq 0)
Check '-All dry-run lists 28'      ($r.Out -match 'Will install 28 item')
Check '-All dry-run winget cmd'    ($r.Out -match 'winget install --id Git.Git -e')
Check '-All dry-run minitraymon'   ($r.Out -match 'NazmulGit/MiniTrayMon')
$r = Run @('-Only', 'git,brave', '-DryRun', '-Yes') $Password
Check '-Only 2 items'              ($r.Code -eq 0 -and $r.Out -match 'Will install 2 item')
$r = Run @('-Only', 'nosuch', '-DryRun', '-Yes') $Password
Check '-Only unknown -> exit 2'    ($r.Code -eq 2)
$r = Run @('-Only', 'git', '-DryRun', '-Yes') $Password
Check '-Only 1 item counts 1 (no unroll)' ($r.Code -eq 0 -and $r.Out -match 'Will install 1 item' -and $r.Out -match '\[1/1\]')
$r = Run @('-Only', 'clipfox', '-DryRun', '-Yes') $Password
Check 'clipfox dry-run: arch asset + silent args' ($r.Code -eq 0 -and $r.Out -match 'NazmulGit/ClipFox \*-win-(x64|arm64)-setup\.exe' -and $r.Out -match '/VERYSILENT' -and $r.Out -match '/DIR=')
$r = Run @('-Essentials', '-Only', 'clipfox,git', '-DryRun', '-Yes') $Password
Check 'flags combine (union, no dupes)' ($r.Code -eq 0 -and $r.Out -match 'Will install 16 item')
$r = Run @('-Essentials', '-DryRun', '-Yes') $Password
Check '-Essentials 15 items'       ($r.Out -match 'Will install 15 item')

Write-Host ''
Write-Host "RESULT pass=$pass fail=$fail"
if ($fail) { exit 1 } else { exit 0 }
