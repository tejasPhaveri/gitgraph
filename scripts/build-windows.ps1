# Build, test and package the Windows app. Run in PowerShell 7 with Git, Clang, and the
# Visual Studio C++ tools and Windows SDK installed. The pinned compiler is downloaded.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$version = '0.0.23'
$expected = '5db3eb5c56217271f373b0000e5e6f8943a2eb22bf043af9d9da8aa95a2869dc'
$tools = Join-Path $root ".build\toolchain-windows-$version"
$blood = Join-Path $tools 'bin\blood.exe'
if (-not (Test-Path $blood)) {
    New-Item -Force -ItemType Directory -Path $tools | Out-Null
    $zip = Join-Path $root '.build\blood-windows.zip'
    Invoke-WebRequest "https://github.com/anomalyco/blood/releases/download/v$version/blood-$version-windows-x86_64.zip" -OutFile $zip
    if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $expected) { throw 'The compiler download does not match its checksum.' }
    Expand-Archive $zip -DestinationPath $tools
}
$dist = Join-Path $root 'dist'
$stage = Join-Path $root ('.build\windows-' + [guid]::NewGuid().ToString('N'))
$exe = Join-Path $stage 'DAL-gitgraph.exe'
New-Item -Force -ItemType Directory -Path $dist, $stage | Out-Null

function Invoke-Checked([string] $what, [scriptblock] $run) {
    Write-Output "== $what"
    & $run
    if ($LASTEXITCODE -ne 0) { throw "$what failed ($LASTEXITCODE)" }
}

# The app is a window program, so PowerShell would not wait for it or see its exit code.
function Invoke-App([string[]] $arguments) {
    $p = Start-Process -FilePath $exe -ArgumentList $arguments -PassThru -NoNewWindow
    if (-not $p.WaitForExit(60000)) { $p.Kill(); throw "The app did not exit: $arguments" }
    if ($p.ExitCode -ne 0) { throw "The app failed ($($p.ExitCode)): $arguments" }
}

$env:GIT_CONFIG_NOSYSTEM = '1'
$env:GIT_CONFIG_GLOBAL = 'NUL'
$env:BLOOD_NO_VERDICT_CACHE = '1'
Push-Location (Join-Path $root 'app')
try {
    Invoke-Checked 'fetch' { & $blood pkg fetch }
    Invoke-Checked 'check' { & $blood check }
    Invoke-Checked 'lint' { & $blood lint }
    Invoke-Checked 'build' { & $blood build dal_gitgraph.main --release -o $exe }
    Invoke-Checked 'test' { & $blood test --engine native --show-output --all-errors }
} finally { Pop-Location }

$sample = Join-Path $stage 'sample'
Invoke-Checked 'sample repository' { git init -q -b main $sample }
Set-Content -Path (Join-Path $sample 'sample.txt') -Value 'Hello Windows'
Invoke-Checked 'stage' { git -C $sample add . }
Invoke-Checked 'commit' { git -C $sample -c user.name=Mira -c user.email=mira@example.invalid commit -q -m 'First commit' }
Invoke-App @('--smoke-window', '--repo', "`"$sample`"")
Get-ChildItem $stage | Format-Table Name, Length
Copy-Item $exe (Join-Path $dist 'DAL-gitgraph.exe')
