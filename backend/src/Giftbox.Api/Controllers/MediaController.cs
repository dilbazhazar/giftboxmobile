using System.Security.Claims;
using Giftbox.Application.Errors;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/media")]
public sealed class MediaController(MediaAppService media) : ControllerBase
{
    public record UploadSessionRequest(string Type);

    /// <summary>Reserves a media row and returns where to send the bytes.</summary>
    [HttpPost("upload-session")]
    [EnableRateLimiting("media-upload")]
    public async Task<ActionResult<MediaUploadSessionResponse>> CreateSession(
        UploadSessionRequest request,
        CancellationToken ct) =>
        Ok(await media.CreateUploadSessionAsync(CurrentUserId, request.Type, ct));

    /// <summary>
    /// Receives the bytes for a reserved row.
    /// </summary>
    /// <remarks>
    /// Streamed straight to storage rather than buffered: an eight-megabyte
    /// photo has no business sitting in managed memory on its way past.
    /// </remarks>
    [HttpPut("{id:guid}/content")]
    [EnableRateLimiting("media-upload")]
    [RequestSizeLimit(12 * 1024 * 1024)]
    public async Task<ActionResult<MediaResponse>> Upload(
        Guid id,
        CancellationToken ct)
    {
        var length = Request.ContentLength ?? 0;
        return Ok(
            await media.UploadAsync(
                CurrentUserId,
                id,
                Request.Body,
                length,
                Request.ContentType,
                ct));
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        await media.DeleteAsync(CurrentUserId, id, ct);
        return NoContent();
    }

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
