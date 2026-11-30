$ErrorActionPreference = 'Stop'
Push-Location (Resolve-Path "$PSScriptRoot/..")
try {
    cobc -x -free -Wall -o products.exe src/products.cob src/db_bridge.c
    if ($LASTEXITCODE -ne 0) { throw 'Falha na compilacao' }
} finally { Pop-Location }
