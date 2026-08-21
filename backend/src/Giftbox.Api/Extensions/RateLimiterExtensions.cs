using System.Threading.RateLimiting;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Extensions;

/// <summary>
/// Limits on the endpoints that are actually worth abusing.
/// </summary>
/// <remarks>
/// Keyed on the caller's IP for anonymous endpoints and on the user id once
/// authenticated, so one noisy network cannot lock out everyone behind it.
/// </remarks>
public static class RateLimiterExtensions
{
    public const string SignIn = "sign-in";
    public const string Registration = "registration";
    public const string UsernameCheck = "username-check";
    public const string GiftboxCreate = "giftbox-create";
    public const string GiftboxOpen = "giftbox-open";
    public const string MediaUpload = "media-upload";
    public const string FriendRequest = "friend-request";
    public const string FriendLookup = "friend-lookup";
    public const string MessageSend = "message-send";
    public const string Report = "report";
    public const string PostCreate = "post-create";
    public const string PostLike = "post-like";

    public static IServiceCollection AddGiftboxRateLimiting(
        this IServiceCollection services)
    {
        services.AddRateLimiter(options =>
        {
            options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;

            options.AddPolicy(SignIn, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        PermitLimit = 10,
                        Window = TimeSpan.FromMinutes(1)
                    }));

            options.AddPolicy(Registration, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // Registering more than a handful of times an hour from
                        // one address is not a person.
                        PermitLimit = 5,
                        Window = TimeSpan.FromHours(1)
                    }));

            options.AddPolicy(GiftboxCreate, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // Leaving a Giftbox is a physical act; nobody does it
                        // twenty times an hour honestly.
                        PermitLimit = 20,
                        Window = TimeSpan.FromHours(1)
                    }));

            options.AddPolicy(GiftboxOpen, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // Generous, because opening is the point of the
                        // product. This only stops map enumeration.
                        PermitLimit = 120,
                        Window = TimeSpan.FromMinutes(1)
                    }));

            options.AddPolicy(MediaUpload, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        PermitLimit = 60,
                        Window = TimeSpan.FromHours(1)
                    }));

            options.AddPolicy(FriendRequest, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // Enough for anyone adding the room they are in, far
                        // short of what it takes to spray requests at strangers.
                        PermitLimit = 40,
                        Window = TimeSpan.FromHours(1)
                    }));

            options.AddPolicy(FriendLookup, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // Friend codes are short. Without a limit here they
                        // are guessable by brute force.
                        PermitLimit = 30,
                        Window = TimeSpan.FromMinutes(5)
                    }));

            options.AddPolicy(MessageSend, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // Well above a fast conversation, well below a script.
                        PermitLimit = 120,
                        Window = TimeSpan.FromMinutes(1)
                    }));

            options.AddPolicy(Report, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // Generous, because a real report must never be the
                        // one that gets refused. It only stops a script from
                        // driving the takedown threshold.
                        PermitLimit = 30,
                        Window = TimeSpan.FromHours(1)
                    }));

            options.AddPolicy(PostCreate, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // A burst guard, not the product rule: the daily cap
                        // is counted in the database, where deleting and
                        // republishing cannot reset it. This only stops a
                        // script from hammering the endpoint on the way there.
                        PermitLimit = 15,
                        Window = TimeSpan.FromMinutes(5)
                    }));

            options.AddPolicy(PostLike, context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    Key(context),
                    _ => new FixedWindowRateLimiterOptions
                    {
                        // Double-tapping through a feed is fast and honest.
                        // This sits well above thumb speed.
                        PermitLimit = 300,
                        Window = TimeSpan.FromMinutes(1)
                    }));

            options.AddPolicy(UsernameCheck, context =>
                RateLimitPartition.GetTokenBucketLimiter(
                    Key(context),
                    _ => new TokenBucketRateLimiterOptions
                    {
                        // Typing a handle fires several checks; a bucket suits
                        // that better than a hard window.
                        TokenLimit = 30,
                        TokensPerPeriod = 10,
                        ReplenishmentPeriod = TimeSpan.FromSeconds(10),
                        AutoReplenishment = true
                    }));
        });

        return services;
    }

    private static string Key(HttpContext context) =>
        context.User.Identity?.IsAuthenticated == true
            ? context.User.FindFirst("sub")?.Value
              ?? context.Connection.RemoteIpAddress?.ToString()
              ?? "unknown"
            : context.Connection.RemoteIpAddress?.ToString() ?? "unknown";
}
