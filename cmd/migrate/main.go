// Command migrate applies the embedded goose migrations to the main database.
package main

import (
	"context"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"os/signal"
	"regexp"
	"syscall"
	"time"

	"github.com/TicketsBot-cloud/database"
	"github.com/jackc/pgx/v4"
	"github.com/jackc/pgx/v4/stdlib"
	"github.com/pressly/goose/v3"
	"github.com/pressly/goose/v3/lock"
	"go.uber.org/zap"
)

// An ALTER TABLE waiting for ACCESS EXCLUSIVE queues every later query on that
// table behind it. The bot's listeners time out after about 7s and Discord's
// initial interaction response deadline is 3s, so the wait must stay short.
const defaultLockTimeout = "3s"

// Rejects 0, which would disable the timeout, and negative values.
var lockTimeoutPattern = regexp.MustCompile(`^[1-9][0-9]*(ms|s|min)?$`)

func main() {
	logger, err := zap.NewProduction()
	if err != nil {
		fmt.Fprintf(os.Stderr, "failed to create logger: %v\n", err)
		os.Exit(1)
	}

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	err = run(ctx, logger)
	stop()

	if err != nil {
		logger.Error("Migration failed", zap.Error(err))
		_ = logger.Sync()
		os.Exit(1)
	}

	_ = logger.Sync()
}

func run(ctx context.Context, logger *zap.Logger) error {
	uri := os.Getenv("DATABASE_URI")
	if uri == "" {
		return errors.New("DATABASE_URI is not set")
	}

	cfg, err := pgx.ParseConfig(uri)
	if err != nil {
		// The parse error can echo the connection string, password included.
		return errors.New("DATABASE_URI is not a valid connection string")
	}

	lockTimeout := os.Getenv("MIGRATE_LOCK_TIMEOUT")
	if lockTimeout == "" {
		lockTimeout = defaultLockTimeout
	}
	if !lockTimeoutPattern.MatchString(lockTimeout) {
		return fmt.Errorf("MIGRATE_LOCK_TIMEOUT %q is invalid: use a positive whole number with an optional ms, s or min unit, for example 3s", lockTimeout)
	}

	// ALTER TABLE ... ADD COLUMN IF NOT EXISTS takes an ACCESS EXCLUSIVE lock even
	// when the column already exists, so against a live database a migration must
	// fail fast rather than queue behind a long query and block the bot behind it.
	// A startup parameter applies to every pooled connection, which a SET inside a
	// NO TRANSACTION migration would not.
	cfg.RuntimeParams["lock_timeout"] = lockTimeout

	db := stdlib.OpenDB(*cfg)
	defer func() { _ = db.Close() }()

	pingCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	if err := db.PingContext(pingCtx); err != nil {
		return fmt.Errorf("failed to connect to database: %w", err)
	}

	fsys, err := fs.Sub(database.Migrations, "migrations")
	if err != nil {
		return fmt.Errorf("failed to open embedded migrations: %w", err)
	}

	// The session lock is a Postgres advisory lock held for the whole run, so two
	// concurrent runs (a deploy job and a manual run, say) wait for each other
	// rather than race. Advisory locks belong to a server session, so this needs a
	// direct connection, not PgBouncer in transaction mode.
	locker, err := lock.NewPostgresSessionLocker()
	if err != nil {
		return fmt.Errorf("failed to create session locker: %w", err)
	}

	provider, err := goose.NewProvider(goose.DialectPostgres, db, fsys, goose.WithSessionLocker(locker))
	if err != nil {
		return fmt.Errorf("failed to create migration provider: %w", err)
	}

	before, err := provider.GetDBVersion(ctx)
	if err != nil {
		return fmt.Errorf("failed to read current schema version: %w", err)
	}
	logger.Info("Current schema version", zap.Int64("version", before), zap.String("lock_timeout", lockTimeout))

	results, err := provider.Up(ctx)
	if err != nil {
		var partial *goose.PartialError
		if errors.As(err, &partial) {
			logResults(logger, partial.Applied)
		}
		return fmt.Errorf("failed to apply migrations: %w", err)
	}

	if len(results) == 0 {
		logger.Info("Schema already up to date, no migrations applied", zap.Int64("version", before))
		return nil
	}
	logResults(logger, results)

	after, err := provider.GetDBVersion(ctx)
	if err != nil {
		return fmt.Errorf("failed to read schema version after migrating: %w", err)
	}
	logger.Info("Migrations applied", zap.Int64("from_version", before), zap.Int64("to_version", after), zap.Int("count", len(results)))

	return nil
}

func logResults(logger *zap.Logger, results []*goose.MigrationResult) {
	for _, result := range results {
		logger.Info("Applied migration",
			zap.Int64("version", result.Source.Version),
			zap.String("source", result.Source.Path),
			zap.Duration("duration", result.Duration),
		)
	}
}
