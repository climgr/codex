---
name: Database conventions
description: Schema management, parameterized queries, connection pooling, SQLite vs PostgreSQL selection, transaction patterns, and data safety rules
type: user
---

## Database Selection

| Scenario | Database | Rationale |
|----------|----------|-----------|
| Single-node server | **SQLite** — `{db_dir}/server.db` | Zero-config, embedded, no separate process |
| API or HYBRID, single instance | SQLite or one remote database: libSQL/Turso, PostgreSQL, MySQL/MariaDB, or MSSQL | One application instance connects to one database server; this is not app-node clustering |
| SERVER with DB clustering | One configured primary plus optional remote members from the supported drivers | Database failover is independent from application Cluster Mode |
| Cluster / multi-node without DB clustering | **PostgreSQL** | Shared state across nodes requires a remote DB |
| Application template | SQLite — `{data_dir}/db/` | No database server; directory `0700`, files `0600` |
| CLI tool (local state) | SQLite | Same zero-config advantage |
| Library / package | None (caller provides) | Libraries must not own a database |

SQLite is the default. Document the selected database and topology in `{project_dir}/IDEA.md`. API and HYBRID projects may use exactly one local SQLite or remote database; they remain single-instance applications. SERVER projects may configure optional `db.cluster` database failover independently of app-node count. SQLite may be a local mirror but never a cluster member; libSQL may receive copies but is never promoted. The primary is the only writer. Failover selects a healthy, synchronized member with the highest applied sequence, ties resolved by configured order. Asynchronous replication may lose writes since the last copy. Keep driver/member keys and topology details in the applicable template spec.

---

## Schema Management — Follow the Owning Template

Follow the language and project-type template. Go/Rust/Blood templates use `CREATE TABLE IF NOT EXISTS` and idempotent `ALTER TABLE` statements on startup: create missing tables (referenced tables first), add allowed columns, then create missing indexes, with no schema-migration table, schema version tracking or migration files. Keep the application's `spec_version` record for reset and migration-step detection. Android `APPLICATION` templates use numbered Room `Migration(N, N+1)` schema steps only for additive changes; these are not data migrations. Breaking changes move the `SPEC.md`-gated reset cutoff. Other projects follow their owning template.

```go
// EnsureSchema runs on startup — safe to run multiple times
func EnsureSchema(db *sql.DB) error {
    for _, stmt := range createStatements {
        if _, err := db.Exec(stmt); err != nil {
            return fmt.Errorf("create table: %w", err)
        }
    }
    for _, stmt := range schemaUpdates {
        if err := db.Exec(stmt); err != nil {
            if !isAlreadyExistsError(err) {
                return fmt.Errorf("schema update: %w", err)
            }
        }
    }
    return nil
}
```

### Schema update rules

| Rule | Detail |
|------|--------|
| **Always idempotent** | Every statement is safe to run multiple times |
| **Never destructive** | Never `DROP COLUMN`, `DROP TABLE`, or `DELETE` in schema updates |
| **Add only** | Add columns, add tables, add indexes |
| **Defaults required** | New columns must have `DEFAULT` or be `NULL`-able |
| **No renames** | Applies to a project's own columns: add new column, migrate data in application code, leave old column — never drop it. Exception: a column the template renames to its canonical name (scheduler `task_id`→`id`, `task_name`→`name`, `ran_at`→`started_at`) is upgraded in place by a guarded, idempotent `ALTER TABLE ... RENAME COLUMN old TO new`, run only when the column list shows the old name and not the new one (`PRAGMA table_info` on SQLite/libSQL, `information_schema.columns` elsewhere; SQL Server uses `sp_rename`); data is kept, nothing is dropped, and a column missing afterward is added with plain `ADD COLUMN` |
| **Comment the version** | Each schema update entry notes the version that introduced it |

For projects whose template defines `app_reset`, it runs only when `SPEC.md` explicitly enables it. Startup reset may delete data only inside application-owned directories; leave and warn about any configured external data path, and retain database connection settings. Verifying and rehashing a stored legacy password at sign-in, or switching to a database backend with the current schema, is not a schema migration.

Until the user declares that migrations start at a named specification version, Go/Rust/Blood `SERVER`, `API`, `HYBRID` and `APPLICATION`, and Android `APPLICATION`, carry no data migrations: no legacy key, column, table or renamed-file upgrade. They still keep an ordered, empty step list, a runner for steps newer than the install's `spec_version`, and a fixture-step test. Delete existing data-migration steps, tools, backfills and their tests while retaining the list, runner and runner test; keep a guarded `ADD COLUMN` only for a column added after the reset cutoff. The `spec_version` record remains and is not removed as migration cleanup. A rename, type or constraint change, or data move advances the reset cutoff instead of adding conversion code. The reset runs only when `SPEC.md` enables `app_reset`, at startup step 0, and deletes data only in application-owned directories; leave and warn about configured external paths, and keep database connection settings. Add the `app_reset` override to `SPEC.md` with `set_by: specification` while migrations are off, except in a new project with no application code; never change the user's decided line. When reset is turned off to start migrations, set `app_reset: false` and `reset_floor` to the cutoff in force in the same commit. An install older than the floor resets in every later build; never lower or remove the floor. When reset is already on, a breaking settings/schema change advances `reset_cutoff` using `date -u +%Y%m%d%H%M` in the same commit; an addition with a default is not breaking. Password hash rehashing at sign-in and switching database type between current schemas are not migrations. Android Room `Migration(N, N+1)` changes that only add are schema steps, not data migrations; remove them once the cutoff moves past them. Other changes move the cutoff, and reset wipes app-owned data only. Other projects follow the owning template.

A cutoff is a 12-digit UTC timestamp (`YYYYMMDDHHMM`). Convert a user-provided date/time from their local timezone to UTC; date-only means 00:00 and a date without a year means the current year. State both values; ask only when ambiguous. Future cutoffs count neither for comparison nor first-run recording until reached.

First run means no version record and no stored application data (for example, a database or file); a missing config file alone is not first run. Record the latest of the template title timestamp, a reached `reset_cutoff` when reset is enabled, and `reset_floor` whenever present. Existing installs with reset off update the record only when reset or the migration runner runs; otherwise a missing or old record stays unchanged. After reset, write the same effective value as first run after wiping, so an interrupted reset repeats. Use the owning template's record (`server.spec_version` or `app.spec_version`). Android reset removes app-owned databases and files but keeps `ssl/`, `tor/`, `i2p/` and a file-based audit log; a database-backed audit log is removed with the database.

### Cross-database "column already exists" handling

```go
func isAlreadyExistsError(err error) bool {
    msg := strings.ToLower(err.Error())
    // SQLite
    return strings.Contains(msg, "duplicate column") ||
           // PostgreSQL
           strings.Contains(msg, "already exists") ||
           // MySQL
           strings.Contains(msg, "duplicate column name")
}
```

PostgreSQL v9.6+: prefer `ADD COLUMN IF NOT EXISTS` to avoid the error entirely.

---

## Parameterized Queries — Mandatory

**Never build SQL by string concatenation.** Always use parameterized queries.

```go
// WRONG — SQL injection risk
query := "SELECT * FROM users WHERE email = '" + email + "'"

// CORRECT
row := db.QueryRow("SELECT id, name FROM users WHERE email = ?", email)
```

```rust
// CORRECT (sqlx)
let user = sqlx::query_as!(User, "SELECT * FROM users WHERE email = ?", email)
    .fetch_one(&pool)
    .await?;
```

This applies everywhere: `WHERE`, `INSERT`, `UPDATE`, `DELETE`, `LIKE`, `IN` lists. No exceptions.

**`IN` lists**: build a parameterized placeholder list, never concatenate values:
```go
placeholders := strings.Repeat("?,", len(ids))
placeholders = strings.TrimRight(placeholders, ",")
query := fmt.Sprintf("SELECT * FROM users WHERE id IN (%s)", placeholders)
// Pass ids... as args
```

---

## Connection Pooling

Set explicit pool limits. Never use the driver's unlimited defaults in production code.

```go
db, err := sql.Open("sqlite3", dsn)
// or sql.Open("postgres", dsn)
// max simultaneous connections
db.SetMaxOpenConns(25)
// idle connections kept alive
db.SetMaxIdleConns(5)
// max connection age
db.SetConnMaxLifetime(5 * time.Minute)
// max idle time before close
db.SetConnMaxIdleTime(1 * time.Minute)
```

| Setting | SQLite | PostgreSQL |
|---------|--------|-----------|
| `MaxOpenConns` | writeDB 1, readDB pooled (see contract) | 25 (tune per server) |
| `MaxIdleConns` | 1 | 5 |
| `ConnMaxLifetime` | 30 min | 5 min |

SQLite pooling is governed by the SQLite Concurrency Contract below (two handles per file), not by this table.

---

## Transactions

- Wrap multi-step writes in a transaction — never leave the database in a partial-write state
- Always call `tx.Rollback()` in a `defer`; it is a no-op after `tx.Commit()`
- Never hold a transaction open across an HTTP request boundary — finish within the handler

```go
tx, err := db.BeginTx(ctx, nil)
if err != nil {
    return err
}
// no-op after Commit
defer tx.Rollback()

// ... multiple operations ...

return tx.Commit()
```

- Use `context.Context` for deadlines on every query — `db.QueryContext(ctx, ...)`, `db.ExecContext(ctx, ...)`. An undeadlined query is an eventual hang.

---

## Data Safety Rules

- `DELETE FROM` without a `WHERE` is forbidden — always filter by at least one column
- `DROP TABLE` / `DROP COLUMN` in application code is forbidden — schema changes are additive only (the template reset at startup step 0 when `SPEC.md` turns it on, and, outside templates, Android/Room, where a numbered migration that removes a column rebuilds the table in one transaction while copying every retained column; never use a destructive fallback).
- Never `SELECT *` in application code — list columns explicitly; `*` breaks when schema evolves
- Index every foreign key column and every column used in a `WHERE` clause in hot queries
- Never store raw passwords — Argon2id only (see `sensitive_data.md`)
- Never store raw tokens — hash with SHA-256 before persisting; store the hash
- Encrypt at-rest when the database contains PII — document the encryption method in `IDEA.md`

---

## SQLite-Specific

- Default database path: `{db_dir}/server.db` and `{db_dir}/users.db` (see `{project_dir}/IDEA.md` for platform-specific `{db_dir}`)
- Concurrency, WAL, busy timeout, handles: see "SQLite Concurrency Contract" below
- Always open with `?_foreign_keys=on` to enforce FK constraints
- Use `VACUUM` sparingly — only on user request or scheduled maintenance, never inline
- Backups: `sqlite3 src.db ".backup dst.db"` or the `VACUUM INTO` statement — never `cp` an open database file

---

## Query Patterns

Prefer small, focused queries over large JOINs when the join fan-out is unbounded. Fetch related rows in a second query and join in application code when the result set could be large.

Row-not-found is not an error in most cases — check `sql.ErrNoRows` explicitly and return a domain-level not-found value, not a 500.

```go
var user User
err := db.QueryRowContext(ctx, "SELECT id, name FROM users WHERE id = ?", id).Scan(&user.ID, &user.Name)
if errors.Is(err, sql.ErrNoRows) {
    return nil, ErrNotFound
}
if err != nil {
    return nil, fmt.Errorf("get user: %w", err)
}
return &user, nil
```

---

## SQLite Concurrency Contract

Fixes `database is locked` (`SQLITE_BUSY`). Applies to every SQLite file the application opens; libsql/Turso is remote and not covered.

- `journal_mode=WAL` and `synchronous=NORMAL` set on open; check the `journal_mode` pragma result — anything other than `wal` logs an ERROR and refuses to start
- `busy_timeout=10000` on EVERY connection (set through the DSN so each pooled connection gets it)
- Two handles per SQLite file: `writeDB` (1 open conn, `_txlock=immediate`) and `readDB` (`query_only(1)`, pooled). Only the store layer sees them, through `Write(ctx, fn)` and `Read(ctx)`
- All writes (and any read-then-write flow) run inside ONE `Write` transaction
- `Write` retries `SQLITE_BUSY`/`SQLITE_LOCKED` up to 5 times with exponential backoff and jitter
- Cleanup, retention and import work in batches of at most 500 rows per transaction
- Hot counters (rate limits, metrics, `last_used`) live in memory and are flushed periodically and on shutdown — never written per request
- On shutdown: `PRAGMA wal_checkpoint(TRUNCATE)`, then close `readDB`, then `writeDB`
- Local disk only — never NFS, SMB or FUSE
- A concurrency test runs 20 writer + 20 reader goroutines against a temporary database and asserts zero `database is locked` errors

---

## Connection Strings

The database and cache each accept ONE full URL: `db.url` and `db.cache.url`.

- Remote drivers map `INTEGER` to `BIGINT`, never `INT`, to avoid the year-2038 limit. `TIMESTAMP` must not map to a MySQL or MariaDB `TIMESTAMP` column; use `DATETIME`. Unit tests round-trip the 64-bit epoch values `2147483647`, `2147483648`, `2208988800`, and `253402207200` (`9999-12-30T22:00:00Z`, the largest instant every supported timestamp type holds). `tests/database_compatibility.sh` checks each SQL driver quarterly and on a driver or schema change, using disposable local databases without credentials, never from `run_tests.sh`.
- `DATABASE_URL`, `CACHE_URL`, the separate `DB_*` / `CACHE_*` variables (`DB_TYPE` replaces the deprecated `DATABASE_DRIVER`; `DB_TOKEN` is the libSQL auth token, saved to `secrets.yml`, used only by `libsql`) are first-run (init-only) seeds and are ignored afterwards; the URL wins over the separate variables
- The URL scheme picks the driver: API and HYBRID projects can use `sqlite` (file path) or one remote `libsql`/`turso`, `postgres`, `mysql`/`mariadb`, or `mssql` database; they remain single-instance. SERVER projects use the SQL drivers listed by their template and may configure `db.cluster` as specified above. Cache: `valkey`/`redis`.
- TLS is on only when the URL asks for it, then enabled automatically; the certificate is NOT verified by default (verification is opt-in)
- Passwords are accepted as typed — the user does not encode them
- A URL that carries a credential (userinfo, or a `password`, `pwd`, `token` or `authToken` query value) is saved to `secrets.yml`; a URL without one stays in `server.yml`
- Logs and output show only the redacted form (`scheme://user:********@host:port/name`)
- A rejected URL never falls back to another database
- The libSQL driver is `github.com/tursodatabase/libsql-client-go` (remote, pure Go, `CGO_ENABLED=0`) in Go projects; it is deprecated upstream but stays required, and `go-libsql` (CGO, four platforms only) is forbidden

---

## Config Files

`secrets.yml` (mode `0600`) holds credentials; `server.yml` and `server.d/` are config. Merge order: defaults, `server.yml`, `server.d/` drop-ins in byte-wise filename order, `secrets.yml`, every-start environment variables, CLI flags.

---

## Credentials Storage

API credentials live in a single `tokens` table, stored hashed (SHA-256); there is no separate `api_keys` table.
