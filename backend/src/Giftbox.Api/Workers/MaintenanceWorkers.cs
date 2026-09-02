using Giftbox.Application.Abstractions;
using Microsoft.Extensions.Options;

namespace Giftbox.Api.Workers;

/// <summary>
/// Base for the periodic jobs.
/// </summary>
/// <remarks>
/// One failed pass must never take the worker down with it: these run for the
/// life of the process, and a transient database blip at three in the morning
/// should cost one skipped cycle, not every cycle after it.
/// </remarks>
public abstract class PeriodicWorker(
    IServiceProvider services,
    ILogger logger,
    TimeSpan interval) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        // A short wait first: starting up is the busiest the process ever is,
        // and maintenance has no reason to compete with it.
        await Task.Delay(TimeSpan.FromSeconds(30), stoppingToken);

        using var timer = new PeriodicTimer(interval);
        do
        {
            try
            {
                await using var scope = services.CreateAsyncScope();
                await RunAsync(scope.ServiceProvider, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "{Worker} pass failed", GetType().Name);
            }
        } while (await timer.WaitForNextTickAsync(stoppingToken));
    }

    protected abstract Task RunAsync(
        IServiceProvider scope,
        CancellationToken ct);
}

/// <summary>
/// Retires Giftboxes whose day is up.
/// </summary>
/// <remarks>
/// Nothing user-facing depends on this — every read already filters on the
/// expiry timestamp — so a missed pass is invisible. It exists so a row's
/// status is the truth rather than something the queries quietly correct.
/// </remarks>
public sealed class GiftboxExpiryWorker(
    IServiceProvider services,
    ILogger<GiftboxExpiryWorker> logger)
    : PeriodicWorker(services, logger, TimeSpan.FromMinutes(5))
{
    private readonly ILogger<GiftboxExpiryWorker> _logger = logger;

    protected override async Task RunAsync(
        IServiceProvider scope,
        CancellationToken ct)
    {
        var giftboxes = scope.GetRequiredService<IGiftboxRepository>();
        var expired = await giftboxes.ExpireDueAsync(ct);

        if (expired > 0)
        {
            _logger.LogInformation("Expired {Count} Giftboxes", expired);
        }
    }
}

/// <summary>
/// Reclaims image bytes nothing points at any more.
/// </summary>
/// <remarks>
/// Two kinds of orphan: an upload session whose bytes never arrived, and an
/// image that was deleted. Deleted rows are kept for a week before the file
/// goes, so a mistaken delete is recoverable for as long as it plausibly
/// matters, and the row is only dropped once the file is gone — the other
/// order would leave bytes on disk with nothing to find them by.
/// </remarks>
public sealed class MediaCleanupWorker(
    IServiceProvider services,
    ILogger<MediaCleanupWorker> logger)
    : PeriodicWorker(services, logger, TimeSpan.FromHours(1))
{
    private readonly ILogger<MediaCleanupWorker> _logger = logger;

    /// <summary>An upload that has not landed within this is not coming.</summary>
    private static readonly TimeSpan AbandonedAfter = TimeSpan.FromHours(24);

    private static readonly TimeSpan GraceAfterDelete = TimeSpan.FromDays(7);

    /// <summary>Bounded so one pass cannot monopolise the database.</summary>
    private const int BatchSize = 200;

    protected override async Task RunAsync(
        IServiceProvider scope,
        CancellationToken ct)
    {
        var media = scope.GetRequiredService<IMediaRepository>();
        var storage = scope.GetRequiredService<IMediaStorage>();
        var unitOfWork = scope.GetRequiredService<IUnitOfWork>();

        var now = DateTimeOffset.UtcNow;
        var reclaimable = await media.ReclaimableAsync(
            now - AbandonedAfter,
            now - GraceAfterDelete,
            BatchSize,
            ct);

        if (reclaimable.Count == 0) return;

        var removed = 0;
        foreach (var asset in reclaimable)
        {
            try
            {
                await storage.DeleteAsync(asset, ct);
                media.Remove(asset);
                removed++;
            }
            catch (Exception ex)
            {
                // The row stays, so the next pass tries again. Dropping it
                // here would strand the file with nothing referencing it.
                _logger.LogWarning(
                    ex,
                    "Could not reclaim media {MediaId}",
                    asset.Id);
            }
        }

        await unitOfWork.SaveChangesAsync(ct);
        _logger.LogInformation("Reclaimed {Count} media", removed);
    }
}

/// <summary>
/// Takes premium away from accounts whose subscription has run out.
/// </summary>
/// <remarks>
/// The backstop, not the mechanism. Renewals and cancellations normally
/// arrive as App Store server notifications and are applied on the spot; this
/// exists for the notification that never came — an outage on either side, a
/// subscription that lapsed while the endpoint was misconfigured. It waits
/// out <see cref="PurchaseService.Grace"/> past expiry because Apple retries
/// failed renewals for days, and revoking access faster than Apple gives up
/// on collecting would punish a flaky card harder than Apple does.
/// <para>
/// It only ever touches accounts that have subscription rows. Premium set by
/// hand for testing has none, and the worker has no business revoking what
/// it never granted.
/// </para>
/// </remarks>
public sealed class PremiumExpiryWorker(
    IServiceProvider services,
    ILogger<PremiumExpiryWorker> logger)
    : PeriodicWorker(services, logger, TimeSpan.FromHours(1))
{
    private readonly ILogger<PremiumExpiryWorker> _logger = logger;

    protected override async Task RunAsync(
        IServiceProvider scope,
        CancellationToken ct)
    {
        var subscriptions = scope.GetRequiredService<ISubscriptionRepository>();
        var unitOfWork = scope.GetRequiredService<IUnitOfWork>();

        var lapsed = await subscriptions.ExpiredPremiumAsync(
            DateTimeOffset.UtcNow - Giftbox.Application.Purchases.PurchaseService.Grace,
            ct);

        if (lapsed.Count == 0) return;

        foreach (var user in lapsed)
        {
            user.IsPremium = false;
            user.UpdatedAt = DateTimeOffset.UtcNow;
        }

        await unitOfWork.SaveChangesAsync(ct);
        _logger.LogInformation("Premium lapsed for {Count} accounts", lapsed.Count);
    }
}

/// <summary>
/// Delivers queued announcements, one FCM request per device.
/// </summary>
/// <remarks>
/// FCM's v1 API has no multicast, so an announcement to everyone is exactly a
/// loop over the device table — which is why it runs here and not inside the
/// admin's HTTP request. The loop is sequential on purpose: the scoped
/// DbContext behind the dead-token cleanup is not safe under parallel sends,
/// and at this fleet's size a sequential walk finishes in seconds. The OAuth
/// token is minted once per pass and cached inside the credential.
/// <para>
/// A row still marked Sending on pickup is an interrupted fan-out from a
/// restart; it is resumed from the top, and a device hearing the banner twice
/// is the accepted cost of nobody missing it.
/// </para>
/// </remarks>
public sealed class AnnouncementWorker(
    IServiceProvider services,
    ILogger<AnnouncementWorker> logger)
    : PeriodicWorker(services, logger, TimeSpan.FromMinutes(1))
{
    private readonly ILogger<AnnouncementWorker> _logger = logger;

    private const int BatchSize = 500;

    protected override async Task RunAsync(
        IServiceProvider scope,
        CancellationToken ct)
    {
        var admins = scope.GetRequiredService<IAdminRepository>();
        var devices = scope.GetRequiredService<IDeviceTokenRepository>();
        var push = scope.GetRequiredService<IPushSender>();
        var unitOfWork = scope.GetRequiredService<IUnitOfWork>();

        var announcement = await admins.ClaimAnnouncementAsync(ct);
        if (announcement is null) return;

        _logger.LogInformation(
            "Announcement {Id} fan-out starting: {Title}",
            announcement.Id,
            announcement.Title);

        var data = new Dictionary<string, string>
        {
            // Old clients route an unknown type to the notification list,
            // which is a safe place to land.
            ["type"] = "ANNOUNCEMENT",
            ["targetId"] = announcement.Id.ToString(),
        };

        int sent = 0, failed = 0;
        var after = Guid.Empty;

        while (!ct.IsCancellationRequested)
        {
            var page = await devices.PageAsync(after, BatchSize, ct);
            if (page.Count == 0) break;
            after = page[^1].Id;

            foreach (var device in page)
            {
                var ok = await push.SendRawAsync(
                    device.Token,
                    announcement.Title,
                    announcement.Body,
                    data,
                    ct);
                if (ok) sent++; else failed++;
            }
        }

        announcement.Status = Giftbox.Domain.Entities.AnnouncementStatus.Done;
        announcement.FinishedAt = DateTimeOffset.UtcNow;
        announcement.SentCount = sent;
        announcement.FailedCount = failed;
        await unitOfWork.SaveChangesAsync(ct);

        _logger.LogInformation(
            "Announcement {Id} done: {Sent} sent, {Failed} failed",
            announcement.Id,
            sent,
            failed);
    }
}
