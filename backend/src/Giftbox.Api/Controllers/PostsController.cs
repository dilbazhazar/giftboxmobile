using System.Security.Claims;
using Giftbox.Api.Extensions;
using Giftbox.Application.Errors;
using Giftbox.Application.Posts;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1")]
public sealed class PostsController(PostService posts) : ControllerBase
{
    /// <summary>One person's wall, newest first.</summary>
    [HttpGet("users/{userId:guid}/posts")]
    public async Task<ActionResult<PostListResponse>> ByAuthor(
        Guid userId,
        [FromQuery] string? cursor,
        CancellationToken ct) =>
        Ok(await posts.ByAuthorAsync(CurrentUserId, userId, cursor, ct));

    [HttpGet("posts/{id:guid}")]
    public async Task<ActionResult<PostResponse>> Get(Guid id, CancellationToken ct) =>
        Ok(await posts.GetAsync(CurrentUserId, id, ct));

    /// <summary>
    /// Publishes a Post.
    /// </summary>
    /// <remarks>
    /// Two limits guard this, and they are not the same limit: the policy here
    /// stops a burst from reaching the database at all, while the daily cap
    /// inside the service is a product rule that is counted in it.
    /// </remarks>
    [HttpPost("posts")]
    [EnableRateLimiting(RateLimiterExtensions.PostCreate)]
    public async Task<ActionResult<PostResponse>> Create(
        CreatePostRequest request,
        CancellationToken ct) =>
        Ok(await posts.CreateAsync(CurrentUserId, request, ct));

    [HttpPost("posts/{id:guid}/like")]
    [EnableRateLimiting(RateLimiterExtensions.PostLike)]
    public async Task<ActionResult<PostLikeResponse>> Like(
        Guid id,
        CancellationToken ct) =>
        Ok(await posts.SetLikeAsync(CurrentUserId, id, liked: true, ct));

    [HttpDelete("posts/{id:guid}/like")]
    [EnableRateLimiting(RateLimiterExtensions.PostLike)]
    public async Task<ActionResult<PostLikeResponse>> Unlike(
        Guid id,
        CancellationToken ct) =>
        Ok(await posts.SetLikeAsync(CurrentUserId, id, liked: false, ct));

    [HttpDelete("posts/{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        await posts.DeleteAsync(CurrentUserId, id, ct);
        return NoContent();
    }

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
