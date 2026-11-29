package database

import (
	"context"
	stdjson "encoding/json"
	"time"

	"github.com/jackc/pgx/v4"
	"github.com/jackc/pgx/v4/pgxpool"
)

type AdminAnalyticsTable struct {
	*pgxpool.Pool
}

func newAdminAnalyticsTable(db *pgxpool.Pool) *AdminAnalyticsTable {
	return &AdminAnalyticsTable{db}
}

func (a *AdminAnalyticsTable) RefreshViews(ctx context.Context) error {
	views := []string{
		"REFRESH MATERIALIZED VIEW CONCURRENTLY mv_admin_tickets_per_day",
		"REFRESH MATERIALIZED VIEW CONCURRENTLY mv_admin_feature_adoption",
		"REFRESH MATERIALIZED VIEW CONCURRENTLY mv_admin_config_patterns",
		"REFRESH MATERIALIZED VIEW mv_admin_usage",
		"REFRESH MATERIALIZED VIEW mv_admin_retention",
	}

	for _, q := range views {
		if _, err := a.Exec(ctx, q); err != nil {
			return err
		}
	}

	return nil
}

type GlobalUsageMetrics struct {
	TicketsCreatedToday int `json:"tickets_created_today"`
	ActiveGuildsDaily   int `json:"active_guilds_daily"`
	ActiveGuildsWeekly  int `json:"active_guilds_weekly"`
	ActiveGuildsMonthly int `json:"active_guilds_monthly"`
	TotalGuilds         int `json:"total_guilds"`
}

func (a *AdminAnalyticsTable) GetGlobalUsageMetrics(ctx context.Context) (metrics GlobalUsageMetrics, e error) {
	query := `SELECT tickets_created_today, active_guilds_daily, active_guilds_weekly, active_guilds_monthly, total_guilds FROM mv_admin_usage;`
	err := a.QueryRow(ctx, query).Scan(
		&metrics.TicketsCreatedToday,
		&metrics.ActiveGuildsDaily,
		&metrics.ActiveGuildsWeekly,
		&metrics.ActiveGuildsMonthly,
		&metrics.TotalGuilds,
	)
	if err != nil && err != pgx.ErrNoRows {
		e = err
	}
	return
}

type GlobalTicketsPerDay struct {
	Date  time.Time `json:"date"`
	Count int       `json:"count"`
}

func (a *AdminAnalyticsTable) GetGlobalTicketsPerDay(ctx context.Context) ([]GlobalTicketsPerDay, error) {
	query := `SELECT date, count FROM mv_admin_tickets_per_day ORDER BY date;`
	rows, err := a.Query(ctx, query)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var results []GlobalTicketsPerDay
	for rows.Next() {
		var r GlobalTicketsPerDay
		if err := rows.Scan(&r.Date, &r.Count); err != nil {
			return nil, err
		}
		results = append(results, r)
	}
	return results, nil
}

type FeatureAdoption struct {
	Feature    string `json:"feature"`
	GuildCount int    `json:"guild_count"`
}

func (a *AdminAnalyticsTable) GetFeatureAdoption(ctx context.Context) ([]FeatureAdoption, error) {
	query := `SELECT feature, guild_count FROM mv_admin_feature_adoption ORDER BY guild_count DESC;`
	rows, err := a.Query(ctx, query)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var results []FeatureAdoption
	for rows.Next() {
		var r FeatureAdoption
		if err := rows.Scan(&r.Feature, &r.GuildCount); err != nil {
			return nil, err
		}
		results = append(results, r)
	}
	return results, nil
}

type ChurnedGuild struct {
	GuildId        uint64    `json:"guild_id"`
	LastTicketTime time.Time `json:"last_ticket_time"`
}

type RetentionMetrics struct {
	ActiveGuilds30d  int            `json:"active_guilds_30d"`
	ChurnedGuilds30d int            `json:"churned_guilds_30d"`
	RecentlyChurned  []ChurnedGuild `json:"recently_churned"`
}

func (a *AdminAnalyticsTable) GetRetentionMetrics(ctx context.Context) (metrics RetentionMetrics, e error) {
	var churnedJson []byte
	query := `SELECT active_guilds_30d, churned_guilds_30d, recently_churned::text FROM mv_admin_retention;`
	err := a.QueryRow(ctx, query).Scan(&metrics.ActiveGuilds30d, &metrics.ChurnedGuilds30d, &churnedJson)
	if err != nil {
		if err == pgx.ErrNoRows {
			metrics.RecentlyChurned = make([]ChurnedGuild, 0)
			return metrics, nil
		}
		return metrics, err
	}

	if len(churnedJson) > 0 {
		if err := stdjson.Unmarshal(churnedJson, &metrics.RecentlyChurned); err != nil {
			return metrics, err
		}
	}

	if metrics.RecentlyChurned == nil {
		metrics.RecentlyChurned = make([]ChurnedGuild, 0)
	}
	return
}

type ConfigPatternEntry struct {
	Setting string `json:"setting"`
	Value   string `json:"value"`
	Count   int    `json:"count"`
}

func (a *AdminAnalyticsTable) GetConfigPatterns(ctx context.Context) ([]ConfigPatternEntry, error) {
	query := `SELECT setting, value, count FROM mv_admin_config_patterns ORDER BY setting, count DESC;`
	rows, err := a.Query(ctx, query)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var results []ConfigPatternEntry
	for rows.Next() {
		var r ConfigPatternEntry
		if err := rows.Scan(&r.Setting, &r.Value, &r.Count); err != nil {
			return nil, err
		}
		results = append(results, r)
	}
	return results, nil
}
