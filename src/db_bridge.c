#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <windows.h>
typedef struct pg_conn PGconn;
typedef struct pg_result PGresult;
static PGconn *(*PQconnectdb)(const char *);
static int (*PQstatus)(const PGconn *);
static char *(*PQerrorMessage)(const PGconn *);
static void (*PQfinish)(PGconn *);
static PGresult *(*PQexecParams)(PGconn *, const char *, int, const void *,
                                const char *const *, const int *, const int *, int);
static int (*PQresultStatus)(const PGresult *);
static char *(*PQresultErrorMessage)(const PGresult *);
static int (*PQntuples)(const PGresult *);
static char *(*PQgetvalue)(const PGresult *, int, int);
static void (*PQclear)(PGresult *);
#define CONNECTION_OK 0
#define PGRES_COMMAND_OK 1
#define PGRES_TUPLES_OK 2

static PGconn *conn;
static PGresult *result;
static int row;
static char error_text[256];

static void copy_trim(char *out, size_t cap, const char *in, size_t len) {
    while (len && in[len - 1] == ' ') len--;
    if (len >= cap) len = cap - 1;
    memcpy(out, in, len);
    out[len] = 0;
}

static void pad(char *out, size_t len, const char *value) {
    size_t n = strlen(value);
    if (n > len) n = len;
    memset(out, ' ', len);
    memcpy(out, value, n);
}

int db_connect(void) {
    HMODULE library = LoadLibraryA("libpq.dll");
    if (!library) {
        snprintf(error_text, sizeof error_text, "libpq.dll nao encontrada no PATH");
        return 1;
    }
#define LOAD(name) name = (void *)GetProcAddress(library, #name); if (!name) return 1
    LOAD(PQconnectdb); LOAD(PQstatus); LOAD(PQerrorMessage);
    LOAD(PQfinish); LOAD(PQexecParams); LOAD(PQresultStatus);
    LOAD(PQresultErrorMessage); LOAD(PQntuples); LOAD(PQgetvalue); LOAD(PQclear);
#undef LOAD
    const char *settings = getenv("PG_CONNINFO");
    if (!settings || !*settings) {
        snprintf(error_text, sizeof error_text, "Defina PG_CONNINFO para conectar ao PostgreSQL");
        return 1;
    }
    conn = PQconnectdb(settings);
    if (PQstatus(conn) != CONNECTION_OK) {
        snprintf(error_text, sizeof error_text, "%s", PQerrorMessage(conn));
        return 1;
    }
    return 0;
}

int db_run(const char *sql_in, const char *id_in, const char *name_in,
           const char *price_in, const char *stock_in) {
    char sql[513], id[13], name[61], price[13], stock[9];
    const char *params[4];
    int count = 0;
    copy_trim(sql, sizeof sql, sql_in, 512);
    copy_trim(id, sizeof id, id_in, 12);
    copy_trim(name, sizeof name, name_in, 60);
    copy_trim(price, sizeof price, price_in, 12);
    copy_trim(stock, sizeof stock, stock_in, 8);
    params[0] = id; params[1] = name; params[2] = price; params[3] = stock;
    if (result) { PQclear(result); result = NULL; }
    for (const char *p = sql; *p; p++) if (*p == '$' && p[1] >= '1' && p[1] <= '4' && p[1] - '0' > count) count = p[1] - '0';
    result = PQexecParams(conn, sql, count, NULL, params, NULL, NULL, 0);
    if (!result || (PQresultStatus(result) != PGRES_COMMAND_OK && PQresultStatus(result) != PGRES_TUPLES_OK)) {
        snprintf(error_text, sizeof error_text, "%s", result ? PQresultErrorMessage(result) : PQerrorMessage(conn));
        return 1;
    }
    row = 0;
    return 0;
}

int db_next(char *id, char *name, char *price, char *stock) {
    if (!result || row >= PQntuples(result)) return 1;
    pad(id, 12, PQgetvalue(result, row, 0));
    pad(name, 60, PQgetvalue(result, row, 1));
    pad(price, 12, PQgetvalue(result, row, 2));
    pad(stock, 8, PQgetvalue(result, row, 3));
    row++;
    return 0;
}

void db_error(char *out) { pad(out, 256, error_text); }
void db_close(void) {
    if (result) PQclear(result);
    if (conn) PQfinish(conn);
    result = NULL; conn = NULL;
}
