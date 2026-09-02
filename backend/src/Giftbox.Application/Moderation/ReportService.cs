using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Logging;

namespace Giftbox.Application.Moderation;

/// <summary>
/// Reporting and the automatic response to it.
/// </summary>
/// <remarks>
/// A report always succeeds from the reporter's side, even when it is their
/// second on the same content. Telling someone "you already reported this" is
/// noise: they wanted the thing gone, and it is already flagged.
/// </remarks>
public sealed class ReportService(
    IReportRepository reports,
    IGiftboxRepository giftboxes,
    IPostRepository posts,
    IUserRepository users,
    IMessageRepository messages,
    IUnitOfWork unitOfWork,
    ILogger<ReportService> logger)
{
    public async Task<ReportResponse> SubmitAsync(
        Guid reporterId,
        SubmitReportRequest request,
        CancellationToken ct)
    {
        var targetType = ParseEnum<ReportTargetType>(
            request.TargetType,
            ErrorCodes.ReportTargetInvalid);

        var reason = ParseEnum<ReportReason>(
            request.Reason,
            ErrorCodes.ReportReasonInvalid);

        if (!Guid.TryParse(request.TargetId, out var targetId))
        {
            throw AppException.BadRequest(ErrorCodes.ReportTargetInvalid);
        }

        var note = request.Note?.Trim();
        if (note is { Length: > Report.MaxNoteLength })
        {
            throw AppException.BadRequest(ErrorCodes.ReportNoteTooLong);
        }

        var ownerId = await OwnerOfAsync(targetType, targetId, ct);
        if (ownerId == reporterId)
        {
            throw AppException.BadRequest(ErrorCodes.ReportSelf);
        }

        var existing = await reports.FindAsync(reporterId, targetType, targetId, ct);
        if (existing is not null)
        {
            return Map(existing);
        }

        var report = new Report
        {
            ReporterId = reporterId,
            TargetType = targetType,
            TargetId = targetId,
            TargetOwnerId = ownerId,
            Reason = reason,
            Note = string.IsNullOrEmpty(note) ? null : note,
            // The words as they read right now. The live row can be deleted
            // or edited before anyone reviews this; the copy cannot.
            ContentSnapshot = await SnapshotOfAsync(targetType, targetId, ct),
        };

        await reports.AddAsync(report, ct);
        await unitOfWork.SaveChangesAsync(ct);

        await ApplyThresholdAsync(targetType, targetId, ct);

        logger.LogInformation(
            "Report {ReportId} filed against {TargetType} {TargetId} for {Reason}",
            report.Id,
            targetType,
            targetId,
            reason);

        return Map(report);
    }

    /// <summary>
    /// Takes content down once enough separate people have flagged it.
    /// </summary>
    /// <remarks>
    /// Automatic, because the stores expect objectionable content to stop
    /// being served in hours rather than whenever someone reads a queue. A
    /// human still reviews it afterwards, and a takedown is reversible — the
    /// content is hidden, never deleted.
    /// </remarks>
    private async Task ApplyThresholdAsync(
        ReportTargetType targetType,
        Guid targetId,
        CancellationToken ct)
    {
        // Accounts and messages are not taken down by a count: suspending a
        // person, or reaching into a private thread, is a decision a human
        // makes. Published photos are the case where waiting for that human
        // is the thing that does the harm.
        if (targetType is not (ReportTargetType.Giftbox or ReportTargetType.Post))
        {
            return;
        }

        var count = await reports.CountAsync(targetType, targetId, ct);
        if (count < Report.AutoTakedownThreshold) return;

        if (targetType == ReportTargetType.Post)
        {
            var post = await posts.FindAsync(targetId, Guid.Empty, ct);
            if (post is null || post.Post.Status != PostStatus.Active) return;

            await posts.SetStatusAsync(targetId, PostStatus.Hidden, ct);

            logger.LogWarning(
                "Post {PostId} hidden automatically after {Count} reports",
                targetId,
                count);
            return;
        }

        var giftbox = await giftboxes.FindAsync(targetId, ct);
        if (giftbox is null || giftbox.Status != GiftboxStatus.Active) return;

        giftbox.Status = GiftboxStatus.Hidden;
        await unitOfWork.SaveChangesAsync(ct);

        logger.LogWarning(
            "Giftbox {GiftboxId} hidden automatically after {Count} reports",
            targetId,
            count);
    }

    /// <summary>Content the caller has reported, so it can be hidden from them.</summary>
    public Task<IReadOnlyList<Guid>> ReportedPostIdsAsync(
        Guid reporterId,
        CancellationToken ct) =>
        reports.TargetIdsAsync(reporterId, ReportTargetType.Post, ct);

    /// <summary>Content the caller has reported, so it can be hidden from them.</summary>
    public Task<IReadOnlyList<Guid>> ReportedGiftboxIdsAsync(
        Guid reporterId,
        CancellationToken ct) =>
        reports.TargetIdsAsync(reporterId, ReportTargetType.Giftbox, ct);

    private async Task<Guid?> OwnerOfAsync(
        ReportTargetType targetType,
        Guid targetId,
        CancellationToken ct)
    {
        switch (targetType)
        {
            case ReportTargetType.Giftbox:
                var giftbox = await giftboxes.FindAsync(targetId, ct)
                    ?? throw AppException.NotFound(ErrorCodes.GiftboxNotFound);
                return giftbox.CreatorId;

            case ReportTargetType.User:
                var user = await users.FindByIdAsync(targetId, ct)
                    ?? throw AppException.NotFound(ErrorCodes.UserNotFound);
                return user.Id;

            case ReportTargetType.Message:
                var message = await messages.FindAsync(targetId, ct)
                    ?? throw AppException.NotFound(ErrorCodes.ConversationNotFound);
                return message.SenderId;

            case ReportTargetType.Post:
                var post = await posts.FindAsync(targetId, Guid.Empty, ct)
                    ?? throw AppException.NotFound(ErrorCodes.PostNotFound);
                return post.Post.AuthorId;

            default:
                throw AppException.BadRequest(ErrorCodes.ReportTargetInvalid);
        }
    }

    /// <summary>The reported text, at report time. Photos are not copied —
    /// media rows survive takedowns, only text is rewritten in place.</summary>
    private async Task<string?> SnapshotOfAsync(
        ReportTargetType targetType,
        Guid targetId,
        CancellationToken ct)
    {
        var text = targetType switch
        {
            ReportTargetType.Message =>
                (await messages.FindAsync(targetId, ct))?.Text,
            ReportTargetType.Giftbox =>
                (await giftboxes.FindAsync(targetId, ct))?.Caption,
            ReportTargetType.Post =>
                (await posts.FindAsync(targetId, Guid.Empty, ct))?.Post.Caption,
            _ => null,
        };

        if (string.IsNullOrWhiteSpace(text)) return null;
        return text.Length <= Report.MaxSnapshotLength
            ? text
            : text[..Report.MaxSnapshotLength];
    }

    private static TEnum ParseEnum<TEnum>(string? value, string errorCode)
        where TEnum : struct
    {
        // The wire spells compound names SELF_HARM; the enum spells them
        // SelfHarm.
        var name = (value ?? string.Empty).Replace("_", string.Empty);
        if (!Enum.TryParse<TEnum>(name, ignoreCase: true, out var parsed))
        {
            throw AppException.BadRequest(errorCode);
        }
        return parsed;
    }

    private static ReportResponse Map(Report report) => new(
        report.Id.ToString(),
        report.TargetType.ToString().ToUpperInvariant(),
        report.TargetId.ToString(),
        report.Status.ToString().ToUpperInvariant(),
        report.CreatedAt);
}
