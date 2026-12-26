# Run in an x64 Native Tools prompt with Blood 0.0.23, Clang, the Windows SDK and Git on PATH.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$out = Join-Path $root 'dist'
$exe = Join-Path $out 'DAL-gitgraph.exe'
New-Item -Force -ItemType Directory -Path $out | Out-Null
function Invoke-BloodStep {
    & blood @args
    if ($LASTEXITCODE -ne 0) { throw "Blood step failed ($LASTEXITCODE)" }
}
Push-Location (Join-Path $root 'app')
try {
    Invoke-BloodStep pkg fetch
    Invoke-BloodStep check
    Invoke-BloodStep lint
    Invoke-BloodStep build dal_gitgraph.main --release -o $exe
    $sample = Join-Path ([System.IO.Path]::GetTempPath()) ("dal-gitgraph-" + [guid]::NewGuid().ToString('N'))
    & git init -q -b main $sample
    if ($LASTEXITCODE -ne 0) { throw 'Could not prepare the temporary Git repository' }
    Set-Content -Path (Join-Path $sample 'sample.txt') -Value 'Hello Windows'
    & $exe --repo $sample --smoke-window
    if ($LASTEXITCODE -ne 0) { throw "Windows smoke test failed ($LASTEXITCODE)" }
    Write-Output "Window smoke test passed. Test repository is in $sample"
} finally {
    Pop-Location
}
