using System.Security.Claims;
using Giftbox.Api.Extensions;
using Giftbox.Application.Errors;
using Giftbox.Application.Friends;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/friends")]
public sealed class FriendsController(FriendshipService friends) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<FriendListResponse>> List(
        [FromQuery] int limit = 50,
        [FromQuery] Guid? after = null,
        CancellationToken ct = default) =>
        Ok(await friends.ListAsync(
            CurrentUserId,
            Math.Clamp(limit, 1, 100),
            after,
            ct));

    /// <summary>Requests waiting on the caller.</summary>
    [HttpGet("requests")]
    public async Task<ActionResult<FriendRequestListResponse>> Requests(
        CancellationToken ct) =>
        Ok(await friends.IncomingRequestsAsync(CurrentUserId, ct));

    [HttpPost("requests")]
    [EnableRateLimiting(RateLimiterExtensions.FriendRequest)]
    public async Task<ActionResult<FriendshipStateResponse>> Send(
        SendFriendRequestRequest request,
        CancellationToken ct) =>
        Ok(await friends.SendRequestAsync(CurrentUserId, Parse(request.UserId), ct));

    [HttpPost("requests/{userId:guid}/cancel")]
    public async Task<ActionResult<FriendshipStateResponse>> Cancel(
        Guid userId,
        CancellationToken ct) =>
        Ok(await friends.CancelRequestAsync(CurrentUserId, userId, ct));

    [HttpPost("requests/{userId:guid}/accept")]
    public async Task<ActionResult<FriendshipStateResponse>> Accept(
        Guid userId,
        CancellationToken ct) =>
        Ok(await friends.AcceptAsync(CurrentUserId, userId, ct));

    [HttpPost("requests/{userId:guid}/decline")]
    public async Task<ActionResult<FriendshipStateResponse>> Decline(
        Guid userId,
        CancellationToken ct) =>
        Ok(await friends.DeclineAsync(CurrentUserId, userId, ct));

    /// <summary>Ends a friendship. Either side may do this.</summary>
    [HttpDelete("{userId:guid}")]
    public async Task<ActionResult<FriendshipStateResponse>> Remove(
        Guid userId,
        CancellationToken ct) =>
        Ok(await friends.RemoveAsync(CurrentUserId, userId, ct));

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);

    private static Guid Parse(string? value) =>
        Guid.TryParse(value, out var id)
            ? id
            : throw AppException.BadRequest(ErrorCodes.UserNotFound);
}

/// <summary>
/// Other people's profiles, and the block list.
/// </summary>
/// <remarks>
/// Separate from <see cref="UsersController"/>, which is entirely about the
/// caller's own account. Keeping "me" and "someone else" apart makes it hard
/// to leak one into the other by accident.
/// </remarks>
[ApiController]
[Authorize]
[Route("api/v1/people")]
public sealed class PeopleController(FriendshipService friends) : ControllerBase
{
    [HttpGet("{userId:guid}")]
    public async Task<ActionResult<PublicUserResponse>> Profile(
        Guid userId,
        CancellationToken ct) =>
        Ok(await friends.ProfileAsync(CurrentUserId, userId, ct));

    /// <summary>The caller's own block list.</summary>
    [HttpGet("blocked")]
    public async Task<ActionResult<BlockedListResponse>> Blocked(
        CancellationToken ct) =>
        Ok(await friends.BlockedAsync(CurrentUserId, ct));

    /// <summary>Looks someone up by the code on their QR.</summary>
    [HttpGet("by-code/{friendCode}")]
    [EnableRateLimiting(RateLimiterExtensions.FriendLookup)]
    public async Task<ActionResult<PublicUserResponse>> ByCode(
        string friendCode,
        CancellationToken ct) =>
        Ok(await friends.ByFriendCodeAsync(CurrentUserId, friendCode, ct));

    [HttpPost("{userId:guid}/block")]
    public async Task<ActionResult<FriendshipStateResponse>> Block(
        Guid userId,
        CancellationToken ct) =>
        Ok(await friends.BlockAsync(CurrentUserId, userId, ct));

    [HttpDelete("{userId:guid}/block")]
    public async Task<ActionResult<FriendshipStateResponse>> Unblock(
        Guid userId,
        CancellationToken ct) =>
        Ok(await friends.UnblockAsync(CurrentUserId, userId, ct));

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
