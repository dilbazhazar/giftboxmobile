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

public record AdminResolveReportRequest(bool ActionTaken);
