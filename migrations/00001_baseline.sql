-- +goose NO TRANSACTION
-- +goose Up
-- Baseline of the main database schema, built from the per-table Schema()
-- methods that (*Database).CreateTables used to apply. The blocks are ordered so
-- that every dependency exists first; CreateTables' own order could not build an
-- empty database. Every statement is idempotent, so this is a no-op against an
-- existing database and builds the full schema on an empty one.
--
-- NO TRANSACTION: each block runs as its own implicit transaction, so locks are
-- held per table rather than across the whole schema, and enum values added with
-- ALTER TYPE are committed before later blocks use them.
--
-- Never edit this file. Schema changes go in a new numbered migration.

-- ActiveLanguage
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS active_language("guild_id" int8 NOT NULL UNIQUE, "language" varchar(8) NOT NULL, PRIMARY KEY("guild_id"));
-- +goose StatementEnd

-- Blacklist
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS blacklist("guild_id" int8 NOT NULL, "user_id" int8 NOT NULL, PRIMARY KEY("guild_id", "user_id"));
-- +goose StatementEnd

-- BotStaff
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS bot_staff(
	"user_id" int8 NOT NULL UNIQUE,
	"tier" TEXT NOT NULL DEFAULT 'helper',
	PRIMARY KEY("user_id")
);

ALTER TABLE bot_staff ADD COLUMN IF NOT EXISTS "global_view" bool NOT NULL DEFAULT false;
-- +goose StatementEnd

-- ChannelCategory
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS channel_category(
	"guild_id" int8 NOT NULL UNIQUE,
	"category_id" int8 NOT NULL UNIQUE,
	PRIMARY KEY("guild_id")
);
-- +goose StatementEnd

-- ClaimSettings
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS claim_settings(
	"guild_id" int8 NOT NULL,
	"switch_panel_claim_behavior" int2 NOT NULL DEFAULT 0,
	PRIMARY KEY("guild_id")
);
-- +goose StatementEnd

-- CustomIntegrations
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS custom_integrations(
	"id" SERIAL NOT NULL UNIQUE,
	"owner_id" int8 NOT NULL,
	"webhook_url" VARCHAR(255) NOT NULL,
	"validation_url" VARCHAR(255) NULL,
    "http_method" VARCHAR(4) NOT NULL,
	"name" VARCHAR(32) NOT NULL,
	"description" VARCHAR(255) NOT NULL,
	"image_url" VARCHAR(255) NULL,
	"privacy_policy_url" VARCHAR(255) NULL,
	"public" BOOL NOT NULL DEFAULT 'f',
	"approved" BOOL NOT NULL DEFAULT 'f',
	PRIMARY KEY("id")
);
CREATE INDEX IF NOT EXISTS custom_integrations_owner_id ON custom_integrations("owner_id");

ALTER TABLE custom_integrations ADD COLUMN IF NOT EXISTS "rejection_reason" TEXT DEFAULT NULL;
ALTER TABLE custom_integrations ADD COLUMN IF NOT EXISTS "reviewed_by" int8 DEFAULT NULL;
ALTER TABLE custom_integrations ADD COLUMN IF NOT EXISTS "reviewed_at" TIMESTAMP DEFAULT NULL;
-- +goose StatementEnd

-- CustomIntegrationGuilds
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS custom_integration_guilds(
	"integration_id" int NOT NULL,
	"guild_id" int8 NOT NULL,
	FOREIGN KEY("integration_id") REFERENCES custom_integrations("id") ON DELETE CASCADE,
	PRIMARY KEY("integration_id", "guild_id")
);
CREATE INDEX IF NOT EXISTS custom_integration_guilds_guild_id ON custom_integration_guilds("guild_id");
-- +goose StatementEnd

-- CustomIntegrationHeaders
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS custom_integration_headers(
	"id" SERIAL NOT NULL UNIQUE,
	"integration_id" int NOT NULL,
	"name" VARCHAR(32) NOT NULL,
	"value" VARCHAR(255) NOT NULL,
	UNIQUE("integration_id", "name"),
	FOREIGN KEY("integration_id") REFERENCES custom_integrations("id") ON DELETE CASCADE,
	PRIMARY KEY("id")
);
CREATE INDEX IF NOT EXISTS custom_integration_headers_integration_id ON custom_integration_headers("integration_id");
-- +goose StatementEnd

-- CustomIntegrationPlaceholders
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS custom_integration_placeholders(
	"id" SERIAL NOT NULL UNIQUE,
	"integration_id" int NOT NULL,
	"name" VARCHAR(32) NOT NULL,
	"json_path" VARCHAR(255) NOT NULL,
	UNIQUE("integration_id", "name"),
	FOREIGN KEY("integration_id") REFERENCES custom_integrations("id") ON DELETE CASCADE,
	PRIMARY KEY("id")
);
CREATE INDEX IF NOT EXISTS custom_integration_placeholders_integration_id ON custom_integration_placeholders("integration_id");
-- +goose StatementEnd

-- CustomIntegrationSecrets
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS custom_integration_secrets(
	"id" SERIAL NOT NULL UNIQUE,
	"integration_id" int NOT NULL,
	"name" VARCHAR(32) NOT NULL,
	"description" VARCHAR(255) NULL,
	UNIQUE ("integration_id", "name"),
	FOREIGN KEY("integration_id") REFERENCES custom_integrations("id") ON DELETE CASCADE,
	PRIMARY KEY("id")
);
CREATE INDEX IF NOT EXISTS custom_integration_secrets_integration_id ON custom_integration_secrets("integration_id");
-- +goose StatementEnd

-- CustomIntegrationSecretValues
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS custom_integration_secret_values(
	"secret_id" SERIAL NOT NULL UNIQUE,
	"integration_id" int NOT NULL,
    "guild_id" int8 NOT NULL,
	"value" VARCHAR(255) NOT NULL,
    FOREIGN KEY("integration_id") REFERENCES custom_integrations("id") ON DELETE CASCADE,
	FOREIGN KEY("secret_id") REFERENCES custom_integration_secrets("id") ON DELETE CASCADE,
	FOREIGN KEY("integration_id", "guild_id") REFERENCES custom_integration_guilds("integration_id", "guild_id") ON DELETE CASCADE,
	PRIMARY KEY("secret_id", "guild_id")
);
CREATE INDEX IF NOT EXISTS custom_integration_secret_values_integration_id_idx ON custom_integration_secret_values("integration_id");
CREATE INDEX IF NOT EXISTS custom_integration_secret_values_guild_id_idx ON custom_integration_secret_values("guild_id");
-- +goose StatementEnd

-- CustomColours
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS custom_colours(
	"guild_id" int8 NOT NULL,
	"colour_id" int2 NOT NULL,
	"colour_code" int4 NULL,
	PRIMARY KEY("guild_id", "colour_id")
);
ALTER TABLE custom_colours ALTER COLUMN "colour_code" DROP NOT NULL;
-- +goose StatementEnd

-- DashboardUsers
-- +goose StatementBegin
-- The original Schema() omitted the primary key that exists on live databases.
-- user_guilds references dashboard_users(user_id), which requires it.
CREATE TABLE IF NOT EXISTS dashboard_users (
    user_id int8 NOT NULL PRIMARY KEY,
    last_seen timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS dashboard_users_user_id_idx ON dashboard_users(user_id);
-- +goose StatementEnd

-- Embeds
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS embeds(
	"id" SERIAL NOT NULL UNIQUE,
	"guild_id" int8 NOT NULL,
	"title" VARCHAR(255) NULL,
	"description" TEXT NULL CONSTRAINT description_length CHECK (length(description) <= 4096),
	"url" VARCHAR(255) NULL,
	"colour" int4 NULL CONSTRAINT colour_range CHECK (colour >= 0 AND colour <= 16777215),
	"author_name" VARCHAR(255) NULL,
	"author_icon_url" VARCHAR(255) NULL,
	"author_url" VARCHAR(255) NULL,
	"image_url" VARCHAR(255) NULL,
	"thumbnail_url" VARCHAR(255) NULL,
	"footer_text" TEXT NULL CONSTRAINT footer_text_length CHECK (length(footer_text) <= 2048),
	"footer_icon_url" VARCHAR(255) NULL,
	"timestamp" TIMESTAMP NULL,
	PRIMARY KEY("id")
);
ALTER TABLE embeds ALTER COLUMN "colour" DROP NOT NULL;
CREATE INDEX IF NOT EXISTS embeds_guild_id ON embeds("guild_id");

ALTER TABLE embeds ALTER COLUMN "title" TYPE VARCHAR(256);
ALTER TABLE embeds ALTER COLUMN "author_name" TYPE VARCHAR(256);
-- +goose StatementEnd

-- EmbedFields
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS embed_fields(
	"id" SERIAL NOT NULL UNIQUE,
	"embed_id" int NOT NULL,
	"name" VARCHAR(255) NOT NULL,
	"value" TEXT NOT NULL CONSTRAINT value_length CHECK (length(value) <= 1024),
	"inline" BOOL NOT NULL,
	FOREIGN KEY("embed_id") REFERENCES embeds("id") ON DELETE CASCADE,
	PRIMARY KEY("id")
);

ALTER TABLE embed_fields ALTER COLUMN "name" TYPE VARCHAR(256);
-- +goose StatementEnd

-- Experiment
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS experiments(
		"id" SERIAL NOT NULL UNIQUE,
		"name" VARCHAR(255) NOT NULL,
		"rollout_percentage" INT NOT NULL,
		PRIMARY KEY("id")
	);
	CREATE UNIQUE INDEX IF NOT EXISTS experiments_name ON experiments("name");
-- +goose StatementEnd

-- ExperimentExposures
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS experiment_exposures(
		"experiment_key" VARCHAR(255) NOT NULL,
		"variation_id" INT NOT NULL,
		"identifier_type" VARCHAR(64) NOT NULL,
		"identifier" VARCHAR(64) NOT NULL,
		"feature_key" VARCHAR(255) NOT NULL DEFAULT '',
		"exposed_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
	);
	CREATE INDEX IF NOT EXISTS experiment_exposures_experiment_exposed_at ON experiment_exposures("experiment_key", "exposed_at");
	CREATE INDEX IF NOT EXISTS experiment_exposures_exposed_at ON experiment_exposures("exposed_at");
-- +goose StatementEnd

-- Skus
-- +goose StatementBegin
-- The original Schema() created this type unguarded, so it failed on any
-- database that already had it.
DO $$
BEGIN
    CREATE TYPE sku_type AS ENUM ('subscription', 'consumable', 'durable');
EXCEPTION
    WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS skus
(
    id    UUID DEFAULT gen_random_uuid(),
    label VARCHAR(255) NOT NULL,
    type  sku_type     NOT NULL,
    PRIMARY KEY (id)
);
-- +goose StatementEnd

-- DiscordStoreSkus
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS discord_store_skus
(
    discord_id int8 NOT NULL,
    sku_id     UUID NOT NULL,
    PRIMARY KEY (discord_id),
    FOREIGN KEY (sku_id) REFERENCES skus (id)
);
-- +goose StatementEnd

-- SubscriptionSkus
-- +goose StatementBegin
-- The original Schema() created this type unguarded, so it failed on any
-- database that already had it.
DO $$
BEGIN
    CREATE TYPE premium_tier AS ENUM ('premium', 'whitelabel');
EXCEPTION
    WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS subscription_skus
(
    sku_id    UUID         NOT NULL,
    tier      premium_tier NOT NULL,
    priority  INT          NOT NULL,
    is_global BOOLEAN      NOT NULL DEFAULT FALSE,
    PRIMARY KEY (sku_id),
    FOREIGN KEY (sku_id) REFERENCES skus (id)
);
-- +goose StatementEnd

-- Forms
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS forms(
	"form_id" SERIAL NOT NULL UNIQUE,
	"guild_id" int8 NOT NULL,
	"title" VARCHAR(255) NOT NULL,
    "custom_id" VARCHAR(100) UNIQUE NOT NULL,
	PRIMARY KEY("form_id")
);
CREATE INDEX IF NOT EXISTS forms_guild_id ON forms("guild_id");
-- +goose StatementEnd

-- FormInput
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS form_input(
	"id" SERIAL NOT NULL UNIQUE,
	"form_id" int NOT NULL,
	"type" int NOT NULL DEFAULT 4,
	"position" int NOT NULL,
	"custom_id" VARCHAR(100) UNIQUE NOT NULL,
	"style" int2 NOT NULL,
	"label" VARCHAR(255) NOT NULL,
	"description" VARCHAR(100) NULL,
	"placeholder" VARCHAR(100) NULL,
	"required" BOOL NOT NULL DEFAULT 't',
	"min_length" int2 DEFAULT NULL,
	"max_length" int2 DEFAULT NULL,
	"content" VARCHAR(4000) NULL,
	FOREIGN KEY("form_id") REFERENCES forms("form_id") ON DELETE CASCADE,
	UNIQUE("form_id", "position") DEFERRABLE INITIALLY DEFERRED,
	CHECK(position >= 1),
	CHECK(position <= 5),
	PRIMARY KEY("id")
	);
	CREATE INDEX IF NOT EXISTS form_input_form_id ON form_input("form_id");

	ALTER TABLE form_input ADD COLUMN IF NOT EXISTS "content" VARCHAR(4000) DEFAULT NULL;
-- +goose StatementEnd

-- FormInputOption
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS form_input_option(
	"id" SERIAL NOT NULL UNIQUE,
	"form_input_id" int NOT NULL,
	"position" int NOT NULL,
	"label" VARCHAR(100) NOT NULL,
	"description" VARCHAR(255) NULL,
	"value" VARCHAR(100) NOT NULL,
	FOREIGN KEY("form_input_id") REFERENCES form_input("id") ON DELETE CASCADE,
	UNIQUE("form_input_id", "position") DEFERRABLE INITIALLY DEFERRED,
	CHECK(position >= 1),
	CHECK(position <= 25),
	PRIMARY KEY("id")
	);
-- The original Schema() named a non-existent table (form_input_options) here.
CREATE INDEX IF NOT EXISTS form_input_option_form_input_id ON form_input_option("form_input_id");
-- +goose StatementEnd

-- FormInputApiConfig
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS form_input_api_config(
		"id" SERIAL NOT NULL UNIQUE,
		"form_input_id" INT NOT NULL UNIQUE,
		"endpoint_url" VARCHAR(500) NOT NULL,
		"method" VARCHAR(10) NOT NULL DEFAULT 'GET',
		"cache_duration_seconds" INT DEFAULT 300,
		"no_options_message" VARCHAR(100),
		"created_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
		"updated_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
		FOREIGN KEY("form_input_id") REFERENCES form_input("id") ON DELETE CASCADE,
		CHECK(method IN ('GET', 'POST', 'PUT', 'PATCH', 'DELETE')),
		CHECK(cache_duration_seconds >= 0),
		PRIMARY KEY("id")
	);
	CREATE INDEX IF NOT EXISTS form_input_api_config_form_input_id ON form_input_api_config("form_input_id");

	ALTER TABLE form_input_api_config ADD COLUMN IF NOT EXISTS "body_template" TEXT DEFAULT NULL;
-- +goose StatementEnd

-- FormInputApiHeaders
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS form_input_api_headers(
		"id" SERIAL NOT NULL UNIQUE,
		"api_config_id" INT NOT NULL,
		"header_name" VARCHAR(255) NOT NULL,
		"header_value" TEXT NOT NULL,
		"is_secret" BOOLEAN DEFAULT FALSE,
		FOREIGN KEY("api_config_id") REFERENCES form_input_api_config("id") ON DELETE CASCADE,
		UNIQUE("api_config_id", "header_name"),
		PRIMARY KEY("id")
	);
	CREATE INDEX IF NOT EXISTS form_input_api_headers_api_config_id ON form_input_api_headers("api_config_id");
-- +goose StatementEnd

-- GdprLogs
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS gdpr_logs (
	id SERIAL PRIMARY KEY,
	requester VARCHAR(256) NOT NULL,
	request_type VARCHAR(256) NOT NULL,
	request_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
	status TEXT NOT NULL
);
-- +goose StatementEnd

-- GlobalBlacklist
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS global_blacklist(
	"user_id" int8 NOT NULL UNIQUE,
	PRIMARY KEY("user_id")
);
-- +goose StatementEnd

-- GuildLeaveTime
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS guild_leave_time(
	"guild_id" int8 NOT NULL UNIQUE,
	"leave_time" timestamptz NOT NULL,
	PRIMARY KEY("guild_id")
);
-- +goose StatementEnd

-- DashboardOnboarding
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS dashboard_onboarding(
	"guild_id"                INT8 NOT NULL,
	"onboarding_completed"    BOOL NOT NULL DEFAULT false,
	"onboarding_completed_at" TIMESTAMPTZ DEFAULT NULL,
	"current_step"            INT2 NOT NULL DEFAULT 0,
	"skipped"                 BOOL NOT NULL DEFAULT false,
	PRIMARY KEY("guild_id")
);
-- +goose StatementEnd

-- GuildMetadata
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS guild_metadata(
	"guild_id" int8 NOT NULL,
	"on_call_role" int8 DEFAULT NULL,
	PRIMARY KEY("guild_id")
);
-- +goose StatementEnd

-- LegacyPremiumEntitlements
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS legacy_premium_entitlements
(
    "user_id"    int8         NOT NULL UNIQUE,
    "tier"       int4         NOT NULL,
    "sku_label"  VARCHAR(255) NOT NULL,
    "sku_id"     UUID         NOT NULL,
    "is_legacy"  BOOLEAN      NOT NULL,
    "expires_at" timestamp    NOT NULL,
    PRIMARY KEY ("user_id"),
    FOREIGN KEY ("sku_id") REFERENCES skus ("id")
);
-- +goose StatementEnd

-- MultiPanels
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS multi_panels(
	"id" SERIAL NOT NULL,
	"message_id" int8 NOT NULL,
	"channel_id" int8 NOT NULL,
	"guild_id" int8 NOT NULL,
	"select_menu" bool DEFAULT 'f',
	"select_menu_placeholder" VARCHAR(150) DEFAULT NULL,
	"embed" JSONB DEFAULT NULL,
	PRIMARY KEY("id")
);
CREATE INDEX IF NOT EXISTS multi_panels_guild_id ON multi_panels("guild_id");
CREATE INDEX IF NOT EXISTS multi_panels_message_id ON multi_panels("message_id");
-- +goose StatementEnd

-- MultiServerSkus
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS multi_server_skus
(
    sku_id            UUID NOT NULL,
    servers_permitted INT  NOT NULL,
    PRIMARY KEY (sku_id),
    FOREIGN KEY (sku_id) REFERENCES skus (id)
);
-- +goose StatementEnd

-- OnCall
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS on_call(
	"guild_id" int8 NOT NULL,
	"user_id" int8 NOT NULL,
	"is_on_call" bool NOT NULL,
	PRIMARY KEY("guild_id", "user_id")
);
-- +goose StatementEnd

-- Panel
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panels(
	"panel_id" SERIAL NOT NULL UNIQUE,
	"message_id" int8 NOT NULL UNIQUE,
	"channel_id" int8 NOT NULL,
	"guild_id" int8 NOT NULL,
	"title" varchar(255) NOT NULL,
	"content" text NOT NULL,
	"colour" int4 NULL,
	"target_category" int8 NOT NULL,
	"emoji_name" varchar(32) DEFAULT NULL,
	"emoji_id" int8 DEFAULT NULL,
	"emoji_animated" bool NOT NULL DEFAULT false,
	"welcome_message" int NULL,
	"default_team" bool NOT NULL,
	"custom_id" varchar(100) NOT NULL,
	"image_url" varchar(255),
	"thumbnail_url" varchar(255),
	"button_style" int2 DEFAULT 1,
	"button_label" varchar(80) NOT NULL,
	"form_id" int DEFAULT NULL,
	"naming_scheme" varchar(100) DEFAULT NULL,
	"force_disabled" bool NOT NULL DEFAULT false,
	"disabled" bool NOT NULL DEFAULT false,
	"exit_survey_form_id" int DEFAULT NULL,
	"pending_category" int8 DEFAULT NULL,
	"mention_behaviour" varchar(20) NOT NULL DEFAULT 'none',
	"transcript_channel_id" int8 DEFAULT NULL,
	"use_threads" bool NOT NULL DEFAULT false,
	"ticket_notification_channel" int8 DEFAULT NULL,
	"cooldown_seconds" int NOT NULL DEFAULT 0,
	"ticket_limit" int2 DEFAULT NULL,
	"hide_close_button" bool NOT NULL DEFAULT false,
	"hide_close_with_reason_button" bool NOT NULL DEFAULT false,
	"hide_claim_button" bool NOT NULL DEFAULT false,
	"show_in_open_command" bool NOT NULL DEFAULT false,
	"store_transcripts" bool NOT NULL DEFAULT true,
	"overflow_enabled" bool NOT NULL DEFAULT false,
	"overflow_category_id" int8 DEFAULT NULL,
	"users_can_close" bool NOT NULL DEFAULT true,
	"close_confirmation" bool NOT NULL DEFAULT true,
	"feedback_enabled" bool NOT NULL DEFAULT false,
	"support_can_view" bool NOT NULL DEFAULT true,
	"support_can_type" bool NOT NULL DEFAULT false,
	FOREIGN KEY ("welcome_message") REFERENCES embeds("id") ON DELETE SET NULL,
	FOREIGN KEY ("form_id") REFERENCES forms("form_id"),
	FOREIGN KEY ("exit_survey_form_id") REFERENCES forms("form_id"),
	PRIMARY KEY("panel_id")
);
ALTER TABLE panels ALTER COLUMN "colour" DROP NOT NULL;
CREATE INDEX IF NOT EXISTS panels_guild_id ON panels("guild_id");
CREATE INDEX IF NOT EXISTS panels_message_id ON panels("message_id");
CREATE INDEX IF NOT EXISTS panels_form_id ON panels("form_id");
CREATE INDEX IF NOT EXISTS panels_guild_id_form_id ON panels("guild_id", "form_id");
CREATE INDEX IF NOT EXISTS panels_custom_id ON panels("custom_id");
-- +goose StatementEnd

-- PanelTicketPermissions
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_ticket_permissions(
	"panel_id" int8 NOT NULL,
	"add_reactions" bool NOT NULL DEFAULT false,
	"send_tts_messages" bool NOT NULL DEFAULT false,
	"embed_links" bool NOT NULL DEFAULT false,
	"attach_files" bool NOT NULL DEFAULT false,
	"use_external_emojis" bool NOT NULL DEFAULT false,
	"use_external_stickers" bool NOT NULL DEFAULT false,
	"send_voice_messages" bool NOT NULL DEFAULT false,
	PRIMARY KEY("panel_id")
);
-- +goose StatementEnd

-- PanelAccessControlRules
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_access_control_rules
(
    "panel_id" int        NOT NULL,
    "role_id"  int8       NOT NULL,
    "position" int        NOT NULL,
    "action"   varchar(5) NOT NULL,
    UNIQUE ("panel_id", "role_id"),
    UNIQUE ("panel_id", "position"),
    FOREIGN KEY ("panel_id") REFERENCES panels ("panel_id") ON DELETE CASCADE ON UPDATE CASCADE,
    PRIMARY KEY ("panel_id", "role_id")
);
CREATE INDEX IF NOT EXISTS panel_access_control_rules_panel_id ON panel_access_control_rules ("panel_id");
-- +goose StatementEnd

-- MultiPanelTargets
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS multi_panel_targets(
	"multi_panel_id" int4 NOT NULL,
	"panel_id" int NOT NULL,
	"position" int NOT NULL DEFAULT 0,
	"custom_label" VARCHAR(80),
	"description" VARCHAR(100),
	"custom_emoji_name" VARCHAR(32),
	"custom_emoji_id" int8,
	FOREIGN KEY("multi_panel_id") REFERENCES multi_panels("id") ON DELETE CASCADE,
	FOREIGN KEY ("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE,
	PRIMARY KEY("multi_panel_id", "panel_id"),
	UNIQUE("multi_panel_id", "position")
);
CREATE INDEX IF NOT EXISTS multi_panel_targets_multi_panel_id ON multi_panel_targets("multi_panel_id");
-- +goose StatementEnd

-- PanelRoleMentions
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_role_mentions(
	"panel_id" int NOT NULL,
	"role_id" int8 NOT NULL,
	FOREIGN KEY("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("panel_id", "role_id")
);
CREATE INDEX IF NOT EXISTS panel_role_mentions_panel_id ON panel_role_mentions("panel_id");
-- +goose StatementEnd

-- PanelSupportHours
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_support_hours (
    "id" SERIAL PRIMARY KEY,
    "panel_id" INTEGER NOT NULL,
    "day_of_week" INTEGER NOT NULL CHECK (day_of_week >= 0 AND day_of_week <= 6),
    "start_time" TIME NOT NULL,
    "end_time" TIME NOT NULL,
    "enabled" BOOLEAN NOT NULL DEFAULT true,
    "timezone" VARCHAR(50) NOT NULL DEFAULT 'UTC',
    FOREIGN KEY ("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE,
    UNIQUE("panel_id", "day_of_week")
);

CREATE INDEX IF NOT EXISTS panel_support_hours_panel_id ON panel_support_hours("panel_id");
CREATE INDEX IF NOT EXISTS panel_support_hours_enabled ON panel_support_hours("panel_id", "enabled");
-- +goose StatementEnd

-- PanelSupportHoursSettings
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_support_hours_settings (
    "panel_id" INTEGER NOT NULL PRIMARY KEY,
    "out_of_hours_behaviour" VARCHAR(50) NOT NULL DEFAULT 'block_creation',
    "out_of_hours_title" VARCHAR(100) NOT NULL DEFAULT 'Support is currently unavailable',
    "out_of_hours_message" TEXT NOT NULL DEFAULT '',
    "out_of_hours_colour" int4 DEFAULT NULL,
    FOREIGN KEY ("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE
);
ALTER TABLE panel_support_hours_settings ALTER COLUMN "out_of_hours_colour" DROP NOT NULL;
ALTER TABLE panel_support_hours_settings ALTER COLUMN "out_of_hours_colour" DROP DEFAULT;
-- +goose StatementEnd

-- PanelAutoClose
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_auto_close(
	"panel_id" int NOT NULL,
	"enabled" bool NOT NULL DEFAULT false,
	"since_open_with_no_response" interval,
	"since_last_message" interval,
	"on_user_leave" bool,
	FOREIGN KEY("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE,
	PRIMARY KEY("panel_id")
);
-- +goose StatementEnd

-- PanelCloseReasons
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_close_reasons(
	"panel_id" int NOT NULL,
	"reasons" text[] NOT NULL DEFAULT '{}',
	"allow_custom" bool NOT NULL DEFAULT true,
	FOREIGN KEY("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("panel_id")
);
-- +goose StatementEnd

-- PanelUserMention
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_user_mentions(
	"panel_id" int NOT NULL,
	"should_mention_user" bool NOT NULL,
	FOREIGN KEY("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("panel_id")
);
-- +goose StatementEnd

-- PanelHereMention
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_here_mentions(
	"panel_id" int NOT NULL,
	"should_mention_here" bool NOT NULL,
	FOREIGN KEY("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("panel_id")
);
-- +goose StatementEnd

-- PolarProducts
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS polar_products (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "polar_product_id" TEXT NOT NULL UNIQUE,
    "sku_id" UUID NOT NULL REFERENCES skus("id"),
    "name" TEXT NOT NULL,
    "description" TEXT NOT NULL DEFAULT '',
    "interval" TEXT NOT NULL DEFAULT 'month',
    "price" INT NOT NULL,
    "currency" TEXT NOT NULL DEFAULT 'usd',
    "features" TEXT[] NOT NULL DEFAULT '{}',
    "highlighted" BOOLEAN NOT NULL DEFAULT false,
    "sort_order" INT NOT NULL DEFAULT 0,
    "tier" TEXT NOT NULL DEFAULT 'premium',
    "servers_permitted" INT DEFAULT NULL
);
-- +goose StatementEnd

-- Permissions
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS permissions(
	"guild_id" int8 NOT NULL,
	"user_id" int8 NOT NULL,
	"support" bool NOT NULL,
	"admin" bool NOT NULL,
	PRIMARY KEY("guild_id", "user_id")
);
CREATE INDEX IF NOT EXISTS permissions_guild_id ON permissions("guild_id");
-- +goose StatementEnd

-- PremiumGuilds
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS premium_guilds(
	"guild_id" int8 NOT NULL UNIQUE,
	"expiry" timestamp NOT NULL,
	PRIMARY KEY("guild_id")
);
-- +goose StatementEnd

-- PremiumKeys
-- +goose StatementBegin
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE TABLE IF NOT EXISTS premium_keys(
	"key" uuid NOT NULL UNIQUE,
	"length" interval NOT NULL,
	"sku_id" UUID NOT NULL,
	"generated_at" TIMESTAMPTZ NOT NULL,
	PRIMARY KEY("key"),
	FOREIGN KEY("sku_id") REFERENCES skus("id")
);
-- +goose StatementEnd

-- RoleBlacklist
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS role_blacklist("guild_id" int8 NOT NULL, "role_id" int8 NOT NULL, PRIMARY KEY("guild_id", "role_id"));
-- +goose StatementEnd

-- RolePermissions
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS role_permissions(
	"guild_id" int8 NOT NULL,
	"role_id" int8 NOT NULL,
	"support" bool NOT NULL,
	"admin" bool NOT NULL,
	CHECK ("role_id" != "guild_id"),
	PRIMARY KEY ("role_id")
);
CREATE INDEX IF NOT EXISTS role_permissions_guild_id ON role_permissions("guild_id");
-- +goose StatementEnd

-- ServerBlacklist
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS server_blacklist("guild_id" int8 NOT NULL UNIQUE, PRIMARY KEY("guild_id"));
-- +goose StatementEnd

-- Settings
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS settings(
	"guild_id" int8 NOT NULL,
	"context_menu_permission_level" int DEFAULT '0',
	"context_menu_add_sender" bool DEFAULT 't',
	"context_menu_panel" int DEFAULT NULL,
	"anonymise_dashboard_responses" bool DEFAULT 'f',
	"ticket_limit" int2 NOT NULL DEFAULT 10,
	FOREIGN KEY("context_menu_panel") REFERENCES panels("panel_id") ON DELETE SET NULL,
	PRIMARY KEY("guild_id")
);
ALTER TABLE settings ADD COLUMN IF NOT EXISTS "ticket_limit" int2 NOT NULL DEFAULT 10;
-- +goose StatementEnd

-- StaffOverride
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS staff_override(
	"guild_id" int8 NOT NULL UNIQUE,
	"expires" timestamptz NOT NULL,
	PRIMARY KEY("guild_id")
);
-- +goose StatementEnd

-- SubmissionBlacklist
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS submission_blacklist(
	"feature" TEXT NOT NULL,
	"target_type" TEXT NOT NULL,
	"target_id" int8 NOT NULL,
	"reason" TEXT,
	PRIMARY KEY("feature", "target_type", "target_id")
);
-- +goose StatementEnd

-- SupportTeam
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS support_team(
	"id" SERIAL NOT NULL UNIQUE,
	"guild_id" int8 NOT NULL,
	"name" VARCHAR(32) NOT NULL,
	"on_call_role_id" int8 DEFAULT NULL UNIQUE,
	UNIQUE("guild_id", "name"),
	PRIMARY KEY("id")
);
-- +goose StatementEnd

-- SupportTeamMembers
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS support_team_members(
	"team_id" int NOT NULL,
	"user_id" int8 NOT NULL,
	FOREIGN KEY("team_id") REFERENCES support_team("id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("team_id", "user_id")
);
-- +goose StatementEnd

-- SupportTeamRoles
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS support_team_roles(
	"team_id" int NOT NULL,
	"role_id" int8 NOT NULL,
	FOREIGN KEY("team_id") REFERENCES support_team("id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("team_id", "role_id")
);
-- +goose StatementEnd

-- SupportTeamPermissions
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS support_team_permissions(
	"team_id"                 int  NOT NULL,
	"add_reactions"            bool NOT NULL DEFAULT 't',
	"send_messages"            bool NOT NULL DEFAULT 't',
	"send_tts_messages"        bool NOT NULL DEFAULT 't',
	"embed_links"              bool NOT NULL DEFAULT 't',
	"attach_files"             bool NOT NULL DEFAULT 't',
	"mention_everyone"         bool NOT NULL DEFAULT 'f',
	"use_external_emojis"      bool NOT NULL DEFAULT 't',
	"use_application_commands" bool NOT NULL DEFAULT 't',
	"use_external_stickers"    bool NOT NULL DEFAULT 't',
	"send_voice_messages"      bool NOT NULL DEFAULT 't',
	FOREIGN KEY("team_id") REFERENCES support_team("id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("team_id")
);
-- +goose StatementEnd

-- PanelTeams
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_teams(
	"panel_id" int NOT NULL,
	"team_id" int NOT NULL,
	FOREIGN KEY("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE ON UPDATE CASCADE,
	FOREIGN KEY("team_id") REFERENCES support_team("id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("panel_id", "team_id")
);
CREATE INDEX IF NOT EXISTS panel_teams_panel_id ON panel_teams("panel_id");
-- +goose StatementEnd

-- Tag
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS tags(
	"tag_id" varchar(16) NOT NULL,
	"guild_id" int8 NOT NULL,
	"content" text DEFAULT NULL CONSTRAINT content_length CHECK (length(content) <= 4096),
	"embed" JSONB DEFAULT NULL,
	"application_command_id" int8 DEFAULT NULL,
	PRIMARY KEY("guild_id", "tag_id")
);
CREATE INDEX IF NOT EXISTS tags_guild_id_idx ON tags("guild_id");

ALTER TABLE tags ADD COLUMN IF NOT EXISTS "kb_article_id" int4 DEFAULT NULL;
-- +goose StatementEnd

-- KBCategories
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS kb_categories(
	"id" SERIAL,
	"guild_id" int8 NOT NULL,
	"name" varchar(50) NOT NULL,
	"emoji" varchar(64) DEFAULT NULL,
	"position" int4 NOT NULL DEFAULT 0,
	PRIMARY KEY("id"),
	UNIQUE("guild_id", "name")
);
CREATE INDEX IF NOT EXISTS kb_categories_guild_id_idx ON kb_categories("guild_id");
-- +goose StatementEnd

-- KBArticles
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS kb_articles(
	"id" SERIAL,
	"guild_id" int8 NOT NULL,
	"title" varchar(100) NOT NULL,
	"slug" varchar(100) NOT NULL,
	"description" varchar(255) DEFAULT NULL,
	"content" text DEFAULT NULL CONSTRAINT kb_content_length CHECK (length(content) <= 4096),
	"embed" JSONB DEFAULT NULL,
	"category_ids" int4[] DEFAULT '{}',
	"keywords" text[] DEFAULT '{}',
	"position" int4 NOT NULL DEFAULT 0,
	"published" bool NOT NULL DEFAULT true,
	"show_helpful_count" bool NOT NULL DEFAULT false,
	"helpful_count" int4 NOT NULL DEFAULT 0,
	"not_helpful_count" int4 NOT NULL DEFAULT 0,
	"search_vector" tsvector,
	"created_at" timestamptz NOT NULL DEFAULT NOW(),
	"updated_at" timestamptz NOT NULL DEFAULT NOW(),
	PRIMARY KEY("id"),
	UNIQUE("guild_id", "slug")
);
CREATE INDEX IF NOT EXISTS kb_articles_guild_id_idx ON kb_articles("guild_id");
CREATE INDEX IF NOT EXISTS kb_articles_keywords_idx ON kb_articles USING GIN("keywords");

CREATE INDEX IF NOT EXISTS kb_articles_search_idx ON kb_articles USING GIN("search_vector");

CREATE OR REPLACE FUNCTION kb_articles_search_vector_update() RETURNS trigger AS $$
BEGIN
	NEW.search_vector :=
		setweight(to_tsvector('english', coalesce(NEW.title, '')), 'A') ||
		setweight(to_tsvector('english', coalesce(NEW.content, '')), 'B') ||
		setweight(to_tsvector('english', coalesce(array_to_string(NEW.keywords, ' '), '')), 'C');
	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

ALTER TABLE kb_articles ADD COLUMN IF NOT EXISTS "show_helpful_count" bool NOT NULL DEFAULT false;
ALTER TABLE kb_articles ADD COLUMN IF NOT EXISTS "helpful_count" int4 NOT NULL DEFAULT 0;
ALTER TABLE kb_articles ADD COLUMN IF NOT EXISTS "not_helpful_count" int4 NOT NULL DEFAULT 0;

DROP TRIGGER IF EXISTS kb_articles_search_vector_trigger ON kb_articles;
CREATE TRIGGER kb_articles_search_vector_trigger
	BEFORE INSERT OR UPDATE ON kb_articles
	FOR EACH ROW EXECUTE FUNCTION kb_articles_search_vector_update();
-- +goose StatementEnd

-- KBArticleFeedback
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS kb_article_feedback(
	"id" serial NOT NULL,
	"guild_id" int8 NOT NULL,
	"article_id" int4 NOT NULL,
	"panel_id" int4 NULL,
	"user_id" int8 NOT NULL,
	"helpful" bool NOT NULL,
	"created_at" timestamptz NOT NULL DEFAULT now(),
	FOREIGN KEY("article_id") REFERENCES kb_articles("id") ON DELETE CASCADE,
	PRIMARY KEY("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS kb_article_feedback_article_user_uindex ON kb_article_feedback("article_id", "user_id");
CREATE INDEX IF NOT EXISTS kb_article_feedback_guild_id_idx ON kb_article_feedback("guild_id");
-- +goose StatementEnd

-- KBSettings
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS kb_settings(
	"guild_id" int8 NOT NULL PRIMARY KEY,
	"primary_bg" int4 DEFAULT NULL,
	"card_bg" int4 DEFAULT NULL,
	"text_colour" int4 DEFAULT NULL,
	"accent_colour" int4 DEFAULT NULL,
	"logo_url" text DEFAULT NULL,
	"hide_branding" bool NOT NULL DEFAULT false
);
-- +goose StatementEnd

-- PanelKBCategories
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS panel_kb_categories(
	"panel_id" int4 NOT NULL,
	"category_id" int4 NOT NULL,
	PRIMARY KEY("panel_id", "category_id")
);
-- +goose StatementEnd

-- Tickets
-- +goose StatementBegin
DO $$
BEGIN
	CREATE TYPE ticket_status AS ENUM ('OPEN', 'PENDING', 'CLOSED');
EXCEPTION
	WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS tickets(
	"id" int4 NOT NULL,
	"guild_id" int8 NOT NULL,
	"channel_id" int8 UNIQUE,
	"user_id" int8 NOT NULL,
	"open" bool NOT NULL,
	"open_time" timestamptz NOT NULL,
	"welcome_message_id" int8,
	"panel_id" int,
	"has_transcript" bool NOT NULL DEFAULT 'f',
	"close_time" timestamptz DEFAULT NULL,
    "is_thread" bool NOT NULL DEFAULT 'f',
    "join_message_id" int8 DEFAULT NULL,
    "notes_thread_id" int8 DEFAULT NULL,
    "status" ticket_status NOT NULL,
    "source" int2 NOT NULL DEFAULT 0,
	FOREIGN KEY("panel_id") REFERENCES panels("panel_id") ON DELETE SET NULL ON UPDATE CASCADE,
	PRIMARY KEY("id", "guild_id")
);
CREATE TABLE IF NOT EXISTS guild_ticket_counters (
    guild_id bigint PRIMARY KEY,
    last_ticket_id integer NOT NULL DEFAULT 0
);
-- The original Schema() also created tickets_channel_id here. It duplicates the
-- index behind the UNIQUE constraint on channel_id, and production never had it,
-- so building it would only block writes to tickets.
CREATE INDEX IF NOT EXISTS tickets_panel_id ON tickets("panel_id");
CREATE INDEX IF NOT EXISTS tickets_guild_id_open_time ON tickets("guild_id", "open_time");
ALTER TABLE tickets ADD COLUMN IF NOT EXISTS "source" int2 NOT NULL DEFAULT 0;
-- +goose StatementEnd

-- TicketLastMessage
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS ticket_last_message(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"last_message_id" int8,
	"last_message_time" timestamptz,
    "user_id" int8,
	"user_is_staff" bool NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
-- +goose StatementEnd

-- Participants
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS participant(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"user_id" int8 NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id", "user_id")
);
-- +goose StatementEnd

-- AutoCloseExclude
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS auto_close_exclude(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
-- +goose StatementEnd

-- CloseReason
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS close_reason(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"close_reason" TEXT,
	"closed_by" int8,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
-- +goose StatementEnd

-- CloseRequest
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS close_request(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"user_id" int8 NOT NULL,
	"close_at" timestamptz,
	"close_reason" VARCHAR(255),
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
-- +goose StatementEnd

-- ServiceRatings
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS service_ratings(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"rating" int2 NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
-- +goose StatementEnd

-- ExitSurveyResponses
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS exit_survey_responses(
    "guild_id" int8 NOT NULL,
    "ticket_id" int4 NOT NULL,
    "form_id" int4,
    "question_id" int4,
    "response" TEXT,
    FOREIGN KEY ("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
    FOREIGN KEY ("form_id") REFERENCES forms("form_id") ON DELETE CASCADE,
    FOREIGN KEY ("question_id") REFERENCES form_input("id") ON DELETE CASCADE,
    PRIMARY KEY ("guild_id", "ticket_id", "question_id")
);

CREATE INDEX IF NOT EXISTS exit_survey_responses_guild_id ON exit_survey_responses("guild_id");
CREATE INDEX IF NOT EXISTS exit_survey_responses_form_id ON exit_survey_responses("form_id");
-- +goose StatementEnd

-- ArchiveMessages
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS archive_messages (
    guild_id int8 NOT NULL,
    ticket_id int4 NOT NULL,
    channel_id int8 NOT NULL,
    message_id int8 NOT NULL,
    FOREIGN KEY (guild_id, ticket_id) REFERENCES tickets(guild_id, id) ON DELETE CASCADE,
    PRIMARY KEY (guild_id, ticket_id)
);
-- +goose StatementEnd

-- ArchiveDmMessages
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS archive_dm_messages (
    guild_id int8 NOT NULL,
    ticket_id int4 NOT NULL,
    message_id int8 NOT NULL,
    FOREIGN KEY (guild_id, ticket_id) REFERENCES tickets(guild_id, id) ON DELETE CASCADE,
    PRIMARY KEY (guild_id, ticket_id)
);
-- +goose StatementEnd

-- CategoryUpdateQueue
-- +goose StatementBegin
DO $$
BEGIN
    CREATE TYPE ticket_status AS ENUM ('OPEN', 'PENDING', 'CLOSED');
EXCEPTION
    WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS category_update_queue (
    guild_id INT8 NOT NULL,
    ticket_id INT8 NOT NULL,
    new_status ticket_status NOT NULL,
    status_changed_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (guild_id, ticket_id),
    FOREIGN KEY (guild_id, ticket_id) REFERENCES tickets(guild_id, id) ON DELETE CASCADE
);
-- +goose StatementEnd

-- TicketLabels
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS ticket_labels(
	"guild_id" int8 NOT NULL,
	"label_id" SERIAL,
	"name" varchar(32) NOT NULL,
	"colour" int4 NOT NULL DEFAULT 4869178,
	PRIMARY KEY("guild_id", "label_id"),
	UNIQUE("guild_id", "name")
);
CREATE INDEX IF NOT EXISTS ticket_labels_guild_id_idx ON ticket_labels("guild_id");
-- +goose StatementEnd

-- TicketLabelAssignments
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS ticket_label_assignments(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"label_id" int4 NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id") ON DELETE CASCADE,
	FOREIGN KEY("guild_id", "label_id") REFERENCES ticket_labels("guild_id", "label_id") ON DELETE CASCADE,
	PRIMARY KEY("guild_id", "ticket_id", "label_id")
);
CREATE INDEX IF NOT EXISTS tkla_guild_ticket_idx ON ticket_label_assignments("guild_id", "ticket_id");
CREATE INDEX IF NOT EXISTS tkla_guild_label_idx ON ticket_label_assignments("guild_id", "label_id");
-- +goose StatementEnd

-- TicketMessageCounts
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS ticket_message_counts(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"staff_messages" int4 NOT NULL DEFAULT 0,
	"user_messages" int4 NOT NULL DEFAULT 0,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
CREATE INDEX IF NOT EXISTS ticket_message_counts_guild_id ON ticket_message_counts("guild_id");
-- +goose StatementEnd

-- GalleryListings
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS gallery_listings (
	"id"                 SERIAL PRIMARY KEY,
	"submitter_user_id"  INT8 NOT NULL,
	"source_guild_id"    INT8 NOT NULL,
	"listing_type"       VARCHAR(20) NOT NULL DEFAULT 'panel',
	"name"               VARCHAR(100) NOT NULL,
	"description"        TEXT NOT NULL,
	"category"           VARCHAR(50) NOT NULL,
	"status"             VARCHAR(20) NOT NULL DEFAULT 'pending',
	"review_note"        TEXT,
	"reviewed_by"        INT8,
	"reviewed_at"        TIMESTAMPTZ,
	"import_count"       INT NOT NULL DEFAULT 0,
	"featured"           BOOL NOT NULL DEFAULT false,
	"snapshot_data"      JSONB,
	"title"              VARCHAR(255) NOT NULL DEFAULT '',
	"content"            TEXT NOT NULL DEFAULT '',
	"colour"             INT4 NULL,
	"image_url"          TEXT,
	"thumbnail_url"      TEXT,
	"button_style"       INT2 DEFAULT 1,
	"button_label"       VARCHAR(80) NOT NULL DEFAULT '',
	"emoji_name"         VARCHAR(32),
	"welcome_message"    JSONB,
	"created_at"         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
	"updated_at"         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE gallery_listings ALTER COLUMN "colour" DROP NOT NULL;
ALTER TABLE gallery_listings ALTER COLUMN "colour" DROP DEFAULT;
CREATE INDEX IF NOT EXISTS gallery_listings_status_idx ON gallery_listings("status");
CREATE INDEX IF NOT EXISTS gallery_listings_category_idx ON gallery_listings("category");
CREATE INDEX IF NOT EXISTS gallery_listings_listing_type_idx ON gallery_listings("listing_type");
CREATE INDEX IF NOT EXISTS gallery_listings_submitter_user_id_idx ON gallery_listings("submitter_user_id");
CREATE INDEX IF NOT EXISTS gallery_listings_source_guild_id_idx ON gallery_listings("source_guild_id");
CREATE INDEX IF NOT EXISTS gallery_listings_featured_idx ON gallery_listings("featured") WHERE "featured" = true;
CREATE INDEX IF NOT EXISTS gallery_listings_import_count_idx ON gallery_listings("import_count" DESC);
CREATE INDEX IF NOT EXISTS gallery_listings_created_at_idx ON gallery_listings("created_at" DESC);
-- +goose StatementEnd

-- GalleryListingTags
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS gallery_listing_tags (
	"listing_id"  INT NOT NULL REFERENCES gallery_listings("id") ON DELETE CASCADE,
	"tag"         VARCHAR(30) NOT NULL,
	PRIMARY KEY ("listing_id", "tag")
);
CREATE INDEX IF NOT EXISTS gallery_listing_tags_tag_idx ON gallery_listing_tags("tag");
-- +goose StatementEnd

-- FirstResponseTime
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS first_response_time(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"user_id" int8 NOT NULL,
	"response_time" interval NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
CREATE INDEX IF NOT EXISTS first_response_time_guild_id ON first_response_time("guild_id");
-- +goose StatementEnd

-- TicketMembers
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS ticket_members(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"user_id" int8 NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id", "user_id")
);

CREATE INDEX IF NOT EXISTS ticket_members_guild_ticket ON ticket_members("guild_id", "ticket_id");
-- +goose StatementEnd

-- TicketClaims
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS ticket_claims(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"user_id" int8 NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
-- +goose StatementEnd

-- UsedKeys
-- +goose StatementBegin
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE TABLE IF NOT EXISTS used_keys(
	"key" uuid NOT NULL UNIQUE,
	"guild_id" int8 NOT NULL,
	"activated_by" int8 NOT NULL,
	PRIMARY KEY("key")
);
-- +goose StatementEnd

-- UserEmails
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS user_emails (
    "user_id"    INT8 NOT NULL PRIMARY KEY,
    "email"      TEXT NOT NULL,
    "verified"   BOOLEAN NOT NULL DEFAULT FALSE,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
-- +goose StatementEnd

-- EmailVerificationCodes
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS email_verification_codes (
    "user_id"         INT8 NOT NULL PRIMARY KEY,
    "code"            TEXT NOT NULL,
    "expires_at"      TIMESTAMPTZ NOT NULL,
    "created_at"      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "failed_attempts" INT NOT NULL DEFAULT 0
);
-- +goose StatementEnd

-- Notifications
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS notifications (
    "id"         BIGSERIAL PRIMARY KEY,
    "user_id"    INT8 NOT NULL,
    "category"   TEXT NOT NULL,
    "title"      TEXT NOT NULL,
    "body"       TEXT NOT NULL,
    "link"       TEXT,
    "read"       BOOLEAN NOT NULL DEFAULT FALSE,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id_read ON notifications("user_id", "read");
CREATE INDEX IF NOT EXISTS idx_notifications_user_id_created ON notifications("user_id", "created_at" DESC);
-- +goose StatementEnd

-- NotificationPreferences
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS notification_preferences (
    "user_id"    INT8 NOT NULL,
    "category"   TEXT NOT NULL,
    "discord_dm" BOOLEAN NOT NULL DEFAULT TRUE,
    "email"      BOOLEAN NOT NULL DEFAULT FALSE,
    "in_app"     BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY ("user_id", "category")
);
-- +goose StatementEnd

-- UserGuilds
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS user_guilds(
	"user_id" int8 NOT NULL,
	"guild_id" int8 NOT NULL,
	"name" varchar(100) NOT NULL,
	"owner" bool NOT NULL,
	"permissions" int8 NOT NULL,
	"icon" varchar(34),
	FOREIGN KEY ("user_id") REFERENCES dashboard_users("user_id") ON DELETE CASCADE,
	PRIMARY KEY("user_id", "guild_id")
);
-- +goose StatementEnd

-- VoteCredits
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS vote_credits
(
    user_id int8 NOT NULL,
    credits int4 NOT NULL DEFAULT 0,
    PRIMARY KEY (user_id)
);
-- +goose StatementEnd

-- Votes
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS votes(
	"user_id" int8 NOT NULL UNIQUE,
	"vote_time" timestamp NOT NULL,
	PRIMARY KEY("user_id")
);
-- +goose StatementEnd

-- Webhooks
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS webhooks(
	"guild_id" int8 NOT NULL,
	"ticket_id" int4 NOT NULL,
	"webhook_id" int8 NOT NULL UNIQUE,
	"webhook_token" varchar(100) NOT NULL,
	FOREIGN KEY("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
	PRIMARY KEY("guild_id", "ticket_id")
);
-- +goose StatementEnd

-- Whitelabel
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS whitelabel(
	"user_id" int8 UNIQUE NOT NULL,
	"bot_id" int8 UNIQUE NOT NULL,
	"public_key" CHAR(64) NOT NULL,
	"token" VARCHAR(84) UNIQUE,
	"token_ciphertext" BYTEA,
	"token_key_version" SMALLINT,
	PRIMARY KEY("user_id")
);
ALTER TABLE whitelabel ADD COLUMN IF NOT EXISTS "token_ciphertext" BYTEA;
ALTER TABLE whitelabel ADD COLUMN IF NOT EXISTS "token_key_version" SMALLINT;
ALTER TABLE whitelabel ALTER COLUMN "token" DROP NOT NULL;
CREATE INDEX IF NOT EXISTS whitelabel_bot_id ON whitelabel("bot_id");
-- +goose StatementEnd

-- WhitelabelErrors
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS whitelabel_errors(
	"error_id" serial,
	"user_id" int8 NOT NULL,
	"error" varchar(255) NOT NULL,
	"error_time" timestamptz NOT NULL,
	PRIMARY KEY("error_id")
);
-- +goose StatementEnd

-- WhitelabelGuilds
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS whitelabel_guilds(
	"bot_id" int8 NOT NULL,
	"guild_id" int8 NOT NULL,
	FOREIGN KEY("bot_id") REFERENCES whitelabel("bot_id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("bot_id", "guild_id")
);
-- +goose StatementEnd

-- WhitelabelStatuses
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS whitelabel_statuses(
	"bot_id" int8 UNIQUE NOT NULL,
	"status" varchar(255) NOT NULL,
	"status_type" int2 NOT NULL DEFAULT 2,
	FOREIGN KEY("bot_id") REFERENCES whitelabel("bot_id") ON DELETE CASCADE ON UPDATE CASCADE,
	PRIMARY KEY("bot_id")
);
-- +goose StatementEnd

-- WhitelabelUsers
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS whitelabel_users(
	"user_id" int8 NOT NULL UNIQUE,
	"expiry" timestamp NOT NULL,
	PRIMARY KEY("user_id")
);
-- +goose StatementEnd

-- AuditLog
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS audit_logs (
	"id"            BIGSERIAL       PRIMARY KEY,
	"category"      INT2            NOT NULL,
	"guild_id"      INT8            DEFAULT NULL,
	"user_id"       INT8            NOT NULL,
	"action_type"   INT2            NOT NULL,
	"resource_type" INT2            NOT NULL,
	"resource_id"   TEXT            DEFAULT NULL,
	"old_data"      JSONB           DEFAULT NULL,
	"new_data"      JSONB           DEFAULT NULL,
	"metadata"      JSONB           DEFAULT NULL,
	"created_at"    TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);
ALTER TABLE audit_logs ADD COLUMN IF NOT EXISTS "category" INT2;
CREATE INDEX IF NOT EXISTS audit_logs_category_created_at_idx ON audit_logs("category", "created_at" DESC);
CREATE INDEX IF NOT EXISTS audit_logs_guild_id_created_at_idx ON audit_logs("guild_id", "created_at" DESC);
CREATE INDEX IF NOT EXISTS audit_logs_user_id_idx ON audit_logs("user_id");
CREATE INDEX IF NOT EXISTS audit_logs_action_type_idx ON audit_logs("action_type");
CREATE INDEX IF NOT EXISTS audit_logs_resource_type_idx ON audit_logs("resource_type");
CREATE INDEX IF NOT EXISTS audit_logs_created_at_idx ON audit_logs("created_at" DESC);
-- +goose StatementEnd

-- AdminAnalytics
-- +goose StatementBegin
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_usage AS
SELECT
    COUNT(*) FILTER (WHERE open_time > NOW() - INTERVAL '1 day') AS tickets_created_today,
    COUNT(DISTINCT guild_id) FILTER (WHERE open_time > NOW() - INTERVAL '1 day') AS active_guilds_daily,
    COUNT(DISTINCT guild_id) FILTER (WHERE open_time > NOW() - INTERVAL '7 days') AS active_guilds_weekly,
    COUNT(DISTINCT guild_id) FILTER (WHERE open_time > NOW() - INTERVAL '30 days') AS active_guilds_monthly,
    COUNT(DISTINCT guild_id) AS total_guilds
FROM tickets;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_tickets_per_day AS
SELECT date_trunc('day', open_time AT TIME ZONE 'UTC')::date AS date, COUNT(*)::int AS count
FROM tickets
WHERE open_time > NOW() - INTERVAL '90 days'
GROUP BY 1
ORDER BY 1;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_feature_adoption AS
SELECT 'Panels' AS feature, COUNT(DISTINCT guild_id)::int AS guild_count FROM panels
UNION ALL SELECT 'Multipanels', COUNT(DISTINCT guild_id)::int FROM multi_panels
UNION ALL SELECT 'Forms', COUNT(DISTINCT guild_id)::int FROM forms
UNION ALL SELECT 'Teams', COUNT(DISTINCT guild_id)::int FROM support_team
UNION ALL SELECT 'Labels', COUNT(DISTINCT guild_id)::int FROM ticket_labels
UNION ALL SELECT 'Feedback', COUNT(DISTINCT guild_id)::int FROM service_ratings
UNION ALL SELECT 'Integrations', COUNT(DISTINCT guild_id)::int FROM custom_integration_guilds
UNION ALL SELECT 'Close Reasons', COUNT(DISTINCT guild_id)::int FROM close_reason WHERE close_reason IS NOT NULL;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_retention AS
WITH active AS (
    SELECT DISTINCT guild_id FROM tickets WHERE open_time > NOW() - INTERVAL '30 days'
), previously_active AS (
    SELECT DISTINCT guild_id FROM tickets
    WHERE open_time > NOW() - INTERVAL '60 days' AND open_time <= NOW() - INTERVAL '30 days'
), churned AS (
    SELECT pa.guild_id, (SELECT MAX(open_time) FROM tickets t WHERE t.guild_id = pa.guild_id) AS last_ticket_time
    FROM previously_active pa
    WHERE NOT EXISTS (SELECT 1 FROM active a WHERE a.guild_id = pa.guild_id)
)
SELECT
    (SELECT COUNT(*) FROM active) AS active_guilds_30d,
    (SELECT COUNT(*) FROM churned) AS churned_guilds_30d,
    COALESCE(json_agg(json_build_object('guild_id', c.guild_id, 'last_ticket_time', c.last_ticket_time) ORDER BY c.last_ticket_time DESC) FILTER (WHERE c.guild_id IS NOT NULL), '[]'::json) AS recently_churned
FROM (SELECT * FROM churned ORDER BY last_ticket_time DESC LIMIT 50) c;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_config_patterns AS
SELECT setting, value, count FROM (
    SELECT 'Feedback Enabled' AS setting, 'Yes' AS value, COUNT(DISTINCT guild_id)::int AS count FROM service_ratings
    UNION ALL
    SELECT 'Panels per Guild', panel_bucket, COUNT(*)::int FROM (
        SELECT CASE
            WHEN cnt = 1 THEN '1'
            WHEN cnt <= 3 THEN '2-3'
            WHEN cnt <= 5 THEN '4-5'
            WHEN cnt <= 10 THEN '6-10'
            ELSE '11+'
        END AS panel_bucket
        FROM (SELECT guild_id, COUNT(*)::int AS cnt FROM panels GROUP BY guild_id) sub
    ) bucketed GROUP BY panel_bucket
) combined;

CREATE UNIQUE INDEX IF NOT EXISTS mv_admin_tickets_per_day_date ON mv_admin_tickets_per_day(date);
CREATE UNIQUE INDEX IF NOT EXISTS mv_admin_feature_adoption_feature ON mv_admin_feature_adoption(feature);
CREATE UNIQUE INDEX IF NOT EXISTS mv_admin_config_patterns_idx ON mv_admin_config_patterns(setting, value);
-- +goose StatementEnd

-- Entitlements
-- +goose StatementBegin
-- The original Schema() created this type unguarded, so it failed on any
-- database that already had it.
DO $$
BEGIN
    CREATE TYPE premium_source AS ENUM ('discord', 'patreon', 'voting', 'key');
EXCEPTION
    WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS entitlements
(
    id         UUID DEFAULT gen_random_uuid(),
    guild_id   int8 DEFAULT NULL,
    user_id    int8,
    sku_id     UUID           NOT NULL,
    source     premium_source NOT NULL,
    expires_at timestamptz,
    PRIMARY KEY (id),
    UNIQUE NULLS NOT DISTINCT (guild_id, user_id, sku_id, source),
    FOREIGN KEY (sku_id) REFERENCES skus (id)
);
-- +goose StatementEnd

-- DiscordEntitlements
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS discord_entitlements (
    discord_id int8 NOT NULL,
    entitlement_id UUID NOT NULL,
    PRIMARY KEY (discord_id),
    FOREIGN KEY (entitlement_id) REFERENCES entitlements(id) ON DELETE CASCADE
);
-- +goose StatementEnd

-- LegacyPremiumEntitlementGuilds
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS legacy_premium_entitlement_guilds (
    user_id BIGINT NOT NULL,
    guild_id BIGINT NOT NULL,
    entitlement_id UUID NOT NULL UNIQUE,
    PRIMARY KEY (user_id, guild_id),
    FOREIGN KEY (user_id) REFERENCES legacy_premium_entitlements (user_id),
    FOREIGN KEY (entitlement_id) REFERENCES entitlements (id)
);
-- +goose StatementEnd

-- PatreonEntitlements
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS patreon_entitlements (
    "entitlement_id" UUID NOT NULL,
    "user_id" int8 NOT NULL,
    PRIMARY KEY ("entitlement_id"),
    UNIQUE ("entitlement_id", "user_id"), -- For use in ON CONFLICT
    UNIQUE ("user_id"),
    FOREIGN KEY ("user_id") REFERENCES legacy_premium_entitlements ("user_id"),
    FOREIGN KEY ("entitlement_id") REFERENCES entitlements ("id")
);
-- +goose StatementEnd

-- PolarEntitlements
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS polar_entitlements (
    "polar_subscription_id" TEXT NOT NULL,
    "entitlement_id" UUID NOT NULL,
    "user_id" INT8 NOT NULL,
    "polar_product_id" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'active',
    PRIMARY KEY ("polar_subscription_id"),
    FOREIGN KEY ("entitlement_id") REFERENCES entitlements ("id") ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS polar_entitlements_user_id_idx ON polar_entitlements("user_id");
CREATE INDEX IF NOT EXISTS polar_entitlements_entitlement_id_idx ON polar_entitlements("entitlement_id");
-- +goose StatementEnd

-- AffiliateCodes
-- +goose StatementBegin
DO $$ BEGIN
    ALTER TYPE premium_source ADD VALUE IF NOT EXISTS 'affiliate';
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS affiliate_codes (
    "id"                     UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "user_id"                INT8 NOT NULL UNIQUE,
    "code"                   TEXT NOT NULL UNIQUE,
    "polar_discount_id"      TEXT,
    "status"                 TEXT NOT NULL DEFAULT 'pending',
    "discount_basis_points"  INT NOT NULL DEFAULT 500,
    "credit_percentage"      INT,
    "created_at"             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "approved_at"            TIMESTAMPTZ,
    "approved_by"            INT8,
    "revoked_at"             TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_affiliate_codes_user_id ON affiliate_codes("user_id");
CREATE INDEX IF NOT EXISTS idx_affiliate_codes_status ON affiliate_codes("status");
-- +goose StatementEnd

-- AffiliateReferrals
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS affiliate_referrals (
    "id"                     UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "affiliate_code_id"      UUID NOT NULL REFERENCES affiliate_codes("id"),
    "affiliate_user_id"      INT8 NOT NULL,
    "referred_user_id"       INT8 NOT NULL,
    "polar_subscription_id"  TEXT NOT NULL UNIQUE,
    "referred_tier"          TEXT NOT NULL,
    "referred_sku_id"        UUID NOT NULL,
    "purchased_days"         INT NOT NULL,
    "credit_days"            INT NOT NULL,
    "status"                 TEXT NOT NULL DEFAULT 'pending',
    "created_at"             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "redeemable_at"          TIMESTAMPTZ NOT NULL,
    "redeemed_at"            TIMESTAMPTZ,
    "entitlement_id"         UUID,
    "voided_at"              TIMESTAMPTZ,
    "voided_reason"          TEXT
);

CREATE INDEX IF NOT EXISTS idx_affiliate_referrals_affiliate_user_id ON affiliate_referrals("affiliate_user_id");
CREATE INDEX IF NOT EXISTS idx_affiliate_referrals_status ON affiliate_referrals("status");
CREATE INDEX IF NOT EXISTS idx_affiliate_referrals_redeemable_at ON affiliate_referrals("redeemable_at");
-- +goose StatementEnd

-- +goose Down
-- The baseline is never rolled back: doing so would drop every table.
-- +goose StatementBegin
DO $$
BEGIN
    RAISE EXCEPTION 'the baseline migration cannot be rolled back';
END $$;
-- +goose StatementEnd
