# Evidências de validação (30/11/2026)

Ambiente: Windows, GnuCOBOL 3.1.2, PostgreSQL 16 Alpine em Docker, libpq.dll disponível em `C:\php`. Banco `products_test` recriado antes do teste.

- `./tests/smoke.ps1`: `PASS: importacao, reimportacao, CRUD, validacao, exportacao, reexportacao, listagem e chave alternativa`.
- Importação inicial: 3 importados, 3 rejeitados. Reimportação: 0 importados, 6 rejeitados.
- Consulta SQL independente após o teste: `1|Caderno|12.50|10`, `2|Caneta|3.20|50`, `3|Borracha|2.00|20`.
- Teste da chave alternativa: `Chave alternativa: Caneta -> 000002`.
- Conexão com porta 5999 e timeout de 2 segundos: `Erro SQL: timeout expired` e `Falha de conexao com PostgreSQL.`.

O teste funcional verifica também inclusão, alteração, consulta, exclusão cancelada e confirmada, inexistência, nome duplicado, entrada inválida, duas exportações e duas listagens. A validação é local; a execução em outro computador depende de GnuCOBOL, PostgreSQL e libpq disponíveis nesse ambiente.
