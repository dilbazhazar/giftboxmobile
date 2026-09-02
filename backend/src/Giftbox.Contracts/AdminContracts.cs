namespace Giftbox.Contracts;

/// <summary>The management panel's wire shapes. A different audience — the
/// panel's token cannot call the app and the app's cannot call the panel.</summary>
public record AdminLoginRequest(string Username, string Password);

public record AdminLoginResponse(
    string AccessToken,
    int ExpiresInSeconds,
    string Username);

public record AdminStatsResponse(
    int TotalUsers,
    int ActiveToday,
    int BannedUsers,
    int LiveGiftboxes,
    int OpenReports,
    int PremiumUsers);

public record AdminUserResponse(
    string Id,
    string Username,
    string DisplayName,
    string? Email,
    string? PhoneNumber,
    MediaResponse? Avatar,
    string Status,
    string? BanReason,
    DateTimeOffset? BannedAt,
    string? Gender,
    string? BirthDate,
    int GiftCoins,
    bool IsPremium,
    DateTimeOffset CreatedAt,
    bool IsDeleted);

public record AdminUserListResponse(
    List<AdminUserResponse> Users,
    int Total,
    int Page,
    int PageSize);

public record AdminBanRequest(string Reason);

public record AdminGiftboxRow(
    string Id,
    string Caption,
    string? City,
    string Status,
    string CreatorUsername,
    string CreatorId,
    int Views,
    DateTimeOffset CreatedAt,
    DateTimeOffset ExpiresAt,
    string? PhotoUrl);

public record AdminGiftboxListResponse(
    List<AdminGiftboxRow> Giftboxes,
    int Total,
    int Page,
    int PageSize);

public record AdminRemoveRequest(string? Reason);

public record AdminReportRow(
    string Id,
    string TargetType,
    string TargetId,
    string Reason,
    string? Note,
    string Status,
    string ReporterUsername,
    string? TargetOwnerUsername,
    string? TargetOwnerId,
    DateTimeOffset CreatedAt);

public record AdminReportListResponse(
    List<AdminReportRow> Reports,
    int Total,
    int Page,
    int PageSize);

public record AdminResolveReportRequest(bool ActionTaken, string? ResolutionNote);

// ------------------------------------------------------------------- v2 ---

/// <summary>A user with the counters the detail page opens on.</summary>
public record AdminUserDetailResponse(
    AdminUserResponse User,
    string Provider,
    int GiftboxCount,
    int PostCount,
    int FriendCount,
    int TimesReported);

public record AdminConversationRow(
    string Id,
    string OtherUserId,
    string OtherUsername,
    string OtherDisplayName,
    MediaResponse? OtherAvatar,
    string State,
    string? LastMessageText,
    DateTimeOffset LastMessageAt,
    int MessageCount);

public record AdminConversationListResponse(
    List<AdminConversationRow> Conversations,
    int Total,
    int Page,
    int PageSize);

public record AdminMessageRow(
    string Id,
    string SenderId,
    string SenderUsername,
    string Kind,
    string? Text,
    MediaResponse? Media,
    bool IsDeleted,
    DateTimeOffset CreatedAt);

public record AdminMessagePageResponse(
    List<AdminMessageRow> Messages,
    string? NextCursor);

public record AdminPostRow(
    string Id,
    string? Caption,
    string Status,
    int LikeCount,
    DateTimeOffset CreatedAt,
    List<string> PhotoUrls);

public record AdminPostListResponse(
    List<AdminPostRow> Posts,
    int Total,
    int Page,
    int PageSize);

public record AdminGiftboxOpener(
    string UserId,
    string Username,
    string DisplayName,
    MediaResponse? Avatar,
    DateTimeOffset OpenedAt);

public record AdminGiftboxDetailResponse(
    AdminGiftboxRow Giftbox,
    double Latitude,
    double Longitude,
    string? CreatorGender,
    List<string> PhotoUrls,
    List<AdminGiftboxOpener> Openers);

/// <summary>The reported thing, resolved at read time — whichever of the
/// nullable slots matches the target type is filled.</summary>
public record AdminReportContent(
    bool TargetExists,
    AdminUserResponse? User,
    AdminGiftboxDetailResponse? Giftbox,
    AdminPostRow? Post,
    AdminMessageRow? Message,
    string? MessageConversationId,
    List<AdminMessageRow>? MessageContext);

public record AdminReportDetailResponse(
    AdminReportRow Report,
    string? ReporterId,
    string? ContentSnapshot,
    string? ResolutionNote,
    string? ResolvedByAdminUsername,
    DateTimeOffset? ResolvedAt,
    AdminReportContent Content);

public record AdminIdentityArchiveRow(
    string Id,
    string Username,
    string DisplayName,
    string Email,
    string? PhoneNumber,
    string Reason,
    DateTimeOffset CreatedAt);

public record AdminReferralSettingsResponse(
    int ReferrerReward,
    int InviteeReward,
    int MaxUses,
    DateTimeOffset UpdatedAt);

public record AdminReferralSettingsRequest(
    int ReferrerReward,
    int InviteeReward,
    int MaxUses);

public record AdminAnnouncementRequest(string Title, string Body);

public record AdminAnnouncementRow(
    string Id,
    string Title,
    string Body,
    string Status,
    string CreatedByUsername,
    DateTimeOffset CreatedAt,
    DateTimeOffset? FinishedAt,
    int SentCount,
    int FailedCount);

public record AdminAnnouncementListResponse(
    List<AdminAnnouncementRow> Announcements,
    int Total,
    int Page,
    int PageSize);

public record AdminAuditRow(
    string Id,
    string AdminUsername,
    string Action,
    string? TargetId,
    string? Detail,
    DateTimeOffset CreatedAt);

public record AdminAuditListResponse(
    List<AdminAuditRow> Actions,
    int Total,
    int Page,
    int PageSize);

public record AdminFriendRow(
    string UserId,
    string Username,
    string DisplayName,
    MediaResponse? Avatar,
    string Status,
    bool IsDeleted,
    DateTimeOffset Since);

public record AdminFriendListResponse(
    List<AdminFriendRow> Friends,
    int Total,
    int Page,
    int PageSize);
