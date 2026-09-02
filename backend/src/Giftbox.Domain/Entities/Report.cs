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

    /// <summary>
    /// Registered as one gender and plainly presenting as the other.
    /// </summary>
    /// <remarks>
    /// Discover shows people the other half of the map, so the answer given at
    /// registration decides who sees you. It cannot be edited, which removes
    /// the casual version of this, and leaves the deliberate one: somebody who
    /// answered wrongly on purpose to be surfaced to an audience that did not
    /// ask for them. That is what this reason is for, and it is the only lever
    /// the people on the receiving end have.
    /// </remarks>
    MisleadingGender,

    /// <summary>Someone else's work, posted as though it were theirs.</summary>
    /// <remarks>
    /// A reason in the app is the fast path, not the legal one: a rights
    /// holder who is not a user of the app has no way to tap it. The published
    /// notice-and-takedown contact is what covers that, and both stores expect
    /// one to exist.
    /// </remarks>
    Copyright,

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

    /// <summary>
    /// The reported text as it read at report time — a message's words, a
    /// caption. The live row can be deleted or edited between report and
    /// review; this copy is what makes the review possible anyway, and the
    /// decision defensible afterwards.
    /// </summary>
    public string? ContentSnapshot { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? ResolvedAt { get; set; }

    /// <summary>What the reviewer wrote when closing this — their own words,
    /// not the three-valued status.</summary>
    public string? ResolutionNote { get; set; }

    public Guid? ResolvedByAdminId { get; set; }

    public User? Reporter { get; set; }

    public const int MaxNoteLength = 500;
    public const int MaxSnapshotLength = 1000;
    public const int MaxResolutionNoteLength = 500;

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
