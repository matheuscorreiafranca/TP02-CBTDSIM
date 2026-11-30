       >>SOURCE FORMAT FREE
identification division.
program-id. check-key.
environment division.
input-output section.
file-control.
 select idx assign to "products.idx"
 organization indexed access dynamic
 record key product-id
 alternate record key product-name
 file status status-code.
data division.
file section.
fd idx.
01 product.
 05 product-id pic 9(6).
 05 product-name pic x(60).
 05 product-price pic 9(8)v99.
 05 product-stock pic 9(8).
working-storage section.
01 status-code pic xx.
procedure division.
 open input idx
 if status-code not = "00" move 1 to return-code goback end-if
 move "Caneta" to product-name
 read idx key product-name
 if status-code not = "00" or product-id not = 2
     move 2 to return-code
 else
     display "Chave alternativa: Caneta -> 000002"
 end-if
 close idx
 goback.
