       >>SOURCE FORMAT FREE
identification division.
program-id. products.
environment division.
input-output section.
file-control.
    select source-file assign to "data/products.txt"
        organization is line sequential file status is source-status.
    select indexed-file assign to "products.idx"
        organization is indexed access mode is dynamic
        record key is indexed-id
        alternate record key is indexed-name
        file status is indexed-status.
data division.
file section.
fd source-file.
01 source-line pic x(256).
fd indexed-file.
01 indexed-record.
   05 indexed-id pic 9(6).
   05 indexed-name pic x(60).
   05 indexed-price pic 9(8)v99.
   05 indexed-stock pic 9(8).
working-storage section.
01 source-status pic xx.
01 indexed-status pic xx.
01 option-text pic x(8).
01 answer pic x.
01 sql-text pic x(512).
01 db-id pic x(12).
01 db-name pic x(60).
01 db-price pic x(12).
01 db-stock pic x(8).
01 db-message pic x(256).
01 rc usage binary-long signed.
01 imported usage binary-long.
01 rejected usage binary-long.
01 exported usage binary-long.
01 eof pic 9.
01 valid-input pic 9.
01 id-number pic 9(6).
01 price-number pic 9(8)v99.
01 stock-number pic 9(8).
procedure division.
main.
    call static "db_connect" returning rc
    if rc not = 0
        perform show-db-error
        display "Falha de conexao com PostgreSQL."
        goback
    end-if
    move "create table if not exists products (id integer primary key check (id > 0), name varchar(60) not null unique check (length(trim(name)) > 0), price numeric(10,2) not null check (price >= 0), stock integer not null check (stock >= 0))" to sql-text
    perform run-sql
    if rc not = 0
        perform show-db-error
        call static "db_close"
        goback
    end-if
    perform until option-text = "8"
        display space
        display "===== GERENCIAMENTO DE PRODUTOS ====="
        display "1 Importar arquivo sequencial"
        display "2 Incluir produto"
        display "3 Consultar por ID"
        display "4 Alterar produto"
        display "5 Excluir produto"
        display "6 Exportar arquivo indexado"
        display "7 Listar arquivo indexado"
        display "8 Encerrar"
        display "Opcao: " with no advancing
        accept option-text
        evaluate option-text
            when "1" perform import-products
            when "2" perform insert-product
            when "3" perform find-product
            when "4" perform update-product
            when "5" perform delete-product
            when "6" perform export-products
            when "7" perform list-indexed
            when "8" display "Sistema encerrado."
            when other display "Opcao invalida."
        end-evaluate
    end-perform
    call static "db_close"
    goback.
run-sql.
    call static "db_run" using by reference sql-text db-id
        db-name db-price db-stock returning rc.
show-db-error.
    call static "db_error" using by reference db-message
    display "Erro SQL: " function trim(db-message).
read-fields.
    move 1 to valid-input
    display "ID (1 a 999999): " with no advancing
    accept db-id
    display "Nome (ate 60 caracteres): " with no advancing
    accept db-name
    display "Preco (ex: 12.50): " with no advancing
    accept db-price
    display "Estoque (inteiro): " with no advancing
    accept db-stock
    perform validate-fields.
validate-fields.
    move 1 to valid-input
    if function trim(db-id) = spaces or
       function trim(db-id) is not numeric or
       function length(function trim(db-id)) > 6 or
       function numval(db-id) = 0
        move 0 to valid-input
    end-if
    if function trim(db-name) = spaces
        move 0 to valid-input
    end-if
    if function trim(db-price) = spaces or
       function test-numval(db-price) not = 0 or
       function numval(db-price) < 0 or
       function numval(db-price) > 99999999.99
        move 0 to valid-input
    end-if
    if function trim(db-stock) = spaces or
       function trim(db-stock) is not numeric or
       function numval(db-stock) > 99999999
        move 0 to valid-input
    end-if.
insert-product.
    perform read-fields
    if valid-input = 0
        display "Campos invalidos."
        exit paragraph
    end-if
    move "insert into products (id,name,price,stock) values ($1,$2,$3,$4)" to sql-text
    perform run-sql
    if rc = 0 display "Produto incluido."
    else perform show-db-error end-if.
find-product.
    display "ID: " with no advancing
    accept db-id
    if function trim(db-id) is not numeric or
       function trim(db-id) = spaces
        display "ID invalido."
        exit paragraph
    end-if
    move "select id,name,price,stock from products where id=$1" to sql-text
    perform run-sql
    if rc not = 0 perform show-db-error exit paragraph end-if
    call static "db_next" using by reference db-id db-name
        db-price db-stock returning rc
    if rc = 0 perform display-product
    else display "Produto nao encontrado." end-if.
display-product.
    display "ID: " function trim(db-id)
        " | Nome: " function trim(db-name)
        " | Preco: " function trim(db-price)
        " | Estoque: " function trim(db-stock).
update-product.
    perform read-fields
    if valid-input = 0 display "Campos invalidos."
        exit paragraph end-if
    move "update products set name=$2,price=$3,stock=$4 where id=$1 returning id,name,price,stock" to sql-text
    perform run-sql
    if rc not = 0 perform show-db-error exit paragraph end-if
    call static "db_next" using by reference db-id db-name
        db-price db-stock returning rc
    if rc = 0 display "Produto alterado."
    else display "Produto nao encontrado." end-if.
delete-product.
    perform find-product
    if rc not = 0 exit paragraph end-if
    display "Confirmar exclusao (S/N)? " with no advancing
    accept answer
    if function upper-case(answer) not = "S"
        display "Exclusao cancelada."
        exit paragraph
    end-if
    move "delete from products where id=$1 returning id,name,price,stock" to sql-text
    perform run-sql
    if rc not = 0 perform show-db-error exit paragraph end-if
    call static "db_next" using by reference db-id db-name
        db-price db-stock returning rc
    if rc = 0 display "Produto excluido."
    else display "Produto nao encontrado." end-if.
import-products.
    move 0 to imported rejected
    open input source-file
    if source-status not = "00"
        display "Erro ao abrir arquivo sequencial: " source-status
        exit paragraph
    end-if
    move 0 to eof
    perform until eof = 1
        read source-file
        evaluate source-status
            when "00"
                move spaces to db-id db-name db-price db-stock
                unstring source-line delimited by "|"
                    into db-id db-name db-price db-stock
                end-unstring
                perform validate-fields
                if valid-input = 0
                    add 1 to rejected
                else
                    move "insert into products (id,name,price,stock) values ($1,$2,$3,$4) on conflict do nothing returning id,name,price,stock" to sql-text
                    perform run-sql
                    if rc = 0
                        call static "db_next" using by reference
                            db-id db-name db-price db-stock returning rc
                        if rc = 0 add 1 to imported
                        else add 1 to rejected end-if
                    else
                        add 1 to rejected
                        perform show-db-error
                    end-if
                end-if
            when "10" move 1 to eof
            when other
                display "Erro de leitura: " source-status
                move 1 to eof
        end-evaluate
    end-perform
    close source-file
    display "Importados: " imported " | Rejeitados: " rejected.
export-products.
    move "select id,name,price,stock from products order by id" to sql-text
    perform run-sql
    if rc not = 0 perform show-db-error exit paragraph end-if
    open output indexed-file
    if indexed-status not = "00"
        display "Erro ao criar arquivo indexado: " indexed-status
        exit paragraph
    end-if
    move 0 to exported
    perform until rc not = 0
        call static "db_next" using by reference db-id db-name
            db-price db-stock returning rc
        if rc = 0
            move function numval(db-id) to indexed-id
            move db-name to indexed-name
            move function numval(db-price) to indexed-price
            move function numval(db-stock) to indexed-stock
            write indexed-record
            if indexed-status = "00" add 1 to exported
            else display "Erro de escrita: " indexed-status end-if
        end-if
    end-perform
    close indexed-file
    display "Exportados: " exported.
list-indexed.
    open input indexed-file
    if indexed-status not = "00"
        display "Arquivo indexado indisponivel: " indexed-status
        exit paragraph
    end-if
    display "ID     | NOME                  | PRECO      | ESTOQUE"
    move 0 to indexed-id
    start indexed-file key greater than indexed-id
    if indexed-status = "23"
        display "Arquivo vazio."
    else
        perform until indexed-status not = "00"
            read indexed-file next record
            if indexed-status = "00"
                display indexed-id " | " indexed-name(1:21)
                    " | " indexed-price " | " indexed-stock
            end-if
        end-perform
    end-if
    close indexed-file.
