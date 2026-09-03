using Giftbox.Contracts;
using System.Text.Json;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Abstractions;

/// <summary>Which door someone signed in through.</summary>
public enum IdentityProvider { Google, Apple }

/// <summary>Identity proven by a provider, before any account exists.</summary>
/// <remarks>
/// <paramref name="PictureUrl"/> is always null for Apple: it does not share
/// a photo, ever. <paramref name="Name"/> is null for Apple too on every sign
/// -in after the first — which costs us nothing, because registration asks the
/// person their name rather than taking the provider's word for it.
/// </remarks>
public record ExternalIdentity(
    IdentityProvider Provider,
    string Subject,
    string Email,
    string? Name,
    string? PictureUrl);

public interface IGoogleTokenValidator
{
    /// <summary>
    /// Verifies the signature, issuer, expiry and audience of an ID token.
    /// Throws <see cref="Errors.AppException"/> when the token is not ours.
    /// </summary>
    Task<ExternalIdentity> ValidateAsync(string idToken, CancellationToken ct);
}

public interface IAppleTokenValidator
{
    /// <summary>
    /// Verifies an Apple identity token against Apple's published keys.
    /// </summary>
    Task<ExternalIdentity> ValidateAsync(string identityToken, CancellationToken ct);
}

public record TokenPair(string AccessToken, string RefreshToken, int ExpiresInSeconds);

public interface IJwtService
{
    string CreateAccessToken(User user);
    int AccessTokenLifetimeSeconds { get; }

    /// <summary>Returns the opaque token to hand out, and its hash to store.</summary>
    (string Token, string Hash) CreateRefreshToken();

    string Hash(string refreshToken);
    TimeSpan RefreshTokenLifetime { get; }
}

/// <summary>
/// The GiftCoin ledger, and the balance it explains.
/// </summary>
/// <remarks>
/// Three small operations rather than one, because the order they run in is
/// the whole correctness argument. The claim goes in first and the money moves
/// second: if there is not enough, the charge throws, the transaction unwinds,
/// and the claim goes with it. Doing it the other way round would leave a
/// balance already reduced when the claim turns out to be a duplicate.
/// </remarks>
public interface IGiftCoinRepository
{
    /// <summary>
    /// Stakes a claim on charging for one thing, once.
    /// </summary>
    /// <returns>
    /// The new row's id, or <c>null</c> when this person has already been
    /// charged for this subject and must not be charged again.
    /// </returns>
    Task<Guid?> TryClaimAsync(
        Guid userId,
        GiftCoinReason reason,
        Guid subjectId,
        int delta,
        CancellationToken ct);

    /// <summary>
    /// Moves the balance by <paramref name="delta"/>, atomically.
    /// </summary>
    /// <returns>
    /// The balance afterwards, or <c>null</c> when the move would take it
    /// below zero and nothing was changed.
    /// </returns>
    /// <remarks>
    /// Expressed as an increment in SQL rather than a read followed by a
    /// write, so two swipes arriving together cannot both read the same
    /// starting number and both spend it.
    /// </remarks>
    Task<int?> ApplyAsync(Guid userId, int delta, CancellationToken ct);

    /// <summary>Writes the resulting balance onto the claim.</summary>
    Task StampBalanceAsync(Guid entryId, int balance, CancellationToken ct);

    Task<int> BalanceAsync(Guid userId, CancellationToken ct);
}

/// <summary>
/// Proves a StoreKit payload is Apple's, or refuses it.
/// </summary>
/// <remarks>
/// An interface because the proof lives in Infrastructure with the pinned
/// certificate, and the purchase logic must not care how the proving is done —
/// only that a payload either carries Apple's signature or does not exist.
/// </remarks>
public interface IAppleTransactionVerifier
{
    JsonDocument? Verify(string jws);
}

public interface ISubscriptionRepository
{
    Task<Subscription?> FindByOriginalTransactionIdAsync(
        string originalTransactionId,
        CancellationToken ct);

    /// <summary>The row whose paid period reaches furthest, if any.</summary>
    Task<Subscription?> LatestForUserAsync(Guid userId, CancellationToken ct);

    Task AddAsync(Subscription subscription, CancellationToken ct);

    /// <summary>
    /// Releases an account's claim on its receipts, so the same Apple ID can
    /// restore onto a new account.
    /// </summary>
    /// <remarks>
    /// Called when an account is deleted. The subscription itself lives at
    /// Apple and keeps renewing whatever we do; this row is only our record
    /// of who claimed it. Leaving it behind pointed at a deleted user makes
    /// the next restore fail with PURCHASE_OWNED_ELSEWHERE forever — somebody
    /// who deletes an account and signs up again has paid for something they
    /// can never get back.
    /// </remarks>
    Task<int> ReleaseForUserAsync(Guid userId, CancellationToken ct);

    /// <summary>
    /// People still flagged premium whose every subscription has been over
    /// for longer than the grace period. The worker's read.
    /// </summary>
    /// <remarks>
    /// Only accounts that have subscription rows at all: premium granted by
    /// hand for testing has no row, and the worker has no business revoking
    /// what it did not grant.
    /// </remarks>
    Task<IReadOnlyList<User>> ExpiredPremiumAsync(
        DateTimeOffset expiredBefore,
        CancellationToken ct);
}

public interface IUserRepository
{
    Task<User?> FindByGoogleSubjectAsync(string subject, CancellationToken ct);
    Task<User?> FindByAppleSubjectAsync(string subject, CancellationToken ct);
    Task<User?> FindByIdAsync(Guid id, CancellationToken ct);
    Task<bool> UsernameExistsAsync(string username, Guid? excludingUserId, CancellationToken ct);
    Task<bool> PhoneExistsAsync(string phoneNumber, CancellationToken ct);
    Task<bool> FriendCodeExistsAsync(string friendCode, CancellationToken ct);
    Task<User?> FindByFriendCodeAsync(string friendCode, CancellationToken ct);
    Task AddAsync(User user, CancellationToken ct);
}

public interface IRefreshTokenRepository
{
    Task<RefreshToken?> FindByHashAsync(string hash, CancellationToken ct);
    Task AddAsync(RefreshToken token, CancellationToken ct);
    Task RevokeChainAsync(Guid userId, CancellationToken ct);
}

public interface IUnitOfWork
{
    Task<int> SaveChangesAsync(CancellationToken ct);

    /// <summary>
    /// Runs several writes as one, so a failure halfway leaves nothing behind.
    /// </summary>
    /// <remarks>
    /// Needed because not every write goes through
    /// <see cref="SaveChangesAsync"/>: `ExecuteUpdateAsync` commits the moment
    /// it runs. Account deletion revokes the sessions that way and then saves
    /// the tombstone — and when the tombstone failed, the revocation had
    /// already happened. The account survived with every session killed, which
    /// is the one outcome nobody asked for.
    /// </remarks>
    Task ExecuteInTransactionAsync(Func<Task> work, CancellationToken ct);
}

/// <summary>A Giftbox and how far it is from the person asking.</summary>
/// <summary>A Giftbox, how far it is, and how many people opened it.</summary>
/// <remarks>
/// The count is carried rather than read off the entity because the map query
/// does not load the view rows — a hundred Giftboxes' worth of visitors, to
/// show one number on the creator's own pins, is not a trade worth making.
/// It is counted in the database and only for the caller's own Giftboxes,
/// which are the only ones allowed to show it.
/// </remarks>
public record NearbyGiftbox(
    Domain.Entities.Giftbox Giftbox,
    int DistanceMeters,
    int ViewCount);

public interface IGiftboxRepository
{
    /// <summary>
    /// Radius search performed by PostGIS, not by the client.
    /// </summary>
    Task<IReadOnlyList<NearbyGiftbox>> NearbyAsync(
        Guid viewerId,
        double latitude,
        double longitude,
        int radiusMeters,
        int limit,
        Gender? creatorGender,
        CancellationToken ct);

    /// <summary>
    /// Giftboxes past the far edge of the map, in no order anyone can predict.
    /// </summary>
    /// <remarks>
    /// The mirror image of <see cref="NearbyAsync"/>: everything the map
    /// cannot reach rather than everything it can. Random rather than nearest,
    /// because "nearest of the far ones" would walk a person out from their
    /// own city in rings and turn a country into a queue.
    /// <para>
    /// No cursor and no seed. Already-opened Giftboxes are excluded, and
    /// opening is what this feed does, so the pool shrinks by exactly the
    /// cards that have been dealt and a repeat is not possible.
    /// </para>
    /// </remarks>
    Task<IReadOnlyList<NearbyGiftbox>> DiscoverAsync(
        Guid viewerId,
        double latitude,
        double longitude,
        int beyondMeters,
        Gender? creatorGender,
        int limit,
        CancellationToken ct);

    /// <summary>
    /// Writes an account's answer onto the Giftboxes it has already dropped.
    /// </summary>
    /// <remarks>
    /// Run when somebody answers the question for the first time. Without it
    /// everything they dropped beforehand carries no stamp, and a box with no
    /// stamp appears under "all" and under neither side — which is correct for
    /// an unanswered account and wrong the moment it answers.
    /// </remarks>
    Task<int> StampCreatorGenderAsync(
        Guid creatorId,
        Gender gender,
        CancellationToken ct);

    /// <summary>
    /// Everything one person has out right now, newest first.
    /// </summary>
    /// <remarks>
    /// Separate from the map read, and without a radius: the map deliberately
    /// no longer carries your own Giftboxes, and your profile has to show one
    /// you left across town all the same.
    /// </remarks>
    Task<IReadOnlyList<NearbyGiftbox>> ByCreatorAsync(
        Guid creatorId,
        double? latitude,
        double? longitude,
        CancellationToken ct);

    Task<Domain.Entities.Giftbox?> FindAsync(Guid id, CancellationToken ct);

    Task<int> DistanceMetersAsync(
        Guid id,
        double latitude,
        double longitude,
        CancellationToken ct);

    Task AddAsync(Domain.Entities.Giftbox giftbox, CancellationToken ct);

    /// <summary>
    /// Records an open. Idempotent per viewer, so refreshing cannot inflate
    /// the creator's numbers.
    /// </summary>
    Task RecordViewAsync(Guid giftboxId, Guid viewerId, CancellationToken ct);

    /// <summary>How many live Giftboxes someone has out right now.</summary>
    Task<int> CountActiveByCreatorAsync(Guid creatorId, CancellationToken ct);

    /// <summary>
    /// Takes down everything one person has out.
    /// </summary>
    /// <remarks>
    /// What account deletion runs. A Giftbox is signed by whoever left it, and
    /// leaving it on the map under "Deleted account" for the rest of its day
    /// keeps publishing on behalf of someone who asked to be gone.
    /// </remarks>
    Task<int> RemoveByCreatorAsync(Guid creatorId, CancellationToken ct);

    /// <summary>
    /// Marks Giftboxes whose lifetime has run out.
    /// </summary>
    /// <remarks>
    /// Every read already filters on <c>ExpiresAt</c>, so this changes nothing
    /// a user can see. It exists so the table does not fill with rows that are
    /// permanently excluded by a predicate, and so a Giftbox has one honest
    /// status rather than "active, but not really".
    /// </remarks>
    Task<int> ExpireDueAsync(CancellationToken ct);
}

/// <summary>A friend and how many friends the two have in common.</summary>
public record FriendWithMutuals(Friendship Friendship, User Other, int MutualCount);

public interface IFriendshipRepository
{
    /// <summary>The row for this pair, in whichever direction it was made.</summary>
    Task<Friendship?> FindAsync(Guid userId, Guid otherId, CancellationToken ct);

    /// <summary>Just the ids of somebody's accepted friends.</summary>
    Task<IReadOnlyList<Guid>> FriendIdsAsync(Guid userId, CancellationToken ct);

    Task<IReadOnlyList<Friendship>> AcceptedAsync(
        Guid userId,
        int limit,
        Guid? afterId,
        CancellationToken ct);

    /// <summary>
    /// Requests waiting on <paramref name="userId"/>, with mutual counts.
    /// </summary>
    /// <remarks>
    /// The counts are computed in one query rather than one per row: a list of
    /// thirty requests must not become thirty-one round trips.
    /// </remarks>
    Task<IReadOnlyList<FriendWithMutuals>> IncomingRequestsAsync(
        Guid userId,
        CancellationToken ct);

    Task<int> CountAcceptedAsync(Guid userId, CancellationToken ct);

    /// <summary>
    /// This person's relationship with each of several others.
    /// </summary>
    /// <remarks>
    /// Keyed by the other person's id. One query for a whole map's worth of
    /// creators, rather than a lookup per Giftbox.
    /// </remarks>
    Task<Dictionary<Guid, Friendship>> BetweenAsync(
        Guid userId,
        IReadOnlyList<Guid> otherIds,
        CancellationToken ct);

    Task AddAsync(Friendship friendship, CancellationToken ct);
    void Remove(Friendship friendship);
}

public interface IUserBlockRepository
{
    Task<UserBlock?> FindAsync(Guid blockerId, Guid blockedId, CancellationToken ct);

    /// <summary>
    /// True when either side has blocked the other.
    /// </summary>
    /// <remarks>
    /// Symmetric on purpose: everything that consults this — friend requests,
    /// messages, profiles — must be refused in both directions, or blocking
    /// only hides the other person instead of separating the two.
    /// </remarks>
    Task<bool> ExistsBetweenAsync(Guid first, Guid second, CancellationToken ct);

    /// <summary>
    /// Everyone this person is separated from, in either direction.
    /// </summary>
    /// <remarks>
    /// One query, because it is consulted while mapping a whole list and
    /// asking per row would be a query per conversation.
    /// </remarks>
    Task<HashSet<Guid>> SeparatedFromAsync(Guid userId, CancellationToken ct);

    /// <summary>The people this caller has blocked, with their accounts.</summary>
    Task<IReadOnlyList<UserBlock>> BlockedByAsync(Guid userId, CancellationToken ct);

    Task AddAsync(UserBlock block, CancellationToken ct);
    void Remove(UserBlock block);
}

/// <summary>
/// Pushes writes out to connected clients.
/// </summary>
/// <remarks>
/// The application layer publishes through this and knows nothing about
/// SignalR: realtime is a delivery detail, and a message that was written is
/// written whether or not anyone was listening. A no-op implementation is a
/// perfectly correct one.
/// </remarks>
public interface IChatNotifier
{
    /// <summary>
    /// Delivers a message to one person's devices.
    /// </summary>
    /// <returns>
    /// True when that person had at least one live connection — which is what
    /// makes the message *delivered* rather than merely stored.
    /// </returns>
    /// <remarks>
    /// The payload is <c>object</c> because it is the same envelope the REST
    /// endpoint's shapes go into; naming its type here would drag the
    /// contracts assembly into an interface whose only job is transport.
    /// </remarks>
    Task<bool> MessageAsync(Guid userId, object message, CancellationToken ct);

    Task ReadAsync(Guid userId, string conversationId, DateTimeOffset until, CancellationToken ct);

    /// <summary>Tells a sender their message reached the other device.</summary>
    Task DeliveredAsync(
        Guid userId,
        string conversationId,
        DateTimeOffset until,
        CancellationToken ct);

    /// <summary>
    /// Tells someone a thread of theirs changed shape — who may write in it,
    /// what state it is in.
    /// </summary>
    /// <remarks>
    /// Carries only the id, never the change itself: the client re-reads over
    /// REST. Putting data in the event would create a second source of truth
    /// that can disagree with the first.
    /// </remarks>
    /// <summary>
    /// Tells someone their notification list has changed.
    /// </summary>
    /// <remarks>
    /// Carries nothing but the fact. The list is read from the API, which is
    /// the only place that knows how several events collapse into one line.
    /// </remarks>
    Task NotificationAsync(Guid userId, CancellationToken ct);

    Task ConversationChangedAsync(
        Guid userId,
        string conversationId,
        CancellationToken ct);

    /// <summary>
    /// Tells someone their social graph moved — a request arrived, was
    /// answered, a friendship ended.
    /// </summary>
    Task FriendshipChangedAsync(Guid userId, CancellationToken ct);
}

public interface IConversationRepository
{
    Task<Conversation?> FindAsync(Guid id, CancellationToken ct);

    /// <summary>The thread between two people, in whichever direction.</summary>
    Task<Conversation?> FindBetweenAsync(Guid userId, Guid otherId, CancellationToken ct);

    /// <summary>Threads in someone's inbox, newest activity first.</summary>
    Task<IReadOnlyList<Conversation>> InboxAsync(
        Guid userId,
        int limit,
        DateTimeOffset? before,
        CancellationToken ct);

    /// <summary>Unanswered requests waiting on someone.</summary>
    Task<IReadOnlyList<Conversation>> RequestsAsync(Guid userId, CancellationToken ct);

    /// <summary>Everyone somebody has a thread with, refused ones aside.</summary>
    Task<IReadOnlyList<Guid>> PeerIdsAsync(Guid userId, CancellationToken ct);


    /// <summary>Unread counts for several threads at once.</summary>
    Task<Dictionary<Guid, int>> UnreadCountsAsync(
        Guid userId,
        IReadOnlyList<Guid> conversationIds,
        CancellationToken ct);

    /// <summary>The newest message of each thread, for the inbox preview.</summary>
    Task<Dictionary<Guid, Message>> LatestMessagesAsync(
        IReadOnlyList<Guid> conversationIds,
        CancellationToken ct);

    /// <summary>
    /// Advances one side's delivery mark across several threads at once.
    /// </summary>
    /// <remarks>
    /// Set-based because the inbox hands back untracked rows: loading thirty
    /// conversations again just to move one column on each would undo the
    /// reason they were untracked.
    /// </remarks>
    Task MarkDeliveredAsync(
        Guid userId,
        IReadOnlyList<Guid> conversationIds,
        DateTimeOffset at,
        CancellationToken ct);

    /// <summary>Whether anything has actually been said in a thread.</summary>
    /// <remarks>
    /// Opening a chat creates the row; writing in it is a separate act. The
    /// difference decides whether a message request has been *sent* or is
    /// merely about to be.
    /// </remarks>
    Task<bool> HasMessagesAsync(Guid conversationId, CancellationToken ct);

    /// <summary>
    /// Threads this person has refused — declined requests and removed
    /// matches alike. Both are the same shape: a conversation whose refusal
    /// is aimed at the other party.
    /// </summary>
    Task<IReadOnlyList<Conversation>> RefusedAsync(Guid userId, CancellationToken ct);

    Task AddAsync(Conversation conversation, CancellationToken ct);
}

public interface IMessageRepository
{
    Task<Message?> FindAsync(Guid id, CancellationToken ct);

    /// <summary>An already-stored message with this client id, if any.</summary>
    Task<Message?> FindByClientIdAsync(
        Guid conversationId,
        Guid senderId,
        string clientMessageId,
        CancellationToken ct);

    /// <summary>Everyone somebody has written to between two instants.</summary>
    /// <remarks>
    /// The day's allowance, read from what actually happened. A stored counter
    /// could say "four used" but not "and one of them was Ahmet", so it could
    /// not tell a second message to Ahmet from a fifth person — and charging
    /// for the second message is the one thing this limit must not do.
    /// </remarks>
    Task<IReadOnlyList<Guid>> PeersWrittenToAsync(
        Guid userId,
        DateTimeOffset from,
        DateTimeOffset to,
        CancellationToken ct);

    /// <summary>A page of history, walking backwards from <paramref name="before"/>.</summary>
    /// <param name="since">
    /// When the reader last cleared the thread. Messages older than that are
    /// theirs to have forgotten.
    /// </param>
    Task<IReadOnlyList<Message>> HistoryAsync(
        Guid conversationId,
        int limit,
        Guid? before,
        DateTimeOffset? since,
        CancellationToken ct);

    Task AddAsync(Message message, CancellationToken ct);

    /// <summary>This person's reaction to a message, if they left one.</summary>
    Task<MessageReaction?> FindReactionAsync(
        Guid messageId,
        Guid userId,
        CancellationToken ct);

    Task AddReactionAsync(MessageReaction reaction, CancellationToken ct);
    void RemoveReaction(MessageReaction reaction);
}

public interface IReportRepository
{
    /// <summary>This reporter's existing report on this target, if any.</summary>
    Task<Report?> FindAsync(
        Guid reporterId,
        ReportTargetType targetType,
        Guid targetId,
        CancellationToken ct);

    /// <summary>How many separate people have reported one piece of content.</summary>
    Task<int> CountAsync(
        ReportTargetType targetType,
        Guid targetId,
        CancellationToken ct);

    /// <summary>Everything this person has reported, to hide it from them.</summary>
    Task<IReadOnlyList<Guid>> TargetIdsAsync(
        Guid reporterId,
        ReportTargetType targetType,
        CancellationToken ct);

    Task AddAsync(Report report, CancellationToken ct);
}

public interface IMediaRepository
{
    Task<Domain.Entities.Media?> FindAsync(Guid id, CancellationToken ct);
    Task AddAsync(Domain.Entities.Media media, CancellationToken ct);

    /// <summary>
    /// Rows whose bytes can be reclaimed: uploads that never landed, and
    /// images that were deleted long enough ago to be safe to forget.
    /// </summary>
    Task<IReadOnlyList<Domain.Entities.Media>> ReclaimableAsync(
        DateTimeOffset unconfirmedBefore,
        DateTimeOffset deletedBefore,
        int limit,
        CancellationToken ct);

    void Remove(Domain.Entities.Media media);
}

public record StoredMedia(
    string StorageKey,
    string ContentType,
    long ByteSize,
    int? Width,
    int? Height);

public record UploadSession(string UploadUrl, DateTimeOffset ExpiresAt);

/// <summary>
/// Where bytes live.
/// </summary>
/// <remarks>
/// Local disk today, Cloudflare Images once its credentials exist. Everything
/// above this interface is written against the destination-agnostic shape, so
/// swapping storage is one registration.
/// </remarks>
public interface IMediaStorage
{
    Task<UploadSession> CreateUploadSessionAsync(Domain.Entities.Media media, CancellationToken ct);

    /// <summary>
    /// Persists the bytes after verifying they really are an image we accept.
    /// </summary>
    Task<StoredMedia> StoreAsync(
        Domain.Entities.Media media,
        Stream content,
        string? declaredContentType,
        CancellationToken ct);

    Task DeleteAsync(Domain.Entities.Media media, CancellationToken ct);
}

/// <summary>
/// A Post together with the two numbers that are never on the entity.
/// </summary>
/// <remarks>
/// Both are counted in the database, for the same reason the map's view count
/// is: loading every like row of every Post on a profile grid, to render one
/// number and one filled heart, is not a trade worth making.
/// </remarks>
public record PostRow(Post Post, int LikeCount, bool LikedByMe);

public interface IPostRepository
{
    Task<PostRow?> FindAsync(Guid id, Guid viewerId, CancellationToken ct);

    /// <summary>
    /// One author's wall, newest first.
    /// </summary>
    /// <remarks>
    /// Keyset rather than offset: ids are v7, so ordering by id descending is
    /// ordering by time, and a page cannot shift under the reader when
    /// something new is published mid-scroll.
    /// </remarks>
    Task<IReadOnlyList<PostRow>> ByAuthorAsync(
        Guid authorId,
        Guid viewerId,
        Guid? before,
        int limit,
        IReadOnlyCollection<Guid> excludedIds,
        CancellationToken ct);

    Task AddAsync(Post post, CancellationToken ct);

    /// <summary>
    /// Takes a Post down, or puts it back.
    /// </summary>
    /// <remarks>
    /// A status change rather than a delete, so a moderator can undo one and a
    /// report still has something to point at.
    /// </remarks>
    Task SetStatusAsync(Guid id, PostStatus status, CancellationToken ct);

    /// <summary>How many visible Posts an author has, for the profile stat.</summary>
    Task<int> CountByAuthorAsync(Guid authorId, CancellationToken ct);

    /// <summary>Takes down everything one person has published.</summary>
    Task<int> RemoveByAuthorAsync(Guid authorId, CancellationToken ct);

    /// <summary>The same count for several authors at once.</summary>
    Task<IReadOnlyDictionary<Guid, int>> CountByAuthorsAsync(
        IReadOnlyCollection<Guid> authorIds,
        CancellationToken ct);

    /// <summary>How many an author has published inside a rolling window.</summary>
    Task<int> CountSinceAsync(Guid authorId, DateTimeOffset since, CancellationToken ct);

    /// <summary>
    /// Sets whether someone likes a Post, and returns the resulting count.
    /// </summary>
    /// <remarks>
    /// Idempotent by construction: liking twice inserts nothing the second
    /// time, because the row already exists.
    /// </remarks>
    Task<int> SetLikeAsync(Guid postId, Guid userId, bool liked, CancellationToken ct);
}

public interface INotificationRepository
{
    /// <summary>One person's notifications, newest first.</summary>
    Task<IReadOnlyList<Notification>> ForRecipientAsync(
        Guid recipientId,
        Guid? before,
        int limit,
        CancellationToken ct);

    /// <summary>
    /// Whether this exact thing has already been recorded.
    /// </summary>
    /// <remarks>
    /// What stops liking, unliking and liking again from ringing someone's
    /// phone three times.
    /// </remarks>
    Task<bool> ExistsAsync(
        Guid recipientId,
        Guid actorId,
        NotificationType type,
        Guid? targetId,
        CancellationToken ct);

    Task AddAsync(Notification notification, CancellationToken ct);

    /// <summary>Drops a pending line once it has been answered.</summary>
    Task<int> RemoveAsync(
        Guid recipientId,
        Guid actorId,
        NotificationType type,
        CancellationToken ct);

    Task<int> MarkAllReadAsync(Guid recipientId, CancellationToken ct);

    Task<int> UnreadCountAsync(Guid recipientId, CancellationToken ct);
}

public interface IDeviceTokenRepository
{
    /// <summary>
    /// Records a device against a person, taking it from whoever held it.
    /// </summary>
    /// <remarks>
    /// Tokens move between accounts when a phone is handed over or a second
    /// account signs in. Adding a row instead of moving one sends the first
    /// person's notifications to the second person's phone.
    /// </remarks>
    Task RegisterAsync(
        Guid userId,
        string token,
        DevicePlatform platform,
        string language,
        CancellationToken ct);

    Task<IReadOnlyList<DeviceToken>> ForUserAsync(Guid userId, CancellationToken ct);

    /// <summary>
    /// A page of every device in the system, for an announcement's fan-out.
    /// Keyset on the token id: pass the last id of the previous page.
    /// </summary>
    Task<IReadOnlyList<DeviceToken>> PageAsync(
        Guid afterId, int size, CancellationToken ct);

    /// <summary>Forgets a token Firebase has told us is dead.</summary>
    Task RemoveAsync(string token, CancellationToken ct);
}

/// <summary>
/// Sends a push to whatever devices a person has.
/// </summary>
/// <remarks>
/// Separate from <see cref="IChatNotifier"/> because the two answer different
/// questions: the socket reaches an app that is open, push reaches a phone in
/// a pocket. Something that matters has to do both.
/// </remarks>
/// <summary>Somebody, and how much attention they have paid to a profile.</summary>
public record ProfileVisitor(User? Viewer, int Visits, DateTimeOffset LastViewedAt);

public interface IProfileViewRepository
{
    /// <summary>
    /// Notes that <paramref name="viewerId"/> opened
    /// <paramref name="profileId"/>, unless they did so a moment ago.
    /// </summary>
    /// <returns>True when a visit was actually recorded.</returns>
    Task<bool> RecordAsync(
        Guid profileId,
        Guid viewerId,
        DateTimeOffset now,
        CancellationToken ct);

    Task<int> TotalVisitsAsync(Guid profileId, CancellationToken ct);

    Task<int> UniqueVisitorsAsync(Guid profileId, CancellationToken ct);

    /// <summary>Distinct visitors, most recently seen first.</summary>
    Task<IReadOnlyList<ProfileVisitor>> VisitorsAsync(
        Guid profileId,
        int limit,
        CancellationToken ct);
}

public interface IDailyRewardRepository
{
    /// <summary>The most recent claim, which is what a run is read from.</summary>
    Task<DailyReward?> LatestAsync(Guid userId, CancellationToken ct);

    /// <summary>Claims from <paramref name="from"/> onwards.</summary>
    Task<IReadOnlyList<DailyReward>> SinceAsync(
        Guid userId,
        DateOnly from,
        CancellationToken ct);

    /// <summary>
    /// Writes a claim, unless that day already has one.
    /// </summary>
    /// <returns>False when the day was already claimed.</returns>
    Task<bool> ClaimAsync(DailyReward reward, CancellationToken ct);
}

public interface IQuotaRepository
{
    Task<int> UsedAsync(Guid userId, QuotaKind kind, DateOnly day, CancellationToken ct);

    /// <summary>Uses one, creating the day's row if this is the first.</summary>
    Task SpendAsync(Guid userId, QuotaKind kind, DateOnly day, CancellationToken ct);

    /// <summary>
    /// Uses one, but only while there are fewer than <paramref name="limit"/>
    /// already used.
    /// </summary>
    /// <returns>
    /// The count afterwards, or <c>null</c> when the day was already full and
    /// nothing was changed.
    /// </returns>
    /// <remarks>
    /// The test and the increment are one statement so that two requests
    /// arriving together cannot both read four and both write five. Every
    /// other limit in the codebase is checked and then spent, which is safe
    /// only because being one over on a friend request costs nobody anything.
    /// This one pays money.
    /// </remarks>
    Task<int?> TrySpendAsync(
        Guid userId,
        QuotaKind kind,
        DateOnly day,
        int limit,
        CancellationToken ct);
}

/// <summary>
/// Proves a rewarded-ad callback is Google's, or refuses it.
/// </summary>
/// <remarks>
/// An interface because the proof lives in Infrastructure with the key
/// fetching and the elliptic-curve arithmetic, and because the day a test
/// needs to sign one of these itself, the key source has to be movable.
/// </remarks>
public interface IAdSsvVerifier
{
    /// <summary>
    /// Checks a signature over the raw query, exactly as it arrived.
    /// </summary>
    /// <param name="signedContent">
    /// The query string from its first character up to but not including
    /// <c>&amp;signature=</c>. Re-encoded or reassembled, it will not match.
    /// </param>
    Task<bool> VerifyAsync(
        string signedContent,
        string signature,
        string keyId,
        CancellationToken ct);
}

/// <summary>The management panel's data access, kept out of app queries.</summary>
/// <remarks>
/// Deliberately its own door into the same tables: the app's repositories are
/// all scoped to a viewer — participant checks, Active-only filters, premium
/// gates — and moderation needs exactly the rows those filters exist to hide.
/// Reusing them would mean threading "unless you are an admin" through every
/// query in the codebase.
/// </remarks>
public interface IAdminRepository
{
    Task<AdminUser?> FindByUsernameAsync(string username, CancellationToken ct);

    Task<AdminStatsResponse> StatsAsync(CancellationToken ct);

    /// <param name="filter"><c>banned</c>, <c>deleted</c>, or null for all.</param>
    Task<(IReadOnlyList<User> Rows, int Total)> UsersAsync(
        string? query, string? filter, int page, int pageSize, CancellationToken ct);

    /// <summary>The counters the user detail page opens on.</summary>
    Task<(int Giftboxes, int Posts, int Friends, int TimesReported)> UserCountersAsync(
        Guid userId, CancellationToken ct);

    Task<(List<AdminGiftboxRow> Rows, int Total)> GiftboxesAsync(
        string? query, int page, int pageSize, CancellationToken ct);

    /// <summary>One user's giftboxes, every status included.</summary>
    Task<(List<AdminGiftboxRow> Rows, int Total)> UserGiftboxesAsync(
        Guid userId, int page, int pageSize, CancellationToken ct);

    /// <summary>Everything about one box, viewer gates bypassed.</summary>
    Task<AdminGiftboxDetailResponse?> GiftboxDetailAsync(
        Guid giftboxId, CancellationToken ct);

    /// <summary>One user's posts, every status included.</summary>
    Task<(List<AdminPostRow> Rows, int Total)> UserPostsAsync(
        Guid userId, int page, int pageSize, CancellationToken ct);

    Task<AdminPostRow?> PostAsync(Guid postId, CancellationToken ct);

    /// <summary>One user's conversations, no participant check.</summary>
    Task<(List<AdminConversationRow> Rows, int Total)> UserConversationsAsync(
        Guid userId, int page, int pageSize, CancellationToken ct);

    /// <summary>Who this user is friends with — accepted rows only.</summary>
    Task<(List<AdminFriendRow> Rows, int Total)> UserFriendsAsync(
        Guid userId, int page, int pageSize, CancellationToken ct);

    /// <summary>
    /// A conversation's history for review: deleted messages included and
    /// marked, nobody's ClearedAt applied. Null when the conversation does
    /// not exist.
    /// </summary>
    Task<List<AdminMessageRow>?> ConversationMessagesAsync(
        Guid conversationId, Guid? before, int limit, CancellationToken ct);

    /// <summary>A reported message with the thread around it.</summary>
    Task<(AdminMessageRow Message, Guid ConversationId, List<AdminMessageRow> Context)?>
        MessageWithContextAsync(Guid messageId, CancellationToken ct);

    Task ExpireGiftboxAsync(Guid giftboxId, CancellationToken ct);

    Task<(List<AdminReportRow> Rows, int Total)> ReportsAsync(
        bool openOnly, int page, int pageSize, CancellationToken ct);

    Task<Report?> ReportAsync(Guid reportId, CancellationToken ct);

    Task<string?> AdminUsernameAsync(Guid adminId, CancellationToken ct);

    Task ResolveReportAsync(
        Guid reportId, bool actionTaken, string? resolutionNote, Guid adminId,
        CancellationToken ct);

    // ------------------------------------------------------- announcements --

    Task AddAnnouncementAsync(Announcement announcement, CancellationToken ct);

    Task<(List<AdminAnnouncementRow> Rows, int Total)> AnnouncementsAsync(
        int page, int pageSize, CancellationToken ct);

    /// <summary>
    /// Claims the oldest announcement still owed a send — Pending, or Sending
    /// left behind by a restart — and returns it tracked, already flipped to
    /// Sending. Null when there is nothing to do.
    /// </summary>
    Task<Announcement?> ClaimAnnouncementAsync(CancellationToken ct);

    Task<(List<AdminAuditRow> Rows, int Total)> AuditAsync(
        int page, int pageSize, CancellationToken ct);

    /// <summary>The audit trail. Every mutating panel action lands here.</summary>
    Task RecordAsync(
        Guid adminId, string action, Guid? targetId, string? detail,
        CancellationToken ct);
}

/// <summary>
/// The identity fields of a user row, written down before they are rewritten.
/// </summary>
/// <remarks>
/// Its own interface rather than a method on <see cref="IAdminRepository"/>
/// because the writer is <c>UserService</c> — deletion and username changes —
/// and the app's services should not see the rest of the panel's surface.
/// </remarks>
public interface IIdentityArchive
{
    Task AddAsync(UserIdentityArchive row, CancellationToken ct);

    Task<IReadOnlyList<UserIdentityArchive>> ForUserAsync(
        Guid userId, CancellationToken ct);
}

/// <summary>
/// Sends one email to one person.
/// </summary>
/// <remarks>
/// An interface because SMTP lives in Infrastructure with its credentials,
/// and because the one caller — the ban — must be able to survive the mail
/// failing without the ban failing with it.
/// </remarks>
public interface IEmailSender
{
    Task SendAsync(string to, string subject, string body, CancellationToken ct);
}

/// <summary>Referrals: the settings row, and who brought whom.</summary>
public interface IReferralRepository
{
    /// <summary>The single settings row. Created with defaults if missing.</summary>
    Task<ReferralSettings> SettingsAsync(CancellationToken ct);

    Task<int> CountByReferrerAsync(Guid referrerId, CancellationToken ct);

    /// <summary>Everyone who came in on this person's code, with faces.</summary>
    Task<IReadOnlyList<Referral>> ByReferrerAsync(
        Guid referrerId,
        CancellationToken ct);

    /// <summary>
    /// Writes the referral, but only while the referrer is under the cap.
    /// </summary>
    /// <returns><c>false</c> when the cap was already reached and nothing was
    /// written.</returns>
    /// <remarks>
    /// The cap lives in the statement's own WHERE clause, so two sign-ups
    /// racing for the last slot are ordered by the database rather than both
    /// reading four and both writing.
    /// </remarks>
    Task<bool> TryAddAsync(Referral referral, int maxUses, CancellationToken ct);

    /// <summary>
    /// Rewrites the campaign, effective immediately: <see cref="SettingsAsync"/>
    /// reads uncached, so the next registration pays the new amounts.
    /// </summary>
    Task UpdateSettingsAsync(
        int referrerReward, int inviteeReward, int maxUses, CancellationToken ct);
}

/// <summary>Rewarded ads, from handed out to paid for.</summary>
public interface IRewardedAdRepository
{
    Task AddAsync(RewardedAdView view, CancellationToken ct);

    /// <summary>Reads one, without claiming it.</summary>
    Task<RewardedAdView?> FindAsync(Guid viewId, CancellationToken ct);

    /// <summary>Records that Google confirmed this view.</summary>
    Task MarkVerifiedAsync(
        Guid viewId,
        string? transactionId,
        DateTimeOffset now,
        CancellationToken ct);

    /// <summary>
    /// Claims a pending view, once.
    /// </summary>
    /// <returns>
    /// The view as it was claimed, or <c>null</c> when there was nothing to
    /// claim — wrong owner, already paid, or started too long ago.
    /// </returns>
    Task<RewardedAdView?> TryEarnAsync(
        Guid viewId,
        Guid userId,
        DateTimeOffset now,
        TimeSpan window,
        CancellationToken ct);
}

public interface IPushSender
{
    /// <param name="detail">
    /// One extra fact for the banner's sentence — a referral's amount. The
    /// banner is the single place the server writes words, so the single
    /// place a number decided at send time has to travel to.
    /// </param>
    Task SendAsync(
        Guid recipientId,
        NotificationType type,
        Guid actorId,
        Guid? targetId,
        CancellationToken ct,
        string? detail = null);

    /// <summary>A message arriving on a phone nobody is holding.</summary>
    /// <remarks>
    /// Separate from <see cref="SendAsync"/> because a message banner is not
    /// the same shape as a notification banner. The others announce that
    /// something happened and the server has to compose that sentence; this one
    /// carries the sender's name and the sender's own words, and composes
    /// nothing.
    /// <para>
    /// It also leaves no row in the notification list. An ordinary message is
    /// already counted by the inbox, and a second badge for one event is one
    /// badge too many — but the inbox cannot ring a phone in a pocket, which is
    /// why this exists at all.
    /// </para>
    /// </remarks>
    Task SendMessageAsync(
        Guid recipientId,
        Guid senderId,
        Guid conversationId,
        string? text,
        CancellationToken ct);

    /// <summary>
    /// One banner to one device, words supplied by the caller.
    /// </summary>
    /// <remarks>
    /// The announcement path: no recipient lookup, no wording catalog, no
    /// notification row — the caller is walking the device table itself and
    /// has already decided what the banner says.
    /// </remarks>
    /// <returns><c>true</c> when FCM accepted the message.</returns>
    Task<bool> SendRawAsync(
        string deviceToken,
        string title,
        string body,
        IReadOnlyDictionary<string, string> data,
        CancellationToken ct);
}
