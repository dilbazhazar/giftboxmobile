using System.Buffers.Text;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Giftbox.Application.Abstractions;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Giftbox.Infrastructure.Ads;

public sealed class AdSsvOptions
{
    public const string SectionName = "Ads";

    /// <summary>
    /// Whether a reward may be paid without Google having confirmed it.
    /// </summary>
    /// <remarks>
    /// Off until the callback URL has actually been pasted into the AdMob
    /// console and a real callback has been seen arriving, because turning it
    /// on before that would mean no reward is ever paid and the only symptom
    /// would be a button that appears to do nothing.
    /// <para>
    /// Once it is on, the phone stops being a witness: the app can still say
    /// "this was watched", and the server will not believe it.
    /// </para>
    /// </remarks>
    public bool RequireVerification { get; set; }

    /// <summary>Where Google publishes the keys it signs callbacks with.</summary>
    /// <remarks>
    /// Configurable rather than a constant for two reasons. Google has moved
    /// this URL before. And a verifier whose key source cannot be pointed
    /// somewhere else is a verifier that can only be tested by hoping — this
    /// way the signature path can be exercised end to end against a key we
    /// generated, which is the only way to know the arithmetic is right
    /// before a real advert is ever watched.
    /// </remarks>
    public string KeysUrl { get; set; } =
        "https://gstatic.com/admob/reward/verifier-keys.json";

    /// <summary>How long the keys are held before refetching.</summary>
    public TimeSpan KeyCacheDuration { get; set; } = TimeSpan.FromHours(6);

    /// <summary>
    /// The shortest gap between two forced refetches.
    /// </summary>
    /// <remarks>
    /// An unknown key id triggers a refetch, and an unknown key id is also
    /// exactly what a flood of forged callbacks would look like. Without a
    /// floor, that flood becomes a request to Google's key server per forged
    /// callback, which is a denial of service we would be performing on
    /// ourselves.
    /// </remarks>
    public TimeSpan MinimumRefetchGap { get; set; } = TimeSpan.FromMinutes(5);
}

/// <summary>
/// Proves a rewarded-ad callback came from Google, or refuses it.
/// </summary>
/// <remarks>
/// Google signs the callback's own query string — everything from the first
/// parameter up to but not including <c>&amp;signature=</c> — with ECDSA over
/// SHA-256, using one of the keys published at
/// <see cref="AdSsvOptions.KeysUrl"/>. The bytes that are signed are the raw
/// query as it arrived: re-encoding it, or reading the parameters and putting
/// them back together, changes a character somewhere and the signature stops
/// matching. That is the single thing this class must not get wrong.
/// <para>
/// The signature is base64url and the encoded signature is DER — which is what
/// <c>DSASignatureFormat.Rfc3279DerSequence</c> means below, and why the
/// obvious <c>VerifyData(hash, signature)</c> overload silently fails: it
/// expects the raw r||s pair instead.
/// </para>
/// </remarks>
public sealed class AdSsvVerifier(
    IOptions<AdSsvOptions> options,
    IHttpClientFactory httpClientFactory,
    ILogger<AdSsvVerifier> logger) : IAdSsvVerifier
{
    private readonly AdSsvOptions _options = options.Value;
    private readonly SemaphoreSlim _keyLock = new(1, 1);

    private Dictionary<string, string> _keys = [];
    private DateTimeOffset _fetchedAt = DateTimeOffset.MinValue;

    public async Task<bool> VerifyAsync(
        string signedContent,
        string signature,
        string keyId,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(signature) ||
            string.IsNullOrWhiteSpace(keyId) ||
            string.IsNullOrWhiteSpace(signedContent))
        {
            return false;
        }

        if (!TryDecodeBase64Url(signature, out var der)) return false;

        var content = Encoding.UTF8.GetBytes(signedContent);

        if (await MatchesAsync(content, der, keyId, refresh: false, ct))
        {
            return true;
        }

        // Google rotates. A key id we have never seen is the expected outcome
        // the first time that happens, not an attack — one forced refetch
        // tells the two apart, and the floor in RefreshAsync keeps a flood of
        // forgeries from turning into a flood of key fetches.
        return await MatchesAsync(content, der, keyId, refresh: true, ct);
    }

    private async Task<bool> MatchesAsync(
        byte[] content,
        byte[] signature,
        string keyId,
        bool refresh,
        CancellationToken ct)
    {
        var keys = await KeysAsync(refresh, ct);
        if (!keys.TryGetValue(keyId, out var pem)) return false;

        try
        {
            using var ecdsa = ECDsa.Create();
            ecdsa.ImportFromPem(pem);

            return ecdsa.VerifyData(
                content,
                signature,
                HashAlgorithmName.SHA256,
                DSASignatureFormat.Rfc3279DerSequence);
        }
        catch (CryptographicException e)
        {
            logger.LogWarning(e, "Unreadable AdMob verifier key {KeyId}.", keyId);
            return false;
        }
    }

    private async Task<Dictionary<string, string>> KeysAsync(
        bool refresh,
        CancellationToken ct)
    {
        var age = DateTimeOffset.UtcNow - _fetchedAt;

        var stale = age > _options.KeyCacheDuration;
        var forced = refresh && age > _options.MinimumRefetchGap;

        if (_keys.Count > 0 && !stale && !forced) return _keys;

        await _keyLock.WaitAsync(ct);
        try
        {
            // Checked again inside the lock: while this request was waiting,
            // the one holding the lock may already have done the fetch.
            age = DateTimeOffset.UtcNow - _fetchedAt;
            if (_keys.Count > 0 &&
                age <= _options.KeyCacheDuration &&
                !(refresh && age > _options.MinimumRefetchGap))
            {
                return _keys;
            }

            var http = httpClientFactory.CreateClient(nameof(AdSsvVerifier));
            var json = await http.GetStringAsync(_options.KeysUrl, ct);

            var fetched = Parse(json);
            if (fetched.Count > 0)
            {
                _keys = fetched;
                _fetchedAt = DateTimeOffset.UtcNow;
            }

            return _keys;
        }
        catch (Exception e) when (e is HttpRequestException or JsonException)
        {
            // Keeping the old keys is right: a key server that is briefly
            // unreachable should not turn every legitimate callback into a
            // refusal, and Google retries anyway.
            logger.LogWarning(e, "Could not fetch AdMob verifier keys.");
            return _keys;
        }
        finally
        {
            _keyLock.Release();
        }
    }

    /// <summary>
    /// `{"keys":[{"keyId":123,"pem":"-----BEGIN PUBLIC KEY-----\n..."}]}`
    /// </summary>
    private static Dictionary<string, string> Parse(string json)
    {
        using var document = JsonDocument.Parse(json);

        var keys = new Dictionary<string, string>(StringComparer.Ordinal);

        if (!document.RootElement.TryGetProperty("keys", out var array) ||
            array.ValueKind != JsonValueKind.Array)
        {
            return keys;
        }

        foreach (var entry in array.EnumerateArray())
        {
            if (!entry.TryGetProperty("keyId", out var id) ||
                !entry.TryGetProperty("pem", out var pem))
            {
                continue;
            }

            // The id arrives as a number in the document and as a string in
            // the query. Compared as text, because that is what the callback
            // gives us and a round trip through long is one more place to be
            // wrong about a value we never do arithmetic on.
            var name = id.ValueKind == JsonValueKind.Number
                ? id.GetRawText()
                : id.GetString();

            if (!string.IsNullOrEmpty(name) && pem.GetString() is { } text)
            {
                keys[name] = text;
            }
        }

        return keys;
    }

    /// <summary>base64url, with the padding Google leaves off.</summary>
    private static bool TryDecodeBase64Url(string value, out byte[] bytes)
    {
        var padded = value.Replace('-', '+').Replace('_', '/');
        padded = (padded.Length % 4) switch
        {
            2 => padded + "==",
            3 => padded + "=",
            0 => padded,
            _ => padded + "==="
        };

        bytes = [];
        var buffer = new byte[Base64.GetMaxDecodedFromUtf8Length(padded.Length)];

        if (!Convert.TryFromBase64String(padded, buffer, out var written))
        {
            return false;
        }

        bytes = buffer[..written];
        return true;
    }
}
