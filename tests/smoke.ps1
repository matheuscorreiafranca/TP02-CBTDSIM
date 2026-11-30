$ErrorActionPreference = 'Stop'
Push-Location (Resolve-Path "$PSScriptRoot/..")
try {
    & ./scripts/build.ps1
    if ($LASTEXITCODE -ne 0) { throw 'Build falhou' }
    cobc -x -free -o check-key.exe tests/index-key.cob
    if ($LASTEXITCODE -ne 0) { throw 'Build do teste de chave falhou' }
    if ($env:LIBPQ_DIR) { $env:PATH = "$env:LIBPQ_DIR;$env:PATH" }
    if (-not $env:PG_CONNINFO) { throw 'Defina PG_CONNINFO para um banco de testes vazio' }
    $inputLines = @('1','1','2','10','Teclado','100.00','5','3','10','4','10','Teclado Novo','110.00','4','5','10','N','3','10','5','10','S','3','10','2','11','Caneta','1.00','1','2','12','','1.00','1','6','7','6','7','8')
    $outputText = ($inputLines | & ./products.exe 2>&1) -join "`n"
    $expected = @('Importados: +0000000003 | Rejeitados: +0000000003',
        'Importados: +0000000000 | Rejeitados: +0000000006',
        'Produto incluido.', 'Produto alterado.', 'Exclusao cancelada.',
        'Produto excluido.', 'Produto nao encontrado.', 'Campos invalidos.',
        'duplicate key value', 'Exportados: +0000000003')
    foreach ($fragment in $expected) {
        if (-not $outputText.Contains($fragment)) { throw "Ausente: $fragment`n$outputText" }
    }
    if (([regex]::Matches($outputText, '000002 \| Caneta')).Count -ne 2) { throw 'Reexportacao/listagem falhou' }
    $keyResult = & ./check-key.exe
    if ($LASTEXITCODE -ne 0 -or $keyResult -notmatch 'Caneta -> 000002') { throw 'Chave alternativa falhou' }
    Write-Output 'PASS: importacao, reimportacao, CRUD, validacao, exportacao, reexportacao, listagem e chave alternativa'
} finally { Pop-Location }
