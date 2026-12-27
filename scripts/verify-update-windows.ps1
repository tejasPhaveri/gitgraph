# Install an older build with its setup program, update it to dist\feed through its window,
# and check that the new version opens. Build both first:
#   scripts\build-windows.ps1 -Version 0.0.1     then     scripts\build-windows.ps1
# Move the older setup program to dist\old. dist\feed holds the files signed by scripts/release.sh.
# This installs DAL-gitgraph for the current user and removes it again at the end.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$feed = Join-Path $root 'dist\feed'
$version = (Get-Content (Join-Path $feed 'update.json') -Raw | ConvertFrom-Json).version
$folder = Join-Path $env:LOCALAPPDATA 'Programs\DAL-gitgraph'
$exe = Join-Path $folder 'DAL-gitgraph.exe'
if (Test-Path $exe) { throw 'DAL-gitgraph is already installed here. Use a clean machine.' }

function Expect([string] $wanted) {
    $found = (& $exe --version | Out-String).Trim()
    if ($found -ne "DAL-gitgraph $wanted") { throw "Expected version $wanted but found '$found'." }
}
function Start-App([string[]] $arguments) {
    $p = Start-Process $exe -ArgumentList $arguments -PassThru -RedirectStandardError (Join-Path $env:TEMP 'dal-error.txt') -RedirectStandardOutput (Join-Path $env:TEMP 'dal-output.txt')
    if (-not $p.WaitForExit(180000)) { $p.Kill(); throw "The app did not exit: $arguments" }
    $p.ExitCode
}
function Refuse([string] $what, [string] $bad) {
    if ((Start-App @('--self-update', '--update-feed', "`"$bad`"")) -eq 0) { throw "Accepted $what." }
    Expect '0.0.1'
    Write-Output "Refused ${what}: $(Get-Content (Join-Path $env:TEMP 'dal-error.txt') -Raw)"
}
function New-Feed {
    $copy = Join-Path $env:TEMP ('dal-feed-' + [guid]::NewGuid().ToString('N'))
    Copy-Item -Recurse $feed $copy
    $copy
}

$setup = Start-Process (Join-Path $root 'dist\old\DAL-gitgraph-Windows-x64-Setup-0.0.1.exe') -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -PassThru -Wait
if ($setup.ExitCode -ne 0) { throw "Setup failed ($($setup.ExitCode))." }
Expect '0.0.1'
$bad = New-Feed
$json = Join-Path $bad 'update.json'
[IO.File]::WriteAllText($json, [IO.File]::ReadAllText($json).Replace("`"$version`"", '"99.0.0"'))
Refuse 'an edited description' $bad
$bad = New-Feed
Remove-Item (Join-Path $bad 'update.json.sig')
Refuse 'an unsigned update' $bad
$bad = New-Feed
[IO.File]::AppendAllText((Join-Path $bad 'DAL-gitgraph-Windows-x64.exe'), 'x')
Refuse 'a longer download' $bad

if ((Start-App @('--smoke-update', '--update-feed', "`"$feed`"")) -ne 0) { throw "The update failed: $(Get-Content (Join-Path $env:TEMP 'dal-error.txt') -Raw)" }
Start-Sleep 3
$running = Get-Process DAL-gitgraph -ErrorAction SilentlyContinue
if (-not $running) { throw 'The new version did not open.' }
Expect $version
$running | Stop-Process
Start-Sleep 1
if ((Get-FileHash $exe).Hash -ne (Get-FileHash (Join-Path $feed 'DAL-gitgraph-Windows-x64.exe')).Hash) { throw 'The installed program differs from the update.' }
if ((Start-App @('--self-update', '--update-feed', "`"$feed`"")) -ne 0) { throw 'The updated app could not check again.' }
if (Test-Path "$exe.old") { throw 'The old version was left behind.' }
$entry = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\DAL-gitgraph_is1'
if ($entry.DisplayVersion -ne $version -or $entry.DisplayName -ne 'DAL-gitgraph') { throw "Windows Settings shows $($entry.DisplayName) $($entry.DisplayVersion)." }
Start-Process (Join-Path $folder 'unins000.exe') -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES' -Wait
Write-Output "Updated 0.0.1 to $version, reopened it, and uninstalled it."
