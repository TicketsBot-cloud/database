package database

import (
	"context"
	"time"

	"github.com/jackc/pgx/v4"
	"github.com/jackc/pgx/v4/pgxpool"
)

const defaultTransactionTimeout = time.Second * 3

type Database struct {
	pool                           *pgxpool.Pool
	AffiliateCodes                 *AffiliateCodes
	AffiliateReferrals             *AffiliateReferrals
	ActiveLanguage                 *ActiveLanguage
	AuditLog                       *AuditLogTable
	ArchiveMessages                *ArchiveMessages
	AutoCloseExclude               *AutoCloseExclude
	Blacklist                      *Blacklist
	BotStaff                       *BotStaff
	CategoryUpdateQueue            *CategoryUpdateQueue
	ChannelCategory                *ChannelCategory
	ClaimSettings                  *ClaimSettingsTable
	CloseReason                    *CloseMetadataTable
	CloseRequest                   *CloseRequestTable
	CustomIntegrations             *CustomIntegrationTable
	CustomIntegrationGuilds        *CustomIntegrationGuildsTable
	CustomIntegrationHeaders       *CustomIntegrationHeadersTable
	CustomIntegrationPlaceholders  *CustomIntegrationPlaceholdersTable
	CustomIntegrationSecretValues  *CustomIntegrationSecretValuesTable
	CustomIntegrationSecrets       *CustomIntegrationSecretsTable
	CustomColours                  *CustomColours
	DashboardOnboarding            *DashboardOnboardingTable
	DashboardUsers                 *DashboardUsersTable
	ArchiveDmMessages              *ArchiveDmMessages
	DiscordEntitlements            *DiscordEntitlements
	DiscordStoreSkus               *DiscordStoreSkus
	EmailVerificationCodes         *EmailVerificationCodes
	EmbedFields                    *EmbedFieldsTable
	Embeds                         *EmbedsTable
	Entitlements                   *Entitlements
	ExitSurveyResponses            *ExitSurveyResponses
	Experiment                     *ExperimentTable
	ExperimentExposures            *ExperimentExposuresTable
	FirstResponseTime              *FirstResponseTime
	FormInput                      *FormInputTable
	FormInputOption                *FormInputOptionTable
	Forms                          *FormsTable
	FormInputApiConfig             *FormInputApiConfigTable
	FormInputApiHeaders            *FormInputApiHeaderTable
	GalleryListings                *GalleryListingsTable
	GalleryListingTags             *GalleryListingTagsTable
	GdprLogs                       *GDPRLogsTable
	GlobalBlacklist                *GlobalBlacklist
	GuildLeaveTime                 *GuildLeaveTime
	GuildMetadata                  *GuildMetadataTable
	KBArticles                     *KBArticlesTable
	KBArticleFeedback              *KBArticleFeedbackTable
	KBCategories                   *KBCategoriesTable
	KBSettings                     *KBSettingsTable
	LegacyPremiumEntitlementGuilds *LegacyPremiumEntitlementGuilds
	LegacyPremiumEntitlements      *LegacyPremiumEntitlements
	MultiPanels                    *MultiPanelTable
	MultiPanelTargets              *MultiPanelTargets
	MultiServerSkus                *MultiServerSkus
	Notifications                  *NotificationsTable
	NotificationPreferences        *NotificationPreferencesTable
	OnCall                         *OnCall
	Panel                          *PanelTable
	PanelAccessControlRules        *PanelAccessControlRules
	PanelKBCategories              *PanelKBCategoriesTable
	PanelRoleMentions              *PanelRoleMentions
	PanelSupportHours              *PanelSupportHoursTable
	PanelSupportHoursSettings      *PanelSupportHoursSettingsTable
	PanelTeams                     *PanelTeamsTable
	PanelTicketPermissions         *PanelTicketPermissionsTable
	PanelAutoClose                 *PanelAutoCloseTable
	PanelCloseReasons              *PanelCloseReasonsTable
	PanelUserMention               *PanelUserMention
	PanelHereMention               *PanelHereMention
	Participants                   *ParticipantTable
	PatreonEntitlements            *PatreonEntitlements
	PolarEntitlements              *PolarEntitlements
	PolarProducts                  *PolarProducts
	Permissions                    *Permissions
	PremiumGuilds                  *PremiumGuilds
	PremiumKeys                    *PremiumKeys
	RoleBlacklist                  *RoleBlacklist
	RolePermissions                *RolePermissions
	ServerBlacklist                *ServerBlacklist
	ServiceRatings                 *ServiceRatings
	Settings                       *SettingsTable
	Skus                           *Skus
	StaffOverride                  *StaffOverride
	SubmissionBlacklist            *SubmissionBlacklist
	SubscriptionSkus               *SubscriptionSkus
	SupportTeam                    *SupportTeamTable
	SupportTeamMembers             *SupportTeamMembersTable
	SupportTeamPermissions         *SupportTeamPermissionsTable
	SupportTeamRoles               *SupportTeamRolesTable
	Tag                            *TagsTable
	TicketClaims                   *TicketClaims
	TicketLastMessage              *TicketLastMessageTable
	TicketMembers                  *TicketMembers
	Tickets                        *TicketTable
	UsedKeys                       *UsedKeys
	UserEmails                     *UserEmails
	UserGuilds                     *UserGuildsTable
	VoteCredits                    *VoteCredits
	Votes                          *Votes
	Webhooks                       *WebhookTable
	TicketLabels                   *TicketLabelsTable
	TicketLabelAssignments         *TicketLabelAssignmentsTable
	TicketMessageCounts            *TicketMessageCounts
	AdminAnalytics                 *AdminAnalyticsTable
	Whitelabel                     *WhitelabelBotTable
	WhitelabelErrors               *WhitelabelErrors
	WhitelabelGuilds               *WhitelabelGuilds
	WhitelabelStatuses             *WhitelabelStatuses
	WhitelabelUsers                *WhitelabelUsers
}

func NewDatabase(pool *pgxpool.Pool) *Database {
	db := &Database{
		pool:                           pool,
		AffiliateCodes:                 newAffiliateCodes(pool),
		AffiliateReferrals:             newAffiliateReferrals(pool),
		ActiveLanguage:                 newActiveLanguage(pool),
		AuditLog:                       newAuditLogTable(pool),
		ArchiveMessages:                newArchiveMessages(pool),
		AutoCloseExclude:               newAutoCloseExclude(pool),
		Blacklist:                      newBlacklist(pool),
		BotStaff:                       newBotStaff(pool),
		CategoryUpdateQueue:            newCategoryUpdateQueueTable(pool),
		ChannelCategory:                newChannelCategory(pool),
		ClaimSettings:                  newClaimSettingsTable(pool),
		CloseReason:                    newCloseReasonTable(pool),
		CloseRequest:                   newCloseRequestTable(pool),
		CustomIntegrations:             newCustomIntegrationTable(pool),
		CustomIntegrationGuilds:        newCustomIntegrationGuildsTable(pool),
		CustomIntegrationHeaders:       newCustomIntegrationHeadersTable(pool),
		CustomIntegrationPlaceholders:  newCustomIntegrationPlaceholdersTable(pool),
		CustomIntegrationSecretValues:  newCustomIntegrationSecretValuesTable(pool),
		CustomIntegrationSecrets:       newCustomIntegrationSecretsTable(pool),
		CustomColours:                  newCustomColours(pool),
		DashboardOnboarding:            newDashboardOnboardingTable(pool),
		DashboardUsers:                 newDashboardUsersTable(pool),
		ArchiveDmMessages:              newArchiveDmMessages(pool),
		DiscordEntitlements:            newDiscordEntitlementsTable(pool),
		DiscordStoreSkus:               newDiscordStoreSkusTable(pool),
		EmailVerificationCodes:         newEmailVerificationCodes(pool),
		EmbedFields:                    newEmbedFieldsTable(pool),
		Embeds:                         newEmbedsTable(pool),
		Entitlements:                   newEntitlementsTable(pool),
		ExitSurveyResponses:            newExitSurveyResponses(pool),
		Experiment:                     newExperimentTable(pool),
		ExperimentExposures:            newExperimentExposuresTable(pool),
		FirstResponseTime:              newFirstResponseTime(pool),
		FormInput:                      newFormInputTable(pool),
		Forms:                          newFormsTable(pool),
		FormInputApiConfig:             newFormInputApiConfigTable(pool),
		FormInputApiHeaders:            newFormInputApiHeaderTable(pool),
		FormInputOption:                newFormInputOptionTable(pool),
		GalleryListings:                newGalleryListingsTable(pool),
		GalleryListingTags:             newGalleryListingTagsTable(pool),
		GdprLogs:                       newGDPRLogs(pool),
		GlobalBlacklist:                newGlobalBlacklist(pool),
		GuildLeaveTime:                 newGuildLeaveTime(pool),
		GuildMetadata:                  newGuildMetadataTable(pool),
		KBArticles:                     newKBArticles(pool),
		KBArticleFeedback:              newKBArticleFeedback(pool),
		KBCategories:                   newKBCategories(pool),
		KBSettings:                     newKBSettings(pool),
		LegacyPremiumEntitlementGuilds: newLegacyPremiumEntitlementGuildsTable(pool),
		LegacyPremiumEntitlements:      newLegacyPremiumEntitlement(pool),
		MultiPanels:                    newMultiMultiPanelTable(pool),
		MultiPanelTargets:              newMultiPanelTargets(pool),
		MultiServerSkus:                newMultiServerSkusTable(pool),
		Notifications:                  newNotificationsTable(pool),
		NotificationPreferences:        newNotificationPreferencesTable(pool),
		OnCall:                         newOnCall(pool),
		Panel:                          newPanelTable(pool),
		PanelAccessControlRules:        newPanelAccessControlRules(pool),
		PanelKBCategories:              newPanelKBCategories(pool),
		PanelRoleMentions:              newPanelRoleMentions(pool),
		PanelSupportHours:              newPanelSupportHoursTable(pool),
		PanelSupportHoursSettings:      newPanelSupportHoursSettingsTable(pool),
		PanelTeams:                     newPanelTeamsTable(pool),
		PanelTicketPermissions:         newPanelTicketPermissionsTable(pool),
		PanelAutoClose:                 newPanelAutoCloseTable(pool),
		PanelCloseReasons:              newPanelCloseReasonsTable(pool),
		PanelUserMention:               newPanelUserMention(pool),
		PanelHereMention:               newPanelHereMention(pool),
		Participants:                   newParticipantTable(pool),
		PatreonEntitlements:            newPatreonEntitlements(pool),
		PolarEntitlements:              newPolarEntitlements(pool),
		PolarProducts:                  newPolarProducts(pool),
		Permissions:                    newPermissions(pool),
		PremiumGuilds:                  newPremiumGuilds(pool),
		PremiumKeys:                    newPremiumKeys(pool),
		RoleBlacklist:                  newRoleBlacklist(pool),
		RolePermissions:                newRolePermissions(pool),
		ServerBlacklist:                newServerBlacklist(pool),
		ServiceRatings:                 newServiceRatings(pool),
		Settings:                       newSettingsTable(pool),
		Skus:                           newSkusTable(pool),
		StaffOverride:                  newStaffOverride(pool),
		SubmissionBlacklist:            newSubmissionBlacklist(pool),
		SubscriptionSkus:               newSubscriptionSkusTable(pool),
		SupportTeam:                    newSupportTeamTable(pool),
		SupportTeamMembers:             newSupportTeamMembersTable(pool),
		SupportTeamPermissions:         newSupportTeamPermissionsTable(pool),
		SupportTeamRoles:               newSupportTeamRolesTable(pool),
		Tag:                            newTag(pool),
		TicketClaims:                   newTicketClaims(pool),
		TicketLastMessage:              newTicketLastMessageTable(pool),
		TicketMembers:                  newTicketMembers(pool),
		Tickets:                        newTicketTable(pool),
		UsedKeys:                       newUsedKeys(pool),
		UserEmails:                     newUserEmails(pool),
		UserGuilds:                     newUserGuildsTable(pool),
		VoteCredits:                    newVoteCreditsTable(pool),
		Votes:                          newVotes(pool),
		Webhooks:                       newWebhookTable(pool),
		TicketLabels:                   newTicketLabelsTable(pool),
		TicketLabelAssignments:         newTicketLabelAssignmentsTable(pool),
		TicketMessageCounts:            newTicketMessageCounts(pool),
		AdminAnalytics:                 newAdminAnalyticsTable(pool),
		Whitelabel:                     newWhitelabelBotTable(pool),
		WhitelabelErrors:               newWhitelabelErrors(pool),
		WhitelabelGuilds:               newWhitelabelGuilds(pool),
		WhitelabelStatuses:             newWhitelabelStatuses(pool),
		WhitelabelUsers:                newWhitelabelUsers(pool),
	}

	return db
}

func (d *Database) BeginTx(ctx context.Context) (pgx.Tx, error) {
	return d.pool.Begin(ctx)
}

func (d *Database) WithTx(ctx context.Context, f func(tx pgx.Tx) error) error {
	tx, err := d.pool.Begin(ctx)
	if err != nil {
		return err
	}

	defer func() {
		ctx, cancel := context.WithTimeout(context.Background(), defaultTransactionTimeout)
		defer cancel()

		tx.Rollback(ctx)
	}()

	if err := f(tx); err != nil {
		return err
	}

	return tx.Commit(ctx)
}
