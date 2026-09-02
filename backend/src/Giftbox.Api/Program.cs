using System.Net;
using System.Text;
using Giftbox.Api.Extensions;
using Giftbox.Application.Admin;
using Giftbox.Infrastructure.Ads;
using Giftbox.Api.Middleware;
using Giftbox.Application.Abstractions;
using Giftbox.Application.Auth;
using Giftbox.Application.Friends;
using Giftbox.Application.Giftboxes;
using Giftbox.Application.MediaAssets;
using Giftbox.Api.Realtime;
using Giftbox.Api.Workers;
using Giftbox.Application.Messages;
using Giftbox.Application.Moderation;
using Giftbox.Application.Notifications;
using Giftbox.Application.Premium;
using Giftbox.Application.Purchases;
using Giftbox.Application.Posts;
using Giftbox.Application.Users;
using Giftbox.Infrastructure.Auth;
using Giftbox.Infrastructure.Apple;
using Giftbox.Infrastructure.Persistence;
using Giftbox.Infrastructure.Push;
using Giftbox.Infrastructure.Storage;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Serilog;
using Serilog.Events;

var builder = WebApplication.CreateBuilder(args);

// ---------------------------------------------------------------- logging ---
builder.Host.UseSerilog((context, configuration) => configuration
    .MinimumLevel.Information()
    .MinimumLevel.Override("Microsoft.AspNetCore", LogEventLevel.Warning)
    .MinimumLevel.Override("Microsoft.EntityFrameworkCore", LogEventLevel.Warning)
    .Enrich.FromLogContext()
    .WriteTo.Console(
        outputTemplate:
        "[{Timestamp:HH:mm:ss} {Level:u3}] {Message:lj} {Properties:j}{NewLine}{Exception}"));

// ----------------------------------------------------------------- config ---
builder.Services.Configure<JwtOptions>(
    builder.Configuration.GetSection(JwtOptions.SectionName));
builder.Services.Configure<GoogleAuthOptions>(
    builder.Configuration.GetSection(GoogleAuthOptions.SectionName));
builder.Services.Configure<AppleAuthOptions>(
    builder.Configuration.GetSection(AppleAuthOptions.SectionName));

var jwtOptions = builder.Configuration
    .GetSection(JwtOptions.SectionName)
    .Get<JwtOptions>() ?? new JwtOptions();

// --------------------------------------------------------------- database ---
builder.Services.AddDbContext<GiftboxDbContext>(options =>
    options.UseNpgsql(
        builder.Configuration.GetConnectionString("Postgres"),
        npgsql => npgsql.UseNetTopologySuite()));

builder.Services.AddScoped<IUnitOfWork>(sp => sp.GetRequiredService<GiftboxDbContext>());
builder.Services.AddScoped<IUserRepository, UserRepository>();
builder.Services.AddScoped<IRefreshTokenRepository, RefreshTokenRepository>();
builder.Services.AddScoped<IGiftboxRepository, GiftboxRepository>();
builder.Services.AddScoped<IMediaRepository, MediaRepository>();
builder.Services.AddScoped<IFriendshipRepository, FriendshipRepository>();
builder.Services.AddScoped<IUserBlockRepository, UserBlockRepository>();
builder.Services.AddScoped<IConversationRepository, ConversationRepository>();
builder.Services.AddScoped<IMessageRepository, MessageRepository>();
builder.Services.AddScoped<IReportRepository, ReportRepository>();
builder.Services.AddScoped<IPostRepository, PostRepository>();
builder.Services.AddScoped<INotificationRepository, NotificationRepository>();
builder.Services.AddScoped<IDeviceTokenRepository, DeviceTokenRepository>();
builder.Services.AddScoped<IProfileViewRepository, ProfileViewRepository>();
builder.Services.AddScoped<IQuotaRepository, QuotaRepository>();
builder.Services.AddScoped<IRewardedAdRepository, RewardedAdRepository>();
builder.Services.AddScoped<IReferralRepository, ReferralRepository>();
builder.Services.AddScoped<IDailyRewardRepository, DailyRewardRepository>();
builder.Services.AddScoped<IGiftCoinRepository, GiftCoinRepository>();
builder.Services.AddScoped<ISubscriptionRepository, SubscriptionRepository>();

// ----------------------------------------------------------------- domain ---
builder.Services.AddSingleton<IJwtService, JwtService>();
builder.Services.AddScoped<IGoogleTokenValidator, GoogleTokenValidator>();
// Apple publishes no server SDK, only a JWKS endpoint — so this one needs an
// HTTP client of its own to go and read the keys.
builder.Services.AddHttpClient(nameof(AppleTokenValidator));
builder.Services.AddSingleton<IAppleTokenValidator, AppleTokenValidator>();
builder.Services.AddScoped<AuthService>();
builder.Services.AddScoped<UserService>();
builder.Services.AddScoped<GiftboxService>();
builder.Services.AddScoped<FriendshipService>();
builder.Services.AddScoped<MessageService>();
builder.Services.AddScoped<ReportService>();
builder.Services.AddScoped<PostService>();
builder.Services.AddScoped<NotificationService>();
builder.Services.AddScoped<PremiumService>();
builder.Services.AddScoped<DailyRewardService>();
builder.Services.AddScoped<RewardedAdService>();
builder.Services.AddScoped<Giftbox.Application.Referrals.ReferralService>();

// The management panel. Credentials for its single mail come from the
// environment; the admin row itself is inserted by hand on the server and
// exists nowhere in this repository.
builder.Services.Configure<SmtpOptions>(
    builder.Configuration.GetSection(SmtpOptions.SectionName));
builder.Services.AddScoped<IAdminRepository, AdminRepository>();
builder.Services.AddScoped<IIdentityArchive, AdminRepository>();
builder.Services.AddSingleton<IAdminTokenIssuer, AdminTokenIssuer>();
builder.Services.AddSingleton<IEmailSender, Giftbox.Infrastructure.Mail.SmtpEmailSender>();
builder.Services.AddScoped<Giftbox.Application.Admin.AdminAuthService>();
builder.Services.AddScoped<Giftbox.Application.Admin.AdminService>();

// Google's server-to-server confirmation that an advert was watched. The flag
// is what decides whether the phone's word counts on its own; see docs/ADS.md
// for why it starts off and what has to be true before it is turned on.
builder.Services.Configure<AdSsvOptions>(
    builder.Configuration.GetSection(AdSsvOptions.SectionName));
builder.Services.AddHttpClient(nameof(AdSsvVerifier));
builder.Services.AddSingleton<IAdSsvVerifier, AdSsvVerifier>();
builder.Services.AddSingleton(new RewardedAdSettings(
    builder.Configuration.GetValue<bool>("Ads:RequireVerification")));
builder.Services.AddScoped<DiscoverService>();
builder.Services.AddScoped<PurchaseService>();
// Stateless and certificate-pinned; one instance serves every request.
builder.Services.AddSingleton<IAppleTransactionVerifier, AppleJwsVerifier>();
// Firebase needs a service account to reach FCM; without one this logs once
// and does nothing, and the in-app notifications carry on regardless.
builder.Services.Configure<FirebaseOptions>(
    builder.Configuration.GetSection(FirebaseOptions.SectionName));
builder.Services.AddHttpClient(nameof(FirebasePushSender));
builder.Services.AddScoped<IPushSender, FirebasePushSender>();

// Housekeeping. Neither is on a user's path, so both are best-effort
// and a missed pass costs nothing but a later one.
builder.Services.AddHostedService<GiftboxExpiryWorker>();
builder.Services.AddHostedService<MediaCleanupWorker>();
builder.Services.AddHostedService<PremiumExpiryWorker>();
builder.Services.AddHostedService<AnnouncementWorker>();

// Realtime is delivery only; the writes stay on REST.
builder.Services.AddSignalR();
builder.Services.AddSingleton<IPresenceTracker, InMemoryPresenceTracker>();
builder.Services.AddScoped<IChatNotifier, SignalRChatNotifier>();
builder.Services.AddScoped<MediaAppService>();

// Local disk until Cloudflare Images credentials exist. Everything above
// IMediaStorage is written against a destination-agnostic shape, so that swap
// is this one registration.
builder.Services.Configure<LocalMediaOptions>(
    builder.Configuration.GetSection(LocalMediaOptions.SectionName));
builder.Services.AddSingleton<IMediaStorage, LocalDiskMediaStorage>();

// ------------------------------------------------------------------- auth ---
builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        // Keep the claim names the token actually carries: `sub` stays `sub`
        // instead of being rewritten to a SOAP-era URI.
        options.MapInboundClaims = false;
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = jwtOptions.Issuer,
            ValidAudience = jwtOptions.Audience,
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(jwtOptions.SigningKey)),
            // Only the algorithm this service signs with. Nothing else is
            // configured to validate today, so nothing else *can* be accepted
            // — but "cannot" and "will not" are different guarantees, and the
            // one worth having is the one that survives somebody adding an
            // asymmetric key for an unrelated reason.
            ValidAlgorithms = [SecurityAlgorithms.HmacSha256],
            // No grace period: a 15-minute token that lingers for another five
            // is a 20-minute token.
            ClockSkew = TimeSpan.Zero
        };

        // A WebSocket handshake cannot carry an Authorization header, so
        // SignalR passes the token in the query string. Accepted for the hub
        // path only: a token in a URL is a token in access logs, and no other
        // endpoint has a reason to take one that way.
        options.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                var token = context.Request.Query["access_token"];
                if (!string.IsNullOrEmpty(token) &&
                    context.HttpContext.Request.Path.StartsWithSegments("/hubs"))
                {
                    context.Token = token;
                }
                return Task.CompletedTask;
            }
        };
    })
    // The management panel's scheme. Same key, different audience: the app's
    // tokens and the panel's are worthless to each other by construction, and
    // "worthless by construction" beats "checked by a role claim" — a role is
    // one forgotten [Authorize] away from meaning nothing.
    .AddJwtBearer("AdminScheme", options =>
    {
        options.MapInboundClaims = false;
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = jwtOptions.Issuer,
            ValidAudience = Giftbox.Infrastructure.Auth.AdminTokenIssuer.Audience,
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(jwtOptions.SigningKey)),
            ValidAlgorithms = [SecurityAlgorithms.HmacSha256],
            ClockSkew = TimeSpan.Zero
        };
    });
builder.Services.AddAuthorization(options =>
{
    // The only policy the panel's endpoints accept, and it only accepts the
    // panel's scheme. An app token at an admin endpoint fails the audience
    // before anything else is looked at.
    options.AddPolicy("AdminOnly", policy => policy
        .AddAuthenticationSchemes("AdminScheme")
        .RequireAuthenticatedUser()
        .RequireClaim("role", "admin"));
});

// ------------------------------------------------------------------- http ---
builder.Services.AddScoped<AccountStatusFilter>();
builder.Services.AddControllers(options =>
{
    // Every authenticated action, rather than the ones somebody remembered.
    // A suspension that holds on most endpoints is not a suspension.
    options.Filters.AddService<AccountStatusFilter>();
});
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddHealthChecks()
    .AddNpgSql(
        builder.Configuration.GetConnectionString("Postgres")!,
        name: "postgres");

// Rate limits on the endpoints abuse actually targets.
builder.Services.AddGiftboxRateLimiting();

// The app is the only client and it does not run in a browser, so no origin
// is allowed by default; Swagger is same-origin.
builder.Services.AddCors(options => options.AddDefaultPolicy(policy =>
    policy.WithOrigins("https://dropgiftbox.com", "https://www.dropgiftbox.com")
        .AllowAnyHeader()
        .AllowAnyMethod()));

var app = builder.Build();

// Behind nginx: without this every client looks like 127.0.0.1.
app.UseForwardedHeaders(new ForwardedHeadersOptions
{
    ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto,
    // nginx runs on this host, so only it may set the forwarded headers.
    KnownIPNetworks = { new System.Net.IPNetwork(IPAddress.Parse("172.16.0.0"), 12) },
    KnownProxies = { IPAddress.Loopback }
});

app.UseSerilogRequestLogging();
app.UseMiddleware<ProblemDetailsMiddleware>();

if (app.Environment.IsDevelopment() ||
    builder.Configuration.GetValue<bool>("Swagger:Enabled"))
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseCors();
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();

// Stored media, served from the volume. Immutable per id, so it can be
// cached hard; a changed photo means a new id.
var mediaRoot = builder.Configuration["MediaStorage:RootPath"] ?? "/data/media";
Directory.CreateDirectory(mediaRoot);
app.UseStaticFiles(new StaticFileOptions
{
    FileProvider = new Microsoft.Extensions.FileProviders.PhysicalFileProvider(mediaRoot),
    RequestPath = "/media",
    OnPrepareResponse = ctx => ctx.Context.Response.Headers.CacheControl =
        "public,max-age=31536000,immutable"
});

app.MapControllers();
app.MapHub<ChatHub>("/hubs/chat");
app.MapHealthChecks("/health");
app.MapGet("/", () => Results.Ok(new { service = "giftbox-api", status = "ok" }));

// Migrations run at start-up: one container, one schema, no manual step to
// forget on deploy.
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<GiftboxDbContext>();
    await db.Database.MigrateAsync();
}

app.Run();
