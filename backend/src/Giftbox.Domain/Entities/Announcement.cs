namespace Giftbox.Domain.Entities;

public enum AnnouncementStatus
{
    /// <summary>Written, not yet picked up by the worker.</summary>
    Pending,

    /// <summary>The worker is walking the device tokens.</summary>
    Sending,

    /// <summary>Every token was attempted; the counters are final.</summary>
    Done
}

/// <summary>
/// A message from the operator to every device.
/// </summary>
/// <remarks>
/// This row is both the record and the queue: the admin endpoint writes it as
/// <see cref="AnnouncementStatus.Pending"/> and returns immediately, and a
/// background worker later claims it and fans it out one FCM request per
/// device token — v1 of that API has no multicast, so a fan-out is exactly a
/// loop, and a loop over every device in the system does not belong inside an
/// HTTP request. Keeping the queue in the same row as the history means a
/// restart mid-send loses nothing: a row still marked Sending is picked up
/// again, and re-delivering a banner is a far smaller sin than never
/// delivering it.
/// </remarks>
public class Announcement
{
    public const int MaxTitleLength = 120;
    public const int MaxBodyLength = 500;

    public Guid Id { get; set; } = Guid.CreateVersion7();

    public string Title { get; set; } = string.Empty;
    public string Body { get; set; } = string.Empty;

    public AnnouncementStatus Status { get; set; } = AnnouncementStatus.Pending;

    public Guid CreatedByAdminId { get; set; }
    public AdminUser? CreatedByAdmin { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? StartedAt { get; set; }
    public DateTimeOffset? FinishedAt { get; set; }

    /// <summary>Devices FCM accepted the message for.</summary>
    public int SentCount { get; set; }

    /// <summary>Devices that failed — dead tokens included.</summary>
    public int FailedCount { get; set; }
}
