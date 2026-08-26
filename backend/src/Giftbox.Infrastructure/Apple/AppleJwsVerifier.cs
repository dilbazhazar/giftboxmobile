using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Text.Json;
using Giftbox.Application.Abstractions;

namespace Giftbox.Infrastructure.Apple;

/// <summary>
/// Checks that a StoreKit 2 payload was really signed by Apple.
/// </summary>
/// <remarks>
/// This is the entire security model of purchases, so it is worth being plain
/// about what it does and why it needs no secrets.
/// <para>
/// Everything Apple says about a purchase — the transaction the app hands
/// over, the notification their servers post to ours — arrives as a JWS whose
/// header carries the certificate chain that signed it. Verification is:
/// the chain must end at Apple's root (pinned below, not fetched), the leaf
/// must carry Apple's receipt-signing marker so a valid but unrelated Apple
/// certificate cannot vouch for a purchase, and the signature must check out
/// against the leaf's key. Anyone can *decode* a JWS; only Apple can produce
/// one that passes this, and no API key or shared secret is involved.
/// </para>
/// <para>
/// The root is pinned rather than taken from the machine's trust store
/// because the question is not "is this certificate trusted" but "is this
/// certificate Apple's" — a machine store with one extra CA in it would
/// happily answer yes to the wrong question.
/// </para>
/// </remarks>
public sealed class AppleJwsVerifier : IAppleTransactionVerifier
{
    /// <summary>
    /// Apple Root CA - G3, DER, base64. Fetched from
    /// https://www.apple.com/certificateauthority/ and checked against the
    /// published fingerprint B5:2C:B0:2F:D5:67:E0:35:9F:E8:FA:4D:4C:41:03:79:70:FE:01:B0.
    /// Valid to 2039.
    /// </summary>
    private const string AppleRootB64 =
        "MIICQzCCAcmgAwIBAgIILcX8iNLFS5UwCgYIKoZIzj0EAwMwZzEbMBkGA1UEAwwS" +
        "QXBwbGUgUm9vdCBDQSAtIEczMSYwJAYDVQQLDB1BcHBsZSBDZXJ0aWZpY2F0aW9u" +
        "IEF1dGhvcml0eTETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMwHhcN" +
        "MTQwNDMwMTgxOTA2WhcNMzkwNDMwMTgxOTA2WjBnMRswGQYDVQQDDBJBcHBsZSBS" +
        "b290IENBIC0gRzMxJjAkBgNVBAsMHUFwcGxlIENlcnRpZmljYXRpb24gQXV0aG9y" +
        "aXR5MRMwEQYDVQQKDApBcHBsZSBJbmMuMQswCQYDVQQGEwJVUzB2MBAGByqGSM49" +
        "AgEGBSuBBAAiA2IABJjpLz1AcqTtkyJygRMc3RCV8cWjTnHcFBbZDuWmBSp3ZHtf" +
        "TjjTuxxEtX/1H7YyYl3J6YRbTzBPEVoA/VhYDKX1DyxNB0cTddqXl5dvMVztK517" +
        "IDvYuVTZXpmkOlEKMaNCMEAwHQYDVR0OBBYEFLuw3qFYM4iapIqZ3r6966/ayySr" +
        "MA8GA1UdEwEB/wQFMAMBAf8wDgYDVR0PAQH/BAQDAgEGMAoGCCqGSM49BAMDA2gA" +
        "MGUCMQCD6cHEFl4aXTQY2e3v9GwOAEZLuN+yRhHFD/3meoyhpmvOwgPUnPWTxnS4" +
        "at+qIxUCMG1mihDK1A3UT82NQz60imOlM27jbdoXt2QfyFMm+YhidDkLF1vLUagM" +
        "6BgD56KyKA==";

    /// <summary>
    /// The extension Apple puts on certificates allowed to sign receipts.
    /// Without this check, any leaf that chains to Apple's root — a WWDR
    /// developer certificate, say — could sign a "purchase".
    /// </summary>
    private const string ReceiptSigningOid = "1.2.840.113635.100.6.11.1";

    private static readonly X509Certificate2 Root =
        X509CertificateLoader.LoadCertificate(Convert.FromBase64String(AppleRootB64));

    /// <summary>
    /// Verifies the JWS and returns its payload, or null when anything at all
    /// is wrong with it.
    /// </summary>
    /// <remarks>
    /// Null rather than a reason, on purpose: the caller turns every failure
    /// into the same 400, because a verifier that explains which check a
    /// forgery failed is a debugging aid for the forger.
    /// </remarks>
    public JsonDocument? Verify(string jws)
    {
        try
        {
            var parts = jws.Split('.');
            if (parts.Length != 3) return null;

            using var header = JsonDocument.Parse(FromBase64Url(parts[0]));

            if (!header.RootElement.TryGetProperty("alg", out var alg) ||
                alg.GetString() != "ES256")
            {
                return null;
            }

            if (!header.RootElement.TryGetProperty("x5c", out var x5c) ||
                x5c.GetArrayLength() < 2)
            {
                return null;
            }

            var chain = x5c.EnumerateArray()
                .Select(c => X509CertificateLoader.LoadCertificate(
                    Convert.FromBase64String(c.GetString()!)))
                .ToList();

            var leaf = chain[0];

            if (!ChainsToPinnedRoot(leaf, chain.Skip(1)))
            {
                return null;
            }

            if (!leaf.Extensions.Cast<X509Extension>()
                    .Any(e => e.Oid?.Value == ReceiptSigningOid))
            {
                return null;
            }

            using var key = leaf.GetECDsaPublicKey();
            if (key is null) return null;

            var signed = Encoding.ASCII.GetBytes(parts[0] + "." + parts[1]);
            var signature = FromBase64Url(parts[2]);

            if (!key.VerifyData(signed, signature, HashAlgorithmName.SHA256))
            {
                return null;
            }

            return JsonDocument.Parse(FromBase64Url(parts[1]));
        }
        catch
        {
            // Malformed base64, a certificate that will not parse, an absent
            // field — all of them are the same answer.
            return null;
        }
    }

    private static bool ChainsToPinnedRoot(
        X509Certificate2 leaf,
        IEnumerable<X509Certificate2> intermediates)
    {
        using var chain = new X509Chain();
        chain.ChainPolicy.TrustMode = X509ChainTrustMode.CustomRootTrust;
        chain.ChainPolicy.CustomTrustStore.Add(Root);
        foreach (var cert in intermediates)
        {
            chain.ChainPolicy.ExtraStore.Add(cert);
        }
        // Apple's chain does not carry CRL endpoints our container can be
        // relied on to reach; the pin plus validity dates are the check.
        chain.ChainPolicy.RevocationMode = X509RevocationMode.NoCheck;

        return chain.Build(leaf);
    }

    private static byte[] FromBase64Url(string value)
    {
        var s = value.Replace('-', '+').Replace('_', '/');
        return Convert.FromBase64String(
            s.PadRight(s.Length + (4 - s.Length % 4) % 4, '='));
    }
}
