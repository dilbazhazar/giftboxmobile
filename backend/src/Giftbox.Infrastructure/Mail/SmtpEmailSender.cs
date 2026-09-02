using System.Net;
using System.Net.Mail;
using Giftbox.Application.Abstractions;
using Giftbox.Infrastructure.Auth;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Giftbox.Infrastructure.Mail;

/// <summary>
/// One email, through the mail server this project already runs.
/// </summary>
/// <remarks>
/// Used for exactly one thing today: telling a banned person why. It speaks
/// STARTTLS on 587 because <see cref="SmtpClient"/> cannot do implicit TLS on
/// 465 — a limitation, and an acceptable one for a message a minute.
/// <para>
/// The framework sets Date and Message-ID itself, which matters here more
/// than usual: this very mail server's amavis refuses a message without a
/// Date header, a lesson that cost one bounced test earlier in this
/// project's life.
/// </para>
/// </remarks>
public sealed class SmtpEmailSender(
    IOptions<SmtpOptions> options,
    ILogger<SmtpEmailSender> logger) : IEmailSender
{
    private readonly SmtpOptions _options = options.Value;

    public async Task SendAsync(
        string to,
        string subject,
        string body,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(_options.Host))
        {
            // Configured off is a state, not a failure: the ban that asked
            // for this mail has already happened and must stand.
            logger.LogWarning("SMTP is not configured; mail to {To} not sent", to);
            return;
        }

        using var client = new SmtpClient(_options.Host, _options.Port)
        {
            EnableSsl = true,
            Credentials = new NetworkCredential(_options.Username, _options.Password),
        };

        using var message = new MailMessage(_options.From, to, subject, body)
        {
            BodyEncoding = System.Text.Encoding.UTF8,
            SubjectEncoding = System.Text.Encoding.UTF8,
        };

        await client.SendMailAsync(message, ct);
        logger.LogInformation("Mail sent to {To}: {Subject}", to, subject);
    }
}
