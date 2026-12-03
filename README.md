# TP02 CBTDSIM — Gerenciamento de produtos em COBOL

Trabalho da segunda avaliação de DSM (COBOL), IFSP Campus Cubatão, 2026. O programa lê um arquivo sequencial, mantém produtos em PostgreSQL e exporta um arquivo indexado nativo de GnuCOBOL. A especificação original é `P2 - Trabalho banco de dados (DSM - Cobol 2026.docx.pdf` (fornecida separadamente).

## Tecnologias e arquitetura

- GnuCOBOL 3.1.2, programa `src/products.cob`: menu, validações, importação, CRUD, exportação e listagem.
- PostgreSQL 16: persistência relacional, PK, UNIQUE e CHECK.
- `src/db_bridge.c`: ponte mínima para `libpq.dll`, com `PQexecParams` e parâmetros SQL. Não contém regras de negócio. Carregamento dinâmico evita incompatibilidade de ligação de DLL no Windows.
- Arquivo `data/products.txt`: registros `ID|nome|preço|estoque`, um por linha. Inclui duplicata e entradas inválidas para demonstração.
- Arquivo `products.idx`: `ORGANIZATION IS INDEXED`, chave primária `indexed-id`, chave alternativa `indexed-name`. É recriado com `OPEN OUTPUT` a cada exportação.

A modelagem está em `sql/schema.sql`: `id INTEGER PRIMARY KEY`, `name VARCHAR(60) NOT NULL UNIQUE`, `price NUMERIC(10,2) NOT NULL`, `stock INTEGER NOT NULL`; restrições CHECK impedem ID não positivo, nome vazio e valores negativos. O nome é único para permitir a chave alternativa sem ambiguidades.

## Pré-requisitos e execução no Windows

1. Instale GnuCOBOL (com `cobc` no PATH), Docker Desktop e uma distribuição de `libpq.dll` compatível com o Windows (por exemplo, a instalada com PostgreSQL ou PHP). A DLL e suas dependências devem estar no PATH.
2. Inicie o banco de demonstração: `docker run --name tp02-postgres -e POSTGRES_DB=products -e POSTGRES_USER=products -e POSTGRES_PASSWORD=products -p 5432:5432 -d postgres:16-alpine`. Estes valores são somente para o contêiner local de demonstração; escolha credenciais próprias em outro ambiente.
3. No PowerShell, na raiz do projeto: `$env:LIBPQ_DIR='C:\caminho\para\pasta\da\dll'` e `$env:PG_CONNINFO='host=localhost port=5432 dbname=products user=products password=products'`.
4. Execute `./scripts/build.ps1` e `./scripts/run.ps1`.

A tabela é criada automaticamente ao iniciar. O script SQL permite criá-la previamente com `psql -f sql/schema.sql`. Se `PG_CONNINFO` faltar ou a conexão falhar, o programa informa o erro e encerra. Nenhuma senha real é versionada.

## Uso e demonstração


### Apresentação no OpenCobolIDE 4.7.6

O OpenCobolIDE compila um arquivo principal por vez. Para usar F8/F5 com a ponte PostgreSQL, execute `./scripts/build-ide.ps1` uma vez para criar `ide/libdbbridge.a`. Na aba **Compiler** das preferências, escolha o GnuCOBOL 3.1.2, marque **Free format**, adicione a pasta absoluta `ide` em **Library search path (-L)** e `dbbridge` em **Libraries (-l)**. Aponte `COB_CONFIG_DIR` e `COB_COPY_DIR` para `share/gnucobol/config` e `share/gnucobol/copy` da mesma instalação; ajuste também `PATH`, `COB_INCLUDE_PATH` e `COB_LIB_PATH` para essa instalação. Na aba **Run**, use a raiz deste projeto como **Working directory**, configure `PG_CONNINFO` e inclua a pasta da `libpq.dll` no `PATH`. Abra `src/products.cob`, pressione F8 para compilar e F5 para executar. O PostgreSQL precisa estar em execução antes de F5.

Se `src/db_bridge.c` mudar, execute `./scripts/build-ide.ps1` novamente e use **Rebuild** na IDE. As preferências do OpenCobolIDE são globais e podem afetar outros programas abertos nele.

Na primeira importação (opção 1), a amostra produz 3 importados e 3 rejeitados. Na reimportação, produz 0 importados e 6 rejeitados. A opção 2 pede ID, nome, preço com ponto decimal e estoque. As opções 3 e 5 pedem ID; a 5 solicita confirmação `S/N`. A opção 4 pede ID e novos dados. A 6 recria `products.idx` a partir do banco; a 7 lista esse arquivo, mesmo que o banco tenha mudado desde a exportação.

Roteiro sugerido ao professor:

1. Mostrar a tabela em `sql/schema.sql` e as seis linhas de `data/products.txt`.
2. Importar duas vezes e apontar as contagens; consultar IDs 1 e 99.
3. Incluir ID 10, consultar, alterar, consultar novamente; cancelar exclusão e confirmar que persiste; excluir e consultar de novo.
4. Tentar ID duplicado, nome duplicado e preço inválido para mostrar os erros.
5. Exportar, listar, exportar novamente e listar para provar substituição sem duplicação.
6. Executar `tests/index-key.cob` para demonstrar leitura pela chave alternativa `Caneta`.
7. Alterar temporariamente `PG_CONNINFO` para porta indisponível e mostrar o erro de conexão.

## Testes executáveis

Para gerar o vídeo de demonstração com saídas reais e verificações de cenários normais e erros, instale `python -m pip install pillow imageio imageio-ffmpeg` e execute `python scripts/record-demo.py` após compilar o projeto. O script cria um banco exclusivo de demonstração no contêiner `tp02-postgres` e uma pasta isolada para os arquivos indexados; o vídeo e a transcrição ficam em `recordings/`. Os bancos de demonstração são preservados para conferência. O vídeo é uma apresentação da saída do programa, não uma captura da interface do OpenCobolIDE.

Use um banco **vazio e exclusivo de testes**: `docker exec tp02-postgres createdb -U products products_test`; configure `PG_CONNINFO` com `dbname=products_test`; execute `./tests/smoke.ps1`. O teste compila os programas, verifica importação/reimportação, inclusão, consulta, alteração, cancelamento e confirmação de exclusão, inexistência, duplicidade, entrada inválida, exportação/reexportação, listagem e busca pela chave alternativa. Para repetir, recrie apenas o banco `products_test`. O teste não apaga dados automaticamente.

## Matriz de rastreabilidade

| Critério do PDF | Pontos | Implementação | Verificação |
|---|---:|---|---|
| Leitura e processamento sequencial | 1,0 | `source-file`, `import-products` | `tests/smoke.ps1`: 3/3 e 0/6 |
| Gravação e integração relacional | 1,5 | `db_bridge.c`, SQL parametrizado, `sql/schema.sql` | Importação e consulta; consulta SQL externa |
| Inclusão e consulta | 1,5 | `insert-product`, `find-product` | `tests/smoke.ps1` |
| Alteração e exclusão | 1,5 | `update-product`, `delete-product` | `tests/smoke.ps1`, inclusive cancelamento |
| Exportação indexada | 1,0 | `indexed-file`, `export-products` | Reexportação e `tests/index-key.cob` |
| Telas e menu | 1,5 | `main`, `read-fields`, `display-product` | Execução interativa e teste funcional |
| Relatório/listagem | 1,0 | `list-indexed` | Duas listagens no teste |
| Erros e organização | 1,0 | status de arquivos, mensagens SQL, validações | Duplicidade, inválidos, conexão indisponível |

## Limitações

A amostra e a conexão padrão são voltadas à demonstração local. O nome deve ser único para funcionar como chave alternativa. A tela de listagem usa largura fixa e não pagina resultados. O arquivo indexado é um retrato do banco no momento da exportação; atualize-o com a opção 6 após modificar produtos.
