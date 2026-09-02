using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Google.Apis.Auth.OAuth2;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Giftbox.Infrastructure.Push;

public sealed class FirebaseOptions
{
    public const string SectionName = "Firebase";

    /// <summary>
    /// Path to the service-account JSON Firebase issues.
    /// </summary>
    /// <remarks>
    /// A file rather than an inline value: it is a private key, it belongs in
    /// a mounted secret, and a multi-line PEM inside an environment variable
    /// is a thing that arrives corrupted.
    /// </remarks>
    public string? ServiceAccountPath { get; set; }

    /// <summary>The Firebase project id, as it appears in the console.</summary>
    public string? ProjectId { get; set; }
}

/// <summary>
/// Sends push through Firebase Cloud Messaging.
/// </summary>
/// <remarks>
/// The HTTP v1 API, which wants an OAuth token minted from a service account
/// rather than the old server key. One request per device, because v1 removed
/// the multicast endpoint.
/// <para>
/// The payload carries a <c>notification</c> block as well as <c>data</c>.
/// Data-only was tried first, to keep the wording on the client as everywhere
/// else in this system — but it does not survive iOS: a data-only message
/// draws nothing, and once the app has been closed it is not even guaranteed
/// to be delivered. A notification that only arrives while the app is open is
/// not a notification.
/// </para>
/// <para>
/// So the device says what language it reads when it registers, the block is
/// written in that language, and the <c>data</c> beside it still carries the
/// type and the ids so a tap lands on the right screen.
/// </para>
/// <para>
/// Unconfigured, this does nothing and says so once. Push is the last thing to
/// be set up and the first thing to be missing on a fresh environment; the app
/// must not fall over because of it.
/// </para>
/// </remarks>
public sealed class FirebasePushSender(
    IOptions<FirebaseOptions> options,
    IDeviceTokenRepository devices,
    IUserRepository users,
    IHttpClientFactory httpClientFactory,
    ILogger<FirebasePushSender> logger) : IPushSender
{
    private readonly FirebaseOptions _options = options.Value;
    private GoogleCredential? _credential;
    private bool _warned;

    public Task SendAsync(
        Guid recipientId,
        NotificationType type,
        Guid actorId,
        Guid? targetId,
        CancellationToken ct,
        string? detail = null) =>
        DeliverAsync(
            recipientId,
            actorId,
            // Everything of one type stacks together: five likes are one pile
            // to be swiped away, not five. Messages group by thread instead —
            // see SendMessageAsync.
            group: type.ToString().ToUpperInvariant(),
            data: new Dictionary<string, string>
            {
                ["type"] = type.ToString().ToUpperInvariant(),
                ["actorId"] = actorId.ToString(),
                ["targetId"] = targetId?.ToString() ?? string.Empty
            },
            wording: (actorName, language) =>
                PushWording.For(type, actorName, language, detail),
            ct);

    public Task SendMessageAsync(
        Guid recipientId,
        Guid senderId,
        Guid conversationId,
        string? text,
        CancellationToken ct) =>
        DeliverAsync(
            recipientId,
            senderId,
            // One pile per conversation, the way a messenger is read. Grouping
            // these by type instead would put six people's messages under a
            // single heading, which is the opposite of useful.
            group: conversationId.ToString(),
            data: new Dictionary<string, string>
            {
                ["type"] = MessageType,
                ["actorId"] = senderId.ToString(),
                ["targetId"] = conversationId.ToString()
            },
            wording: (senderName, language) =>
                PushWording.ForMessage(senderName, text, language),
            ct);

    /// <summary>The part both kinds of push have in common.</summary>
    /// <remarks>
    /// Which is nearly all of it: find out who did the thing, mint a token, and
    /// write to every device this person has. Only the words and the grouping
    /// differ, and both arrive as arguments.
    /// </remarks>
    private async Task DeliverAsync(
        Guid recipientId,
        Guid actorId,
        string group,
        Dictionary<string, string> data,
        Func<string, string, (string Title, string Body)> wording,
        CancellationToken ct)
    {
        var credential = await CredentialAsync(ct);
        if (credential is null || string.IsNullOrWhiteSpace(_options.ProjectId))
        {
            return;
        }

        var tokens = await devices.ForUserAsync(recipientId, ct);
        if (tokens.Count == 0) return;

        // The banner names whoever did it, so the name has to be looked up —
        // an id in a notification tells the reader nothing.
        var actor = await users.FindByIdAsync(actorId, ct);
        var actorName = actor?.DisplayName is { Length: > 0 } name
            ? name
            : actor?.Username ?? string.Empty;

        string accessToken;
        try
        {
            accessToken = await credential.UnderlyingCredential
                .GetAccessTokenForRequestAsync(cancellationToken: ct);
        }
        catch (Exception e)
        {
            logger.LogError(e, "Could not mint a Firebase access token.");
            return;
        }

        var client = httpClientFactory.CreateClient(nameof(FirebasePushSender));
        var url = $"https://fcm.googleapis.com/v1/projects/{_options.ProjectId}/messages:send";

        foreach (var device in tokens)
        {
            var (title, text) = wording(actorName, device.Language);
            await PostOneAsync(
                client, url, accessToken, device.Token, title, text, data, group, ct);
        }
    }

    /// <summary>One banner to one device, words supplied by the caller —
    /// the announcement fan-out's unit of work.</summary>
    public async Task<bool> SendRawAsync(
        string deviceToken,
        string title,
        string body,
        IReadOnlyDictionary<string, string> data,
        CancellationToken ct)
    {
        var credential = await CredentialAsync(ct);
        if (credential is null || string.IsNullOrWhiteSpace(_options.ProjectId))
        {
            return false;
        }

        string accessToken;
        try
        {
            // Cached inside the credential and refreshed near expiry, so a
            // fan-out calling this per device does not mint per device.
            accessToken = await credential.UnderlyingCredential
                .GetAccessTokenForRequestAsync(cancellationToken: ct);
        }
        catch (Exception e)
        {
            logger.LogError(e, "Could not mint a Firebase access token.");
            return false;
        }

        var client = httpClientFactory.CreateClient(nameof(FirebasePushSender));
        var url = $"https://fcm.googleapis.com/v1/projects/{_options.ProjectId}/messages:send";

        return await PostOneAsync(
            client, url, accessToken, deviceToken, title, body,
            data, "announcement", ct);
    }

    private async Task<bool> PostOneAsync(
        HttpClient client,
        string url,
        string accessToken,
        string deviceToken,
        string title,
        string text,
        IReadOnlyDictionary<string, string> data,
        string group,
        CancellationToken ct)
    {
        var body = JsonSerializer.Serialize(new
        {
            message = new
            {
                token = deviceToken,
                // Drawn by the operating system, in the language this
                // device said it reads.
                notification = new { title, body = text },
                // Strings only: FCM refuses a data payload with any other
                // kind of value, and does so per-message at send time.
                // This is what a tap is routed by.
                data,
                apns = new
                {
                    headers = new Dictionary<string, string>
                    {
                        ["apns-priority"] = "10"
                    },
                    payload = new
                    {
                        aps = new Dictionary<string, object>
                        {
                            ["sound"] = "default",
                            // Notifications sharing a thread-id collapse
                            // into one stack the reader can expand. iOS
                            // does this on its own; it only needs to be
                            // told what belongs together.
                            ["thread-id"] = group,
                            // Lets a Notification Service Extension rewrite
                            // the banner before it is shown, which is what
                            // attaching the sender's picture will need.
                            // Harmless until then: with no extension
                            // installed iOS shows the payload as sent.
                            ["mutable-content"] = 1
                        }
                    }
                },
                android = new
                {
                    priority = "HIGH",
                    notification = new
                    {
                        // Android 8 and up drop a notification with no
                        // channel, silently. This is the channel the app
                        // creates on first run.
                        channel_id = "giftbox_default",
                        // Same tag replaces rather than stacks. Six
                        // messages from one person become one line showing
                        // the latest, instead of six lines to dismiss.
                        tag = group
                    }
                }
            }
        });

        using var request = new HttpRequestMessage(HttpMethod.Post, url)
        {
            Content = new StringContent(body, Encoding.UTF8, "application/json")
        };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);

        try
        {
            var response = await client.SendAsync(request, ct);
            if (response.IsSuccessStatusCode) return true;

            // A token that is gone stays gone. Leaving it in the table
            // means every future notification pays for a request that
            // cannot succeed.
            if (response.StatusCode is System.Net.HttpStatusCode.NotFound
                or System.Net.HttpStatusCode.BadRequest)
            {
                logger.LogInformation("Dropping a Firebase token FCM refused.");
                await devices.RemoveAsync(deviceToken, ct);
                return false;
            }

            logger.LogWarning(
                "FCM refused a push: {Status}",
                response.StatusCode);
            return false;
        }
        catch (Exception e) when (e is not OperationCanceledException)
        {
            logger.LogError(e, "Could not reach FCM.");
            return false;
        }
    }

    /// <summary>What a message push calls itself on the wire.</summary>
    /// <remarks>
    /// Deliberately not a <see cref="NotificationType"/>: that enum is the list
    /// of things that earn a row in the notification list, and a message does
    /// not. Adding a value to it to satisfy this would put every message in the
    /// bell as a side effect.
    /// </remarks>
    public const string MessageType = "MESSAGE";

    private async Task<GoogleCredential?> CredentialAsync(CancellationToken ct)
    {
        if (_credential is not null) return _credential;

        var path = _options.ServiceAccountPath;
        if (string.IsNullOrWhiteSpace(path) || !File.Exists(path))
        {
            if (!_warned)
            {
                _warned = true;
                logger.LogWarning(
                    "Firebase is not configured; push is off. In-app notifications are unaffected.");
            }
            return null;
        }

        try
        {
            await using var stream = File.OpenRead(path);
            _credential = (await GoogleCredential.FromStreamAsync(stream, ct))
                .CreateScoped("https://www.googleapis.com/auth/firebase.messaging");
            return _credential;
        }
        catch (Exception e)
        {
            logger.LogError(e, "Could not read the Firebase service account.");
            return null;
        }
    }
}
