using System.Security.Cryptography;
using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Contracts;

namespace Giftbox.Application.Admin;

/// <summary>Letting an administrator in, and nobody else.</summary>
/// <remarks>
/// A different door from the app entirely: username and password instead of
/// Google or Apple, a different token audience, and a table the app's own
/// queries never touch. The panel's token cannot call app endpoints and an
/// app token cannot call the panel's — the audiences make each other's
/// tokens worthless, which is the point of having two.
/// <para>
/// One deliberately vague error. "Wrong password" and "no such admin" are
/// the same sentence here, because the difference is a gift to whoever is
/// enumerating usernames.
/// </para>
/// </remarks>
public sealed class AdminAuthService(
    IAdminRepository admins,
    IAdminTokenIssuer tokens,
    IUnitOfWork unitOfWork)
{
    public async Task<AdminLoginResponse> LoginAsync(
        string username,
        string password,
        CancellationToken ct)
    {
        var admin = await admins.FindByUsernameAsync(username.Trim(), ct);

        // Verified even when the admin does not exist, against a fixed dummy
        // hash, so a missing username costs the same milliseconds as a wrong
        // password. Timing is an answer too, if you let it be.
        var hash = admin?.PasswordHash ?? DummyHash;
        var valid = Verify(password, hash) && admin is not null;

        if (!valid)
        {
            throw AppException.Unauthorized(ErrorCodes.Unauthorized);
        }

        admin!.LastLoginAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        var (token, expiresIn) = tokens.Issue(admin.Id, admin.Username);
        return new AdminLoginResponse(token, expiresIn, admin.Username);
    }

    /// <summary>`pbkdf2-sha256$iterations$salt$hash`, all base64.</summary>
    public static string Hash(string password, int iterations = 210_000)
    {
        var salt = RandomNumberGenerator.GetBytes(16);
        var key = Rfc2898DeriveBytes.Pbkdf2(
            password, salt, iterations, HashAlgorithmName.SHA256, 32);
        return $"pbkdf2-sha256${iterations}${Convert.ToBase64String(salt)}$" +
               Convert.ToBase64String(key);
    }

    public static bool Verify(string password, string stored)
    {
        var parts = stored.Split('$');
        if (parts.Length != 4 || parts[0] != "pbkdf2-sha256") return false;
        if (!int.TryParse(parts[1], out var iterations)) return false;

        byte[] salt, expected;
        try
        {
            salt = Convert.FromBase64String(parts[2]);
            expected = Convert.FromBase64String(parts[3]);
        }
        catch (FormatException)
        {
            return false;
        }

        var actual = Rfc2898DeriveBytes.Pbkdf2(
            password, salt, iterations, HashAlgorithmName.SHA256, expected.Length);

        return CryptographicOperations.FixedTimeEquals(actual, expected);
    }

    /// <summary>A real hash of nothing in particular, for the timing decoy.</summary>
    private static readonly string DummyHash = Hash("decoy-not-a-password");
}

/// <summary>Mints the panel's own tokens. Lives with the other JWT code.</summary>
public interface IAdminTokenIssuer
{
    (string Token, int ExpiresInSeconds) Issue(Guid adminId, string username);
}
