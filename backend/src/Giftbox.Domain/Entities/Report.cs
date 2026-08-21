namespace Giftbox.Domain.Entities;

public enum ReportTargetType { Giftbox, User, Message, Post }

public enum ReportReason
{
    Spam,
    Nudity,
    Harassment,
    Violence,
    Hate,
    SelfHarm,
    Illegal,
    Other
}

public enum ReportStatus
{
    /// <summary>Waiting to be looked at.</summary>
    Open,

    /// <summary>Taken down, by a moderator or by the threshold rule.</summary>
    ActionTaken,

    /// <summary>Looked at and found to be within the rules.</summary>
    Dismissed
}

/// <summary>
/// Someone flagging content.
/// </summary>
/// <remarks>
/// Both stores require a user-generated-content app to offer a way to report
/// objectionable material and to act on it. This is that record: one row per
/// reporter per target, so a person cannot inflate a count by tapping twice,
/// and the count is what the automatic takedown threshold reads.
/// <para>
/// <see cref="TargetOwnerId"/> is copied in rather than looked up later,
/// because moderation needs to act on the account even after the content it
/// was attached to is gone.
/// </para>
/// </remarks>
public class Report
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid ReporterId { get; set; }

    public ReportTargetType TargetType { get; set; }
    public Guid TargetId { get; set; }

    /// <summary>Whose content it was, captured at report time.</summary>
    public Guid? TargetOwnerId { get; set; }

    public ReportReason Reason { get; set; }

    /// <summary>What the reporter added in their own words.</summary>
    public string? Note { get; set; }

    public ReportStatus Status { get; set; } = ReportStatus.Open;

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? ResolvedAt { get; set; }

    public User? Reporter { get; set; }

    public const int MaxNoteLength = 500;

    /// <summary>
    /// How many separate people must report one piece of content before it
    /// comes down on its own.
    /// </summary>
    /// <remarks>
    /// Three rather than one: a single report is a claim, and letting one
    /// person delete another's content on their word alone is a harassment
    /// tool. Three independent strangers agreeing is worth acting on ahead of
    /// a human review, which still happens afterwards.
    /// </remarks>
    public const int AutoTakedownThreshold = 3;
}
