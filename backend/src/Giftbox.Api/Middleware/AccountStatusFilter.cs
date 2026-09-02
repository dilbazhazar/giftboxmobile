using System.Collections.Concurrent;
using System.Security.Claims;
using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Microsoft.AspNetCore.Mvc.Filters;

namespace Giftbox.Api.Middleware;

/// <summary>Stops a suspended account that is still holding a valid token.</summary>
/// <remarks>
/// <para>
/// An access token is stateless and lives fifteen minutes, which is the whole
/// reason it is short — but fifteen minutes is a long time to keep messaging
/// people after being banned for messaging people. Refreshing already fails for
/// a suspended account, so the exposure was bounded; it was just bounded at the
/// wrong number.
/// </para>
/// <para>
/// Checked against a cache rather than the database on every request. A status
/// lookup per request would be a primary-key read on every call in the app to
/// answer a question whose answer is "Active" essentially always. Cached for
/// <see cref="Ttl"/>, the cost is one read per person per minute and the ban
/// takes effect within a minute — which is the difference between a moderation
/// action that works and one that is a suggestion.
/// </para>
/// </remarks>
public sealed class AccountStatusFilter(IUserRepository users) : IAsyncActionFilter
{
    private static readonly TimeSpan Ttl = TimeSpan.FromSeconds(60);

    // Static, so it is shared across the scoped filter instances. Bounded by
    // the number of people active in the last minute.
    private static readonly ConcurrentDictionary<Guid, (bool Allowed, DateTimeOffset Until)>
        Cache = new();

    public async Task OnActionExecutionAsync(
        ActionExecutingContext context,
        ActionExecutionDelegate next)
    {
        if (context.HttpContext.User.Identity?.IsAuthenticated != true)
        {
            await next();
            return;
        }

        // The management panel's principal lives in admin_users, not users —
        // a lookup here would read "no such account" and suspend the admin.
        // The app's issuer never mints this claim, so it cannot be spoofed
        // from the app side, and admin endpoints still demand the admin
        // audience on top.
        if (context.HttpContext.User.HasClaim("role", "admin"))
        {
            await next();
            return;
        }

        var raw = context.HttpContext.User.FindFirstValue("sub");
        if (!Guid.TryParse(raw, out var userId))
        {
            await next();
            return;
        }

        if (!await AllowedAsync(userId, context.HttpContext.RequestAborted))
        {
            throw AppException.Forbidden(ErrorCodes.UserSuspended);
        }

        await next();
    }

    private async Task<bool> AllowedAsync(Guid userId, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;

        if (Cache.TryGetValue(userId, out var cached) && cached.Until > now)
        {
            return cached.Allowed;
        }

        var user = await users.FindByIdAsync(userId, ct);

        // An account that has been deleted outright is not allowed either. Its
        // token is still signed and still unexpired; there is simply nobody
        // behind it any more.
        var allowed = user?.CanSignIn ?? false;

        Cache[userId] = (allowed, now.Add(Ttl));

        // Cheap sweep, so a long-running process does not accumulate every id
        // it has ever seen.
        if (Cache.Count > 10_000)
        {
            foreach (var (key, value) in Cache)
            {
                if (value.Until <= now) Cache.TryRemove(key, out _);
            }
        }

        return allowed;
    }

    /// <summary>Drops somebody from the cache, so a change lands immediately.</summary>
    /// <remarks>
    /// Called when the app itself changes a status. A ban applied straight to
    /// the database still takes up to <see cref="Ttl"/>, which is the point of
    /// the cache; this is for the paths that know.
    /// </remarks>
    public static void Forget(Guid userId) => Cache.TryRemove(userId, out _);
}
