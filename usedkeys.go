package database

import (
	"context"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v4"
	"github.com/jackc/pgx/v4/pgxpool"
)

type UsedKeys struct {
	*pgxpool.Pool
}

func newUsedKeys(db *pgxpool.Pool) *UsedKeys {
	return &UsedKeys{
		db,
	}
}

func (k *UsedKeys) Set(ctx context.Context, tx pgx.Tx, key uuid.UUID, guildId, userId uint64) (err error) {
	_, err = tx.Exec(ctx, `INSERT INTO used_keys("key", "guild_id", "activated_by") VALUES($1, $2, $3) ON CONFLICT("key") DO NOTHING;`, key, guildId, userId)
	return
}
