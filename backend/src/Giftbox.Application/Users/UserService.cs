using System.Globalization;
using Giftbox.Application.Abstractions;
using Giftbox.Application.Auth;
using Giftbox.Application.Common;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Logging;

namespace Giftbox.Application.Users;

public sealed class UserService(
    IUserRepository users,
    IRefreshTokenRepository refreshTokens,
    IMediaRepository media,
    IFriendshipRepository friendships,
    IGiftboxRepository giftboxes,
    IPostRepository posts,
    ISubscriptionRepository subscriptions,
    IIdentityArchive identityArchive,
    IUnitOfWork unitOfWork,
    ILogger<UserService> logger)
{
    public async Task<UserResponse> GetAsync(Guid userId, CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);
        return await WithCountsAsync(user, ct);
    }

    /// <summary>
    /// The profile with its three numbers filled in.
    /// </summary>
    /// <remarks>
    /// Counted on read rather than kept as columns on the user. Denormalised
    /// counters have to be maintained by every path that could change them,
    /// and the first one that forgets leaves a number that is wrong for good.
    /// These are three indexed counts on a profile screen.
    /// </remarks>
    private async Task<UserResponse> WithCountsAsync(
        Domain.Entities.User user,
        CancellationToken ct) =>
        UserMapper.ToResponse(
            user,
            friendCount: await friendships.CountAcceptedAsync(user.Id, ct),
            giftboxCount: await giftboxes.CountActiveByCreatorAsync(user.Id, ct),
            postCount: await posts.CountByAuthorAsync(user.Id, ct));

    public async Task<bool> IsUsernameAvailableAsync(
        string username,
        Guid? currentUserId,
        CancellationToken ct)
    {
        var normalized = AuthService.NormalizeUsername(username);
        if (!AuthService.IsValidUsername(normalized)) return false;
        if (Reserved.Contains(normalized)) return false;
        return !await users.UsernameExistsAsync(normalized, currentUserId, ct);
    }

    public async Task<UserResponse> UpdateAsync(
        Guid userId,
        UpdateProfileRequest request,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var username = AuthService.NormalizeUsername(request.Username);
        if (!AuthService.IsValidUsername(username) || Reserved.Contains(username))
        {
            throw AppException.BadRequest(ErrorCodes.UsernameInvalid);
        }

        var displayName = request.DisplayName.Trim();
        if (displayName.Length is < 2 or > 60)
        {
            throw AppException.BadRequest(ErrorCodes.DisplayNameInvalid);
        }

        // Null means "leave it alone", empty means "clear it". A client that
        // does not know the field exists must not wipe what is there.
        var bio = request.Bio?.Trim();
        if (bio is not null &&
            new StringInfo(bio).LengthInTextElements >
                Domain.Entities.User.MaxBioLength)
        {
            // Counted in what a person sees, not in what UTF-16 stores. One
            // emoji is two code units and a flag is four; counting those would
            // reject a bio the app itself allowed the user to type, which is
            // the worst kind of limit — invisible until it fires.
            throw AppException.BadRequest(ErrorCodes.BioTooLong);
        }

        if (username != user.Username &&
            await users.UsernameExistsAsync(username, userId, ct))
        {
            throw AppException.Conflict(ErrorCodes.UsernameTaken);
        }

        if (username != user.Username)
        {
            // The old handle, written down before it is overwritten — the
            // only record of it there will ever be. Same SaveChanges as the
            // rename itself, so the archive cannot miss what the update
            // succeeded in erasing.
            await identityArchive.AddAsync(SnapshotOf(user, "username-change"), ct);
        }

        user.Username = username;
        user.DisplayName = displayName;
        if (bio is not null)
        {
            user.Bio = bio.Length == 0 ? null : bio;
        }
        user.UpdatedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        return await WithCountsAsync(user, ct);
    }

    /// <summary>
    /// Turns the online indicator on or off.
    /// </summary>
    /// <remarks>
    /// Symmetric by design, and enforced on the server rather than hidden in
    /// the client: someone who opts out stops being broadcast *and* stops
    /// receiving. One-way visibility would be a way to watch people while
    /// staying invisible, which is the opposite of what the switch promises.
    /// </remarks>
    public async Task<PresencePreferenceResponse> SetPresenceAsync(
        Guid userId,
        bool shares,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        user.SharesPresence = shares;
        user.UpdatedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        return new PresencePreferenceResponse(shares);
    }

    /// <summary>
    /// Answers the question this account has not answered yet.
    /// </summary>
    /// <remarks>
    /// Once, and then never again. Discover shows people the other half of the
    /// map, so this answer decides who sees them — and an answer that can be
    /// changed is worth changing, because being surfaced to a larger or
    /// different audience is worth enough that somebody would. A person who
    /// picks wrongly goes through support, where a human sees it happen once
    /// rather than a toggle nobody watches.
    /// <para>
    /// Their existing Giftboxes are stamped at the same time, in the same
    /// save. The stamp is a copy of this answer, and a copy that is only
    /// written going forward would leave everything they had already dropped
    /// invisible under both halves of the filter.
    /// </para>
    /// </remarks>
    public async Task<UserResponse> SetGenderAsync(
        Guid userId,
        string? value,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        if (user.Gender is not null)
        {
            throw AppException.Conflict(ErrorCodes.GenderAlreadySet);
        }

        var gender = WireEnum.Parse<Gender>(value, ErrorCodes.GenderInvalid);

        user.Gender = gender;
        user.UpdatedAt = DateTimeOffset.UtcNow;

        var stamped = await giftboxes.StampCreatorGenderAsync(userId, gender, ct);
        await unitOfWork.SaveChangesAsync(ct);

        logger.LogInformation(
            "Gender set for {UserId}; {Count} existing Giftboxes stamped",
            userId,
            stamped);

        return await GetAsync(userId, ct);
    }

    /// <summary>
    /// Points the account at an already-uploaded image.
    /// </summary>
    /// <remarks>
    /// The upload is a separate, earlier step, so a failed upload can never
    /// leave the account without an avatar. The image must belong to the
    /// caller: accepting any id would let anyone claim anyone's photo.
    /// </remarks>
    public async Task<UserResponse> SetAvatarAsync(
        Guid userId,
        Guid mediaId,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var image = await media.FindAsync(mediaId, ct);
        if (image is null || !image.IsUsable || image.OwnerId != userId)
        {
            throw AppException.NotFound(ErrorCodes.MediaNotFound);
        }

        if (image.Type != Domain.Entities.MediaType.Avatar)
        {
            throw AppException.BadRequest(ErrorCodes.MediaTypeInvalid);
        }

        user.AvatarMediaId = image.Id;
        user.Avatar = image;
        // The Google photo was only ever a placeholder until the user chose
        // one of their own.
        user.AvatarUrl = null;
        user.UpdatedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        return UserMapper.ToResponse(user);
    }

    /// <summary>Drops the profile photo, falling back to initials.</summary>
    public async Task<UserResponse> RemoveAvatarAsync(
        Guid userId,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        user.AvatarMediaId = null;
        user.Avatar = null;
        user.AvatarUrl = null;
        user.UpdatedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        return UserMapper.ToResponse(user);
    }

    /// <summary>
    /// Deletes the account. Required by both stores to be reachable in-app.
    /// </summary>
    /// <remarks>
    /// Soft delete keeps the audit trail, but the unique columns are released
    /// immediately so the handle and phone number can be used again — holding
    /// them hostage after deletion would be indefensible.
    /// </remarks>
    public async Task DeleteAsync(Guid userId, CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var now = DateTimeOffset.UtcNow;
        var tombstone = user.Id.ToString("N")[..12];

        // Who this account was, before the scrub below rewrites it. Rides the
        // same transaction as the scrub: either both happen or neither.
        await identityArchive.AddAsync(SnapshotOf(user, "delete"), ct);

        user.DeletedAt = now;
        user.UpdatedAt = now;
        user.Status = UserStatusForDeleted;
        user.Username = $"deleted_{tombstone}";
        // Cleared rather than tombstoned: the column is nullable now, and
        // a deleted account should not keep a shape where a number used to be.
        user.PhoneNumber = null;
        user.Email = $"deleted_{tombstone}@giftbox.invalid";
        user.GoogleSubject = Retire(user.GoogleSubject, tombstone);
        user.AppleSubject = Retire(user.AppleSubject, tombstone);
        user.DisplayName = "Deleted account";
        user.AvatarUrl = null;
        user.AvatarMediaId = null;
        user.Bio = null;
        // The claim on the receipt is released below; the flag it granted has
        // to go with it, or the row keeps saying premium about an account
        // that no longer holds a subscription.
        user.IsPremium = false;

        int giftboxCount = 0;
        int postCount = 0;
        int released = 0;

        // All of it or none of it. Revoking sessions and taking content down
        // both write the moment they run, so without this a failure at the
        // save left an account that was still alive but could no longer be
        // signed into.
        await unitOfWork.ExecuteInTransactionAsync(async () =>
        {
            await refreshTokens.RevokeChainAsync(userId, ct);
            await unitOfWork.SaveChangesAsync(ct);

            // The account's content goes with it. A Giftbox is signed by
            // whoever left it and a Post sits on a profile that no longer
            // exists; leaving either up for the rest of its life keeps
            // publishing on behalf of someone who asked to be gone. Both
            // stores expect deletion to mean this, and so does anyone who
            // presses the button.
            giftboxCount = await giftboxes.RemoveByCreatorAsync(userId, ct);
            postCount = await posts.RemoveByAuthorAsync(userId, ct);

            // The claim on any receipt goes with the account. The
            // subscription itself lives at Apple and keeps renewing whatever
            // we do here; this row only records who claimed it, and a row
            // left pointing at a deleted user makes every future restore of
            // that Apple ID fail with PURCHASE_OWNED_ELSEWHERE. Somebody who
            // deletes an account and signs up again has paid for something
            // they could otherwise never get back.
            released = await subscriptions.ReleaseForUserAsync(userId, ct);
        }, ct);

        logger.LogInformation(
            "Account {UserId} deleted; took down {Giftboxes} Giftboxes and "
            + "{Posts} Posts, released {Receipts} store receipts",
            userId,
            giftboxCount,
            postCount,
            released);
    }

    private static UserIdentityArchive SnapshotOf(
        Domain.Entities.User user,
        string reason) => new()
    {
        UserId = user.Id,
        Username = user.Username,
        DisplayName = user.DisplayName,
        Email = user.Email,
        PhoneNumber = user.PhoneNumber,
        GoogleSubject = user.GoogleSubject,
        AppleSubject = user.AppleSubject,
        Reason = reason,
    };

    /// <summary>
    /// Puts a provider subject beyond reuse without letting two retirements
    /// collide.
    /// </summary>
    /// <remarks>
    /// The subject alone is not unique across deletions: delete an account,
    /// register again with the same Google or Apple account, delete again, and
    /// the second tombstone is character for character the first. The unique
    /// index then refuses the write and deletion fails with a 500 — which is
    /// exactly what happened, and only to people who had already deleted once.
    /// The row id makes each retirement its own.
    /// </remarks>
    private static string? Retire(string? subject, string tombstone)
    {
        if (subject is null) return null;

        var retired = $"deleted:{tombstone}:{subject}";
        // The column holds 128; Apple's subjects are the long ones.
        return retired.Length <= 128 ? retired : retired[..128];
    }

    private const Domain.Entities.UserStatus UserStatusForDeleted =
        Domain.Entities.UserStatus.Banned;

    /// <summary>Handles the product keeps for itself.</summary>
    private static readonly HashSet<string> Reserved =
    [
        "admin", "administrator", "giftbox", "support", "help", "root",
        "system", "moderator", "security", "api", "www", "me", "you"
    ];
}
