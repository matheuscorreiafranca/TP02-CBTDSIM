$ErrorActionPreference = 'Stop'
Push-Location (Resolve-Path "$PSScriptRoot/..")
try {
    if (-not (Test-Path products.exe)) { & "$PSScriptRoot/build.ps1" }
    if ($env:LIBPQ_DIR) { $env:PATH = "$env:LIBPQ_DIR;$env:PATH" }
    & ./products.exe
} finally { Pop-Location }
