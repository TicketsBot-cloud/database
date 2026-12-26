package database

import (
	"time"

	"github.com/jackc/pgtype"
)

func toInterval(duration time.Duration) (interval pgtype.Interval, err error) {
	err = interval.Set(duration)
	return
}

func ptr[T any](v T) *T {
	return &v
}
