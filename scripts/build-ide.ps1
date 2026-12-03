$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path "$PSScriptRoot/..").Path
$ideDir = Join-Path $projectRoot 'ide'
New-Item -ItemType Directory -Force -Path $ideDir | Out-Null

& gcc -c -O2 -o (Join-Path $ideDir 'db_bridge.o') (Join-Path $projectRoot 'src/db_bridge.c')
if ($LASTEXITCODE -ne 0) { throw 'Falha ao compilar a ponte C' }
& ar rcs (Join-Path $ideDir 'libdbbridge.a') (Join-Path $ideDir 'db_bridge.o')
if ($LASTEXITCODE -ne 0) { throw 'Falha ao criar a biblioteca da IDE' }
Write-Output "Biblioteca pronta: $(Join-Path $ideDir 'libdbbridge.a')"
