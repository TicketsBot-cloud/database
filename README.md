# database

Shared table definitions and queries for the Tickets services, plus the migrations that define the main database schema.

## Quick start

To change the schema, run these from this directory:

```sh
# 1. Create the next numbered migration in migrations/
go run github.com/pressly/goose/v3/cmd/goose@v3.26.0 -s -dir migrations create add_my_change sql

# 2. Edit the new file: Up DDL (idempotent where possible) and a Down

# 3. Apply it to your own dev database
DATABASE_URI=postgres://user:password@localhost:5432/tickets go run ./cmd/migrate
```

The migrate output logs the schema version before and after, so you can confirm your migration was applied. Never edit a migration that has shipped. Fix it with a new one instead. The sections below cover the details.

## Migrations

The `migrations` directory is the only source of truth for the schema of the main database. Services do not create or alter tables when they start, so a schema change only reaches a database when its migration is applied. The cache database is not covered by these migrations.

Migrations are plain SQL files run by [goose](https://github.com/pressly/goose). They are embedded into the `database.Migrations` filesystem and applied by the `cmd/migrate` binary. Applied versions are recorded in the `goose_db_version` table.

### Making a schema change

1. Create the next sequentially numbered migration from inside this directory:

   ```sh
   go run github.com/pressly/goose/v3/cmd/goose@v3.26.0 -s -dir migrations create add_something sql
   ```

2. Write the change under `-- +goose Up`, and a real `-- +goose Down` wherever reversing it is safe.
3. Apply it to a local database and check the result before opening a pull request.

Rules for writing migrations:

* Never edit a migration that has been applied anywhere. Fix a mistake with a new migration.
* Prefer idempotent DDL (`CREATE TABLE IF NOT EXISTS`, `ADD COLUMN IF NOT EXISTS`, `CREATE INDEX IF NOT EXISTS`) so a partially applied migration can be run again.
* Wrap `DO` blocks, functions and anything else containing semicolons in `-- +goose StatementBegin` and `-- +goose StatementEnd`.
* Put each `CREATE INDEX CONCURRENTLY` in its own migration with `-- +goose NO TRANSACTION` at the top, as a single statement. Never put it in a `StatementBegin`/`StatementEnd` block with other statements, because a multi statement block runs as one implicit transaction. Precede it with `DROP INDEX CONCURRENTLY IF EXISTS` for the same index name: a failed concurrent build leaves an INVALID index behind, and `CREATE INDEX CONCURRENTLY IF NOT EXISTS` would then silently skip it.
* `ALTER TYPE ... ADD VALUE` works inside a transaction on Postgres 12 and later. It only needs `-- +goose NO TRANSACTION` when the same migration also uses the new value.

### Applying migrations

The binary reads the connection string from `DATABASE_URI`. Run it from source:

```sh
DATABASE_URI=postgres://user:password@host:5432/tickets go run ./cmd/migrate
```

Or build it first:

```sh
go build -o migrate ./cmd/migrate
DATABASE_URI=postgres://user:password@host:5432/tickets ./migrate
```

Or use the container image:

```sh
docker build -t tickets-migrate .
docker run --rm --env-file migrate.env tickets-migrate
```

Here `migrate.env` holds a single `DATABASE_URI=...` line. Alternatively, export `DATABASE_URI` in your shell and pass it through with `docker run --rm -e DATABASE_URI tickets-migrate`. Avoid `-e DATABASE_URI=postgres://user:password@...`, as the inline form leaks the password into shell history and `docker inspect`.

Every connection is opened with a `lock_timeout`, which defaults to `3s` and can be changed with `MIGRATE_LOCK_TIMEOUT` (a positive whole number with an optional `ms`, `s` or `min` unit, for example `500ms` or `10s`; zero is rejected because it would disable the timeout). Statements such as `ALTER TABLE ... ADD COLUMN IF NOT EXISTS` take an exclusive lock even when they change nothing, and while one waits for that lock every later query on the table queues behind it. The bot's listeners give up after about 7 seconds and Discord expects an initial interaction response within 3 seconds, so the migration gives up first. A lock timeout does no harm: run it again at a quieter time.

A second run with nothing pending logs that no migrations were applied and exits successfully.

The binary holds a Postgres advisory lock while it runs, so concurrent runs wait for each other instead of racing (a waiting run gives up with an error after five minutes). Connect directly to Postgres, not through PgBouncer: transaction pooling breaks the advisory lock and rejects the `lock_timeout` startup parameter.

To check which version a database is on:

```sql
SELECT max(version_id) FROM goose_db_version WHERE is_applied;
```

### The baseline

Version 1 (`00001_baseline.sql`) reproduces the schema previously defined by the per-table `Schema()` methods in this package. Every statement in it is idempotent, so applying it to a database that already matches those definitions changes nothing and only records version 1. A database that fell behind them (a column, index or table that was never applied by hand) gets the missing pieces added. On an empty database it builds the full schema.

The baseline runs outside a transaction, one table at a time. If it fails partway through (for example on a lock timeout), version 1 is not recorded, and running the migration again is safe.

The baseline cannot be rolled back. Its Down step raises an error rather than dropping every table.

### Before the first production run

No service ever ran the old `CreateTables`, so production may have drifted from the baseline, and the first run will then change it. It may change `embeds.title`, `embeds.author_name` and `embed_fields.name` to `varchar(256)` (narrowing a wider type rewrites the table and fails on longer values), drop the defaults on `panel_support_hours_settings.out_of_hours_colour` and `gallery_listings.colour`, replace the `kb_articles` trigger function, create unique indexes (which fail if duplicate rows exist), build missing indexes without `CONCURRENTLY` (blocking writes to large tables such as `tickets` and `audit_logs` for the whole build) and create materialised views.

Before running it against production:

1. Restore a schema only dump of production into a scratch database on the same Postgres major version, run migrate against it, and diff the schema before and after.
2. For every difference, check the data on production first: maximum lengths, duplicate counts and table sizes.
3. Build any missing index on a large table by hand with `CREATE INDEX CONCURRENTLY`, using the exact name the baseline uses, and confirm it is valid (`pg_index.indisvalid`) so the baseline skips it.
4. Run migrate as the role that owns the existing tables.
5. Use a direct connection, not PgBouncer.
