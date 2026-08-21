using System.Security.Claims;
using Giftbox.Api.Extensions;
using Giftbox.Application.Errors;
using Giftbox.Application.Messages;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1")]
public sealed class MessagesController(MessageService messages) : ControllerBase
{
    /// <summary>Threads in the caller's inbox, most recent first.</summary>
    [HttpGet("conversations")]
    public async Task<ActionResult<ConversationListResponse>> Inbox(
        [FromQuery] int limit = 30,
        [FromQuery] DateTimeOffset? before = null,
        CancellationToken ct = default) =>
        Ok(await messages.InboxAsync(
            CurrentUserId,
            Math.Clamp(limit, 1, 50),
            before,
            ct));

    /// <summary>
    /// The thread with one person, opened empty if it does not exist yet.
    /// </summary>
    [HttpGet("conversations/with/{userId:guid}")]
    public async Task<ActionResult<ConversationResponse>> WithUser(
        Guid userId,
        CancellationToken ct) =>
        Ok(await messages.WithUserAsync(CurrentUserId, userId, ct));

    /// <summary>Threads waiting for the caller to accept or refuse.</summary>
    [HttpGet("conversations/requests")]
    public async Task<ActionResult<ConversationListResponse>> Requests(
        CancellationToken ct) =>
        Ok(await messages.RequestsAsync(CurrentUserId, ct));

    /// <summary>
    /// A page of history, walking backwards from <paramref name="before"/>.
    /// </summary>
    [HttpGet("conversations/{id:guid}/messages")]
    public async Task<ActionResult<MessagePageResponse>> History(
        Guid id,
        [FromQuery] int limit = 40,
        [FromQuery] Guid? before = null,
        CancellationToken ct = default) =>
        Ok(await messages.HistoryAsync(
            CurrentUserId,
            id,
            Math.Clamp(limit, 1, 100),
            before,
            ct));

    /// <summary>Sends into an existing thread.</summary>
    [HttpPost("conversations/{id:guid}/messages")]
    [EnableRateLimiting(RateLimiterExtensions.MessageSend)]
    public async Task<ActionResult<SendMessageResponse>> Send(
        Guid id,
        SendMessageRequest request,
        CancellationToken ct) =>
        Ok(await messages.SendAsync(CurrentUserId, id, request, ct));

    /// <summary>
    /// Sends to a person, opening the thread if there is not one yet.
    /// </summary>
    /// <remarks>
    /// Addressed by user rather than by thread so the first message needs no
    /// "create conversation" call: two quick taps of send would otherwise race
    /// into two threads with the same person.
    /// </remarks>
    [HttpPost("messages")]
    [EnableRateLimiting(RateLimiterExtensions.MessageSend)]
    public async Task<ActionResult<SendMessageResponse>> SendToUser(
        SendMessageRequest request,
        CancellationToken ct) =>
        Ok(await messages.SendAsync(CurrentUserId, null, request, ct));

    /// <summary>Sets or clears the caller's reaction to a message.</summary>
    [HttpPut("messages/{id:guid}/reaction")]
    public async Task<ActionResult<MessageResponse>> React(
        Guid id,
        SetReactionRequest request,
        CancellationToken ct) =>
        Ok(await messages.ReactAsync(CurrentUserId, id, request.Emoji, ct));

    [HttpDelete("messages/{id:guid}/reaction")]
    public async Task<ActionResult<MessageResponse>> Unreact(
        Guid id,
        CancellationToken ct) =>
        Ok(await messages.ReactAsync(CurrentUserId, id, null, ct));

    /// <summary>
    /// Empties a thread for the caller only, changing nothing for the other
    /// person.
    /// </summary>
    [HttpDelete("conversations/{id:guid}")]
    public async Task<IActionResult> Clear(Guid id, CancellationToken ct)
    {
        await messages.ClearAsync(CurrentUserId, id, ct);
        return NoContent();
    }

    /// <summary>Threads the caller has refused — the privacy screen's list.</summary>
    [HttpGet("conversations/refused")]
    public async Task<ActionResult<ConversationListResponse>> Refused(
        CancellationToken ct) =>
        Ok(await messages.RefusedAsync(CurrentUserId, ct));

    /// <summary>Lifts a refusal, letting the other person write again.</summary>
    [HttpPost("conversations/{id:guid}/rematch")]
    public async Task<ActionResult<ConversationResponse>> Rematch(
        Guid id,
        CancellationToken ct) =>
        Ok(await messages.RematchAsync(CurrentUserId, id, ct));

    /// <summary>
    /// Empties the thread and withdraws the permission that opened it.
    /// </summary>
    [HttpPost("conversations/{id:guid}/unmatch")]
    public async Task<IActionResult> Unmatch(Guid id, CancellationToken ct)
    {
        await messages.UnmatchAsync(CurrentUserId, id, ct);
        return NoContent();
    }

    [HttpPost("conversations/{id:guid}/read")]
    public async Task<ActionResult<ConversationResponse>> Read(
        Guid id,
        ReadReceiptRequest? request,
        CancellationToken ct) =>
        Ok(await messages.MarkReadAsync(CurrentUserId, id, request?.Until, ct));

    [HttpPost("conversations/{id:guid}/accept")]
    public async Task<ActionResult<ConversationResponse>> Accept(
        Guid id,
        CancellationToken ct) =>
        Ok(await messages.AcceptAsync(CurrentUserId, id, ct));

    /// <summary>Refuses a request. The sender is not told.</summary>
    [HttpPost("conversations/{id:guid}/decline")]
    public async Task<IActionResult> Decline(Guid id, CancellationToken ct)
    {
        await messages.DeclineAsync(CurrentUserId, id, ct);
        return NoContent();
    }

    [HttpGet("users/me/message-preferences")]
    public async Task<ActionResult<MessagePreferencesResponse>> Preferences(
        CancellationToken ct) =>
        Ok(await messages.PreferencesAsync(CurrentUserId, ct));

    [HttpPut("users/me/message-preferences")]
    public async Task<ActionResult<MessagePreferencesResponse>> SetPreferences(
        UpdateMessagePreferencesRequest request,
        CancellationToken ct) =>
        Ok(await messages.SetPreferencesAsync(CurrentUserId, request.Policy, ct));

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
