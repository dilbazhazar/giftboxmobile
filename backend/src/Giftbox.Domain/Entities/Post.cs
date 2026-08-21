namespace Giftbox.Domain.Entities;

public enum PostStatus
{
    Active,

    /// <summary>Taken down by moderation. Reversible — the row survives.</summary>
    Hidden,

    /// <summary>Deleted by its author.</summary>
    Removed
}

/// <summary>
/// Profile-bound, permanent content: photos and a caption, kept on the wall.
/// </summary>
/// <remarks>
/// A Post is not a Giftbox. It has no location, no radius and no 24-hour
/// lifetime — the whole point of the two living side by side is that one is
/// found in the world and the other is kept.
/// <para>
/// Every photo is stored in one shape. Instagram fixed its frame years ago
/// for the reason we are copying it: a grid of mixed aspect ratios reads as
/// broken rather than as variety, and a feed that jumps height between posts
/// makes the scroll feel unsteady. The client crops to that frame before
/// uploading; <see cref="AspectRatio"/> is what the server checks it against
/// so the rule survives a client that does not.
/// </para>
/// </remarks>
public class Post
{
    /// <summary>One photo minimum; ten is the carousel cap.</summary>
    public const int MinMedia = 1;
    public const int MaxMedia = 10;

    public const int MaxCaptionLength = 2200;

    /// <summary>
    /// How many Posts one account may publish in a rolling day.
    /// </summary>
    /// <remarks>
    /// Fifty is far above what a person posts and far below what a script
    /// does. The window is rolling rather than per-calendar-day so that
    /// midnight is not an invitation to publish a hundred in two minutes.
    /// </remarks>
    public const int DailyLimit = 50;
    public static readonly TimeSpan DailyWindow = TimeSpan.FromHours(24);

    /// <summary>4:5 portrait — the tallest frame the feed accepts.</summary>
    public const double AspectRatio = 4d / 5d;

    /// <summary>
    /// Slack for the check, because a crop is done in pixels and 1080x1350
    /// cannot always be hit exactly on a small source image.
    /// </summary>
    public const double AspectTolerance = 0.02;

    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid AuthorId { get; set; }
    public User? Author { get; set; }

    public string? Caption { get; set; }

    public PostStatus Status { get; set; } = PostStatus.Active;

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public List<PostMedia> Media { get; set; } = [];
    public List<PostLike> Likes { get; set; } = [];

    public bool IsVisible => Status == PostStatus.Active;

    /// <summary>Whether an image's shape is the one every Post is stored in.</summary>
    /// <remarks>
    /// Unknown dimensions pass: they are read on a best-effort basis while
    /// storing the bytes, and refusing a Post because a decoder could not read
    /// a header would punish the author for our own gap.
    /// </remarks>
    public static bool HasExpectedShape(int? width, int? height) =>
        width is null or <= 0 || height is null or <= 0
        || Math.Abs((double)width.Value / height.Value - AspectRatio) <= AspectTolerance;
}

/// <summary>Join row keeping the order the author chose.</summary>
public class PostMedia
{
    public Guid PostId { get; set; }
    public Post? Post { get; set; }

    public Guid MediaId { get; set; }
    public Media? Media { get; set; }

    public int Position { get; set; }
}

/// <summary>
/// One person liking one Post.
/// </summary>
/// <remarks>
/// A row rather than a counter, so liking twice is impossible rather than
/// merely discouraged: the unique index is what enforces it, not the caller.
/// </remarks>
public class PostLike
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid PostId { get; set; }
    public Post? Post { get; set; }

    public Guid UserId { get; set; }
    public User? User { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
}
