package database

import "embed"

// Migrations holds the goose migrations for the main database, applied by
// cmd/migrate. The migration runner lives in its own binary so that goose stays
// out of the import graph of every service that uses this package.
//
//go:embed migrations/*.sql
var Migrations embed.FS
