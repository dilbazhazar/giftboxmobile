using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

namespace Giftbox.Infrastructure.Auth;

public sealed class JwtOptions
{
    public const string SectionName = "Jwt";

    public string Issuer { get; set; } = "giftbox";
    public string Audience { get; set; } = "giftbox-app";

    /// <summary>Never committed; supplied through the environment.</summary>
    public string SigningKey { get; set; } = string.Empty;

    public int AccessTokenMinutes { get; set; } = 15;
    public int RefreshTokenDays { get; set; } = 30;
}

/// <summary>
/// Short-lived access tokens plus long-lived opaque refresh tokens.
/// </summary>
/// <remarks>
/// The refresh token is random bytes rather than a JWT: it carries no claims,
/// so it cannot be replayed for information, and only its SHA-256 is stored.
/// </remarks>
public sealed class JwtService : IJwtService
{
    private readonly JwtOptions _options;
    private readonly SymmetricSecurityKey _key;

    public JwtService(IOptions<JwtOptions> options)
    {
        _options = options.Value;
        if (_options.SigningKey.Length < 32)
        {
            throw new InvalidOperationException(
                "Jwt:SigningKey must be at least 32 characters. Set GIFTBOX_JWT_KEY.");
        }
        _key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_options.SigningKey));
    }

    public int AccessTokenLifetimeSeconds => _options.AccessTokenMinutes * 60;

    public TimeSpan RefreshTokenLifetime => TimeSpan.FromDays(_options.RefreshTokenDays);

    public string CreateAccessToken(User user)
    {
        var now = DateTime.UtcNow;
        var descriptor = new SecurityTokenDescriptor
        {
            Issuer = _options.Issuer,
            Audience = _options.Audience,
            NotBefore = now,
            Expires = now.AddMinutes(_options.AccessTokenMinutes),
            SigningCredentials = new SigningCredentials(
                _key,
                SecurityAlgorithms.HmacSha256),
            Subject = new ClaimsIdentity(
            [
                new Claim(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
                new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
                new Claim("username", user.Username)
                // No entitlement claim. It was here so authorization could
                // skip loading the user, and nothing ever read it — which is
                // the only reason it was harmless. A claim is a fifteen-minute
                // snapshot: anything that started trusting it would keep
                // serving premium to somebody who had cancelled, and would
                // withhold it from somebody who had just paid. Entitlement is
                // read from the database at the moment it is used.
            ])
        };

        return new JsonWebTokenHandler().CreateToken(descriptor);
    }

    public (string Token, string Hash) CreateRefreshToken()
    {
        var bytes = RandomNumberGenerator.GetBytes(64);
        var token = Convert.ToBase64String(bytes)
            .TrimEnd('=')
            .Replace('+', '-')
            .Replace('/', '_');
        return (token, Hash(token));
    }

    public string Hash(string refreshToken) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(refreshToken)));
}
