# Build, test and package the Windows app. Run in PowerShell 7 with Git, Clang, and the
# Visual Studio C++ tools, Windows SDK and Inno Setup 6 installed. The pinned compiler is
# downloaded. -Version builds an older or newer number, to test updates.
param([string] $Version = '')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$compiler = '0.0.23'
$expected = '5db3eb5c56217271f373b0000e5e6f8943a2eb22bf043af9d9da8aa95a2869dc'
$tools = Join-Path $root ".build\toolchain-windows-$compiler"
$blood = Join-Path $tools 'bin\blood.exe'
if (-not (Test-Path $blood)) {
    New-Item -Force -ItemType Directory -Path $tools | Out-Null
    $zip = Join-Path $root '.build\blood-windows.zip'
    Invoke-WebRequest "https://github.com/anomalyco/blood/releases/download/v$compiler/blood-$compiler-windows-x86_64.zip" -OutFile $zip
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
# TEMP can hold a short name such as ADMINI~1, but Git answers with the long one.
$env:TEMP = $env:TMP = Join-Path $env:LOCALAPPDATA 'Temp'
$source = Join-Path $root 'app'
if ($Version) {
    # Change the number in a copy, never in the checkout.
    $source = Join-Path $stage 'app'
    Copy-Item -Recurse (Join-Path $root 'app') $source
    foreach ($edit in @(@('version.blood', '(APP_VERSION: str = )"[^"]*"'), @('package.blood', '(?m)^( *version: )"[^"]*"'))) {
        $path = Join-Path $source $edit[0]
        [IO.File]::WriteAllText($path, ([IO.File]::ReadAllText($path) -replace $edit[1], "`$1`"$Version`""))
    }
}
$appVersion = [regex]::Match([IO.File]::ReadAllText((Join-Path $source 'version.blood')), 'APP_VERSION: str = "([^"]*)"').Groups[1].Value
Push-Location $source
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
$reported = (& $exe --version | Out-String).Trim()
if ($reported -ne "DAL-gitgraph $appVersion") { throw "The app reports '$reported' instead of version $appVersion." }
Invoke-App @('--smoke-window', '--repo', "`"$sample`"")
Get-ChildItem $stage | Format-Table Name, Length

# An .ico file can hold the PNG as it is, behind a 22-byte header.
$png = [IO.File]::ReadAllBytes((Join-Path $root 'assets\DAL-gitgraph.png'))
$ico = [IO.MemoryStream]::new()
$w = [IO.BinaryWriter]::new($ico)
$w.Write([byte[]](0, 0, 1, 0, 1, 0, 0, 0, 0, 0, 1, 0, 32, 0))
$w.Write([uint32] $png.Length)
$w.Write([uint32] 22)
$w.Write($png)
[IO.File]::WriteAllBytes((Join-Path $stage 'DAL-gitgraph.ico'), $ico.ToArray())
Copy-Item -Recurse (Join-Path $root 'assets\Blood') (Join-Path $stage 'Blood')
$iscc = @((Get-Command iscc -ErrorAction SilentlyContinue).Source, "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe") | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $iscc) { throw 'Install Inno Setup 6.' }
Invoke-Checked 'setup program' { & $iscc /Qp "/DAppVersion=$appVersion" "/DStage=$stage" (Join-Path $root 'scripts\windows.iss') }

$suffix = if ($Version) { "-$Version" } else { '' }
Copy-Item $exe (Join-Path $dist "DAL-gitgraph-Windows-x64$suffix.exe")
Copy-Item (Join-Path $stage 'DAL-gitgraph-Windows-x64-Setup.exe') (Join-Path $dist "DAL-gitgraph-Windows-x64-Setup$suffix.exe")
Get-FileHash (Join-Path $dist '*.exe') | Format-Table Hash, Path -AutoSize -Wrap
