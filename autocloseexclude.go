package database

import (
	"context"
	"github.com/jackc/pgx/v4/pgxpool"
)

type AutoCloseExclude struct {
	*pgxpool.Pool
}

func newAutoCloseExclude(db *pgxpool.Pool) *AutoCloseExclude {
	return &AutoCloseExclude{
		db,
	}
}

func (a *AutoCloseExclude) IsExcluded(ctx context.Context, guildId uint64, ticketId int) (excluded bool, e error) {
	query := `
SELECT COUNT(*)
FROM auto_close_exclude
WHERE "guild_id" = $1 AND "ticket_id" = $2
;
`

	var count int
	if err := a.QueryRow(ctx, query, guildId, ticketId).Scan(&count); err != nil {
		e = err
	}

	excluded = count > 0

	return
}

func (a *AutoCloseExclude) Exclude(ctx context.Context, guildId uint64, ticketId int) (err error) {
	query := `
INSERT INTO auto_close_exclude("guild_id", "ticket_id")
VALUES ($1, $2)
ON CONFLICT("guild_id", "ticket_id") DO NOTHING
;
`

	_, err = a.Exec(ctx, query, guildId, ticketId)
	return
}

func (a *AutoCloseExclude) ExcludeAll(ctx context.Context, guildId uint64) (err error) {
	query := `
INSERT INTO auto_close_exclude("guild_id", "ticket_id")
	SELECT "guild_id", "id"
	FROM tickets
	WHERE "guild_id" = $1 AND "open" = 't'
ON CONFLICT("guild_id", "ticket_id") DO NOTHING
;
`

	_, err = a.Exec(ctx, query, guildId)
	return
}
