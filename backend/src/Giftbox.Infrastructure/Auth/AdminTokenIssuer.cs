using System.Security.Claims;
using System.Text;
using Giftbox.Application.Admin;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

namespace Giftbox.Infrastructure.Auth;

/// <summary>Mints the management panel's tokens.</summary>
/// <remarks>
/// Same signing key as the app, different audience — <c>giftbox-admin</c> —
/// which is what makes the two token populations worthless to each other: the
/// app's bearer middleware refuses this audience and the panel's refuses the
/// app's. Twelve hours and no refresh token, because an admin session that
/// outlives a working day is an admin session someone forgot on a machine.
/// </remarks>
public sealed class AdminTokenIssuer(IOptions<JwtOptions> options) : IAdminTokenIssuer
{
    public const string Audience = "giftbox-admin";
    private static readonly TimeSpan Lifetime = TimeSpan.FromHours(12);

    private readonly JwtOptions _options = options.Value;

    public (string Token, int ExpiresInSeconds) Issue(Guid adminId, string username)
    {
        var key = new SymmetricSecurityKey(
            Encoding.UTF8.GetBytes(_options.SigningKey));

        var token = new JsonWebTokenHandler().CreateToken(
            new SecurityTokenDescriptor
            {
                Issuer = _options.Issuer,
                Audience = Audience,
                Expires = DateTime.UtcNow.Add(Lifetime),
                Claims = new Dictionary<string, object>
                {
                    ["sub"] = adminId.ToString(),
                    [ClaimTypes.Name] = username,
                    ["role"] = "admin",
                },
                SigningCredentials = new SigningCredentials(
                    key, SecurityAlgorithms.HmacSha256),
            });

        return (token, (int)Lifetime.TotalSeconds);
    }
}

/// <summary>SMTP, through the mail server this project already runs.</summary>
/// <remarks>
/// Plain <see cref="System.Net.Mail.SmtpClient"/> over implicit TLS is not
/// supported, so this speaks to port 587 with STARTTLS. Credentials arrive
/// from the environment and exist nowhere in the repository. Anything sent
/// from here must carry a Date and Message-ID — the server's own amavis
/// refuses mail without them, a lesson that cost one bounced test.
/// </remarks>
public sealed class SmtpOptions
{
    public const string SectionName = "Smtp";

    public string Host { get; set; } = string.Empty;
    public int Port { get; set; } = 587;
    public string Username { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string From { get; set; } = string.Empty;
}
