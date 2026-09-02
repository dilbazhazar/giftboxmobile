using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

public sealed class GiftboxDbContext(DbContextOptions<GiftboxDbContext> options)
    : DbContext(options), IUnitOfWork
{
    public DbSet<User> Users => Set<User>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<Media> Media => Set<Media>();
    public DbSet<Domain.Entities.Giftbox> Giftboxes => Set<Domain.Entities.Giftbox>();
    public DbSet<GiftboxMedia> GiftboxMedia => Set<GiftboxMedia>();
    public DbSet<GiftboxView> GiftboxViews => Set<GiftboxView>();
    public DbSet<Friendship> Friendships => Set<Friendship>();
    public DbSet<UserBlock> UserBlocks => Set<UserBlock>();
    public DbSet<Conversation> Conversations => Set<Conversation>();
    public DbSet<Message> Messages => Set<Message>();
    public DbSet<Report> Reports => Set<Report>();
    public DbSet<MessageReaction> MessageReactions => Set<MessageReaction>();
    public DbSet<Post> Posts => Set<Post>();
    public DbSet<PostMedia> PostMedia => Set<PostMedia>();
    public DbSet<PostLike> PostLikes => Set<PostLike>();
    public DbSet<Notification> Notifications => Set<Notification>();
    public DbSet<DeviceToken> DeviceTokens => Set<DeviceToken>();
    public DbSet<ProfileView> ProfileViews => Set<ProfileView>();
    public DbSet<QuotaUsage> QuotaUsages => Set<QuotaUsage>();
    public DbSet<DailyReward> DailyRewards => Set<DailyReward>();
    public DbSet<GiftCoinEntry> GiftCoinEntries => Set<GiftCoinEntry>();
    public DbSet<Subscription> Subscriptions => Set<Subscription>();
    public DbSet<RewardedAdView> RewardedAdViews => Set<RewardedAdView>();
    public DbSet<Referral> Referrals => Set<Referral>();
    public DbSet<ReferralSettings> ReferralSettings => Set<ReferralSettings>();
    public DbSet<AdminUser> AdminUsers => Set<AdminUser>();
    public DbSet<AdminAction> AdminActions => Set<AdminAction>();
    public DbSet<Announcement> Announcements => Set<Announcement>();
    public DbSet<UserIdentityArchive> UserIdentityArchives => Set<UserIdentityArchive>();

    public async Task ExecuteInTransactionAsync(
        Func<Task> work,
        CancellationToken ct)
    {
        // Through the execution strategy, so a retry replays the whole block
        // rather than resuming inside a transaction that no longer exists.
        var strategy = Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            await using var transaction = await Database.BeginTransactionAsync(ct);
            await work();
            await transaction.CommitAsync(ct);
        });
    }

    protected override void OnModelCreating(ModelBuilder builder)
    {
        // PostGIS is required by the map queries that follow; creating the
        // extension with the schema keeps migrations self-contained.
        builder.HasPostgresExtension("postgis");

        builder.Entity<User>(entity =>
        {
            entity.ToTable("users");
            entity.HasKey(u => u.Id);

            entity.Property(u => u.GoogleSubject).HasMaxLength(128);
            entity.Property(u => u.AppleSubject).HasMaxLength(128);
            entity.Property(u => u.Email).HasMaxLength(320).IsRequired();
            entity.Property(u => u.Username).HasMaxLength(20).IsRequired();
            entity.Property(u => u.DisplayName).HasMaxLength(60).IsRequired();
            entity.Property(u => u.PhoneNumber).HasMaxLength(20);
            entity.Property(u => u.FriendCode).HasMaxLength(24).IsRequired();
            entity.Property(u => u.Bio).HasMaxLength(280);
            entity.Property(u => u.AvatarUrl).HasMaxLength(500);
            entity.Property(u => u.Status).HasConversion<string>().HasMaxLength(16);
            entity.Property(u => u.Gender).HasConversion<string>().HasMaxLength(8);

            // The uniqueness rules of the product, enforced where a race
            // cannot get around them.
            // Unique where present. Postgres allows any number of NULLs in a
            // unique index, which is exactly the rule wanted here: one account
            // per provider subject, and an account may have only one of them.
            entity.HasIndex(u => u.GoogleSubject).IsUnique();
            entity.HasIndex(u => u.AppleSubject).IsUnique();
            entity.HasIndex(u => u.Username).IsUnique();
            entity.HasIndex(u => u.PhoneNumber).IsUnique();
            entity.HasIndex(u => u.FriendCode).IsUnique();
            entity.HasIndex(u => u.Email);
        });

        builder.Entity<RefreshToken>(entity =>
        {
            entity.ToTable("refresh_tokens");
            entity.HasKey(t => t.Id);

            entity.Property(t => t.TokenHash).HasMaxLength(64).IsRequired();
            entity.Property(t => t.ReplacedByTokenHash).HasMaxLength(64);
            entity.Property(t => t.CreatedByIp).HasMaxLength(64);

            entity.HasIndex(t => t.TokenHash).IsUnique();
            entity.HasIndex(t => new { t.UserId, t.RevokedAt });

            entity.HasOne(t => t.User)
                .WithMany(u => u.RefreshTokens)
                .HasForeignKey(t => t.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<Media>(entity =>
        {
            entity.ToTable("media");
            entity.HasKey(m => m.Id);

            entity.Property(m => m.Type).HasConversion<string>().HasMaxLength(24);
            entity.Property(m => m.Visibility).HasConversion<string>().HasMaxLength(12);
            entity.Property(m => m.StorageKey).HasMaxLength(256);
            entity.Property(m => m.CloudflareImageId).HasMaxLength(128);
            entity.Property(m => m.ContentType).HasMaxLength(64);

            entity.HasIndex(m => m.OwnerId);
            // Lets the cleanup worker find uploads that never landed.
            entity.HasIndex(m => new { m.ConfirmedAt, m.CreatedAt });

            entity.HasOne<User>()
                .WithMany()
                .HasForeignKey(m => m.OwnerId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<User>()
            .HasOne(u => u.Avatar)
            .WithMany()
            .HasForeignKey(u => u.AvatarMediaId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.Entity<Domain.Entities.Giftbox>(entity =>
        {
            entity.ToTable("giftboxes");
            entity.HasKey(g => g.Id);

            // geography(Point,4326): distances come back in metres, and
            // ST_DWithin can use the index.
            entity.Property(g => g.Location)
                .HasColumnType("geography (point, 4326)")
                .IsRequired();

            entity.Property(g => g.Caption).HasMaxLength(280);
            entity.Property(g => g.IconId).HasMaxLength(48).IsRequired();
            entity.Property(g => g.Status).HasConversion<string>().HasMaxLength(12);
            entity.Property(g => g.City).HasMaxLength(80);
            entity.Property(g => g.CreatorGender)
                .HasConversion<string>()
                .HasMaxLength(8);

            // The index the map query lives or dies by.
            entity.HasIndex(g => g.Location).HasMethod("gist");
            entity.HasIndex(g => new { g.Status, g.ExpiresAt });
            entity.HasIndex(g => g.CreatorId);

            entity.HasOne(g => g.Creator)
                .WithMany()
                .HasForeignKey(g => g.CreatorId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<GiftboxMedia>(entity =>
        {
            entity.ToTable("giftbox_media");
            entity.HasKey(m => new { m.GiftboxId, m.MediaId });

            entity.HasOne(m => m.Giftbox)
                .WithMany(g => g.Media)
                .HasForeignKey(m => m.GiftboxId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(m => m.Media)
                .WithMany()
                .HasForeignKey(m => m.MediaId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<GiftboxView>(entity =>
        {
            entity.ToTable("giftbox_views");
            entity.HasKey(v => v.Id);

            // One view per person: refreshing must not invent new visitors.
            entity.HasIndex(v => new { v.GiftboxId, v.ViewerId }).IsUnique();

            entity.HasOne(v => v.Giftbox)
                .WithMany(g => g.Views)
                .HasForeignKey(v => v.GiftboxId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(v => v.Viewer)
                .WithMany()
                .HasForeignKey(v => v.ViewerId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<Post>(entity =>
        {
            entity.ToTable("posts");
            entity.HasKey(p => p.Id);

            entity.Property(p => p.Caption).HasMaxLength(Post.MaxCaptionLength);
            entity.Property(p => p.Status).HasConversion<string>().HasMaxLength(12);

            // A profile's wall reads newest first, and v7 ids sort by time, so
            // this one index serves both the page and its cursor.
            entity.HasIndex(p => new { p.AuthorId, p.Status, p.Id });

            // What the rolling daily limit counts.
            entity.HasIndex(p => new { p.AuthorId, p.CreatedAt });

            entity.HasOne(p => p.Author)
                .WithMany()
                .HasForeignKey(p => p.AuthorId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<PostMedia>(entity =>
        {
            entity.ToTable("post_media");
            entity.HasKey(m => new { m.PostId, m.MediaId });

            entity.HasOne(m => m.Post)
                .WithMany(p => p.Media)
                .HasForeignKey(m => m.PostId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(m => m.Media)
                .WithMany()
                .HasForeignKey(m => m.MediaId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<PostLike>(entity =>
        {
            entity.ToTable("post_likes");
            entity.HasKey(l => l.Id);

            // One like per person. Not a rule the client is trusted with.
            entity.HasIndex(l => new { l.PostId, l.UserId }).IsUnique();

            entity.HasOne(l => l.Post)
                .WithMany(p => p.Likes)
                .HasForeignKey(l => l.PostId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(l => l.User)
                .WithMany()
                .HasForeignKey(l => l.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<Notification>(entity =>
        {
            entity.ToTable("notifications");
            entity.HasKey(n => n.Id);

            entity.Property(n => n.Type).HasConversion<string>().HasMaxLength(24);

            // The list reads one recipient's rows newest first, and v7 ids
            // sort by time, so this one index serves the page and its cursor.
            entity.HasIndex(n => new { n.RecipientId, n.Id });

            // What the bell's badge counts.
            entity.HasIndex(n => new { n.RecipientId, n.ReadAt });

            // What the "already told them" check reads.
            entity.HasIndex(n => new { n.RecipientId, n.ActorId, n.Type, n.TargetId });

            entity.HasOne(n => n.Recipient)
                .WithMany()
                .HasForeignKey(n => n.RecipientId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(n => n.Actor)
                .WithMany()
                .HasForeignKey(n => n.ActorId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<ProfileView>(entity =>
        {
            entity.ToTable("profile_views");
            entity.HasKey(v => v.Id);

            // The list a person reads about themselves: their own rows, newest
            // first. v7 ids sort by time, so this serves the page and its
            // cursor together.
            entity.HasIndex(v => new { v.ProfileId, v.Id });

            // One visit per person per profile per slot. A unique index
            // rather than a check-then-insert, because two requests arriving
            // together both pass a check and only one can win an index.
            entity.HasIndex(v => new { v.ProfileId, v.ViewerId, v.Window })
                .IsUnique();

            entity.HasOne(v => v.Profile)
                .WithMany()
                .HasForeignKey(v => v.ProfileId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(v => v.Viewer)
                .WithMany()
                .HasForeignKey(v => v.ViewerId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<DailyReward>(entity =>
        {
            entity.ToTable("daily_rewards");
            entity.HasKey(r => r.Id);

            // One claim per person per day, settled by the database. Two
            // devices tapping at once is the ordinary case, not the edge one.
            entity.HasIndex(r => new { r.UserId, r.Day }).IsUnique();

            entity.HasOne(r => r.User)
                .WithMany()
                .HasForeignKey(r => r.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<AdminUser>(entity =>
        {
            entity.ToTable("admin_users");
            entity.HasKey(a => a.Id);
            entity.Property(a => a.Username).HasMaxLength(64).IsRequired();
            entity.Property(a => a.PasswordHash).HasMaxLength(256).IsRequired();
            entity.HasIndex(a => a.Username).IsUnique();
        });

        builder.Entity<AdminAction>(entity =>
        {
            entity.ToTable("admin_actions");
            entity.HasKey(a => a.Id);
            entity.Property(a => a.Action).HasMaxLength(64).IsRequired();
            entity.Property(a => a.Detail).HasMaxLength(1000);
            entity.HasIndex(a => a.CreatedAt);
            entity.HasOne(a => a.Admin)
                .WithMany()
                .HasForeignKey(a => a.AdminId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<Announcement>(entity =>
        {
            entity.ToTable("announcements");
            entity.HasKey(a => a.Id);
            entity.Property(a => a.Title)
                .HasMaxLength(Announcement.MaxTitleLength)
                .IsRequired();
            entity.Property(a => a.Body)
                .HasMaxLength(Announcement.MaxBodyLength)
                .IsRequired();
            entity.Property(a => a.Status).HasConversion<string>().HasMaxLength(12);

            // The worker's claim query: anything not Done, oldest first.
            entity.HasIndex(a => a.Status);

            entity.HasOne(a => a.CreatedByAdmin)
                .WithMany()
                .HasForeignKey(a => a.CreatedByAdminId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<UserIdentityArchive>(entity =>
        {
            entity.ToTable("user_identity_archive");
            entity.HasKey(a => a.Id);

            // No FK to users on purpose: the archive answers questions about
            // rows that deletion has already rewritten.
            entity.HasIndex(a => a.UserId);

            entity.Property(a => a.Username).HasMaxLength(64).IsRequired();
            entity.Property(a => a.DisplayName).HasMaxLength(80).IsRequired();
            entity.Property(a => a.Email).HasMaxLength(256).IsRequired();
            entity.Property(a => a.PhoneNumber).HasMaxLength(32);
            entity.Property(a => a.GoogleSubject).HasMaxLength(128);
            entity.Property(a => a.AppleSubject).HasMaxLength(128);
            entity.Property(a => a.Reason).HasMaxLength(24).IsRequired();
        });

        builder.Entity<Referral>(entity =>
        {
            entity.ToTable("referrals");
            entity.HasKey(r => r.Id);

            entity.Property(r => r.CodeUsed).HasMaxLength(32).IsRequired();

            // A person is referred once, ever. The index is what makes every
            // retry of the payment pipeline structural rather than lucky.
            entity.HasIndex(r => r.InviteeId).IsUnique();
            entity.HasIndex(r => r.ReferrerId);

            entity.HasOne(r => r.Referrer)
                .WithMany()
                .HasForeignKey(r => r.ReferrerId)
                .OnDelete(DeleteBehavior.Cascade);

            // Restrict, not cascade: if the invitee deletes their account the
            // referrer's page should keep showing that a slot was used — the
            // coins were paid and the cap was spent either way.
            entity.HasOne(r => r.Invitee)
                .WithMany()
                .HasForeignKey(r => r.InviteeId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<ReferralSettings>(entity =>
        {
            entity.ToTable("referral_settings");
            entity.HasKey(s => s.Id);
            // Seeded here so a fresh database starts with the campaign on its
            // defaults and the knob is an UPDATE away from day one.
            entity.HasData(new ReferralSettings
            {
                Id = 1,
                ReferrerReward = 300,
                InviteeReward = 300,
                MaxUses = 5,
                UpdatedAt = DateTimeOffset.UnixEpoch
            });
        });

        builder.Entity<RewardedAdView>(entity =>
        {
            entity.ToTable("rewarded_ad_views");
            entity.HasKey(v => v.Id);

            // How the day's board is read, and how a pending view is found.
            entity.HasIndex(v => new { v.UserId, v.Day });

            entity.HasOne(v => v.User)
                .WithMany()
                .HasForeignKey(v => v.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<Subscription>(entity =>
        {
            entity.ToTable("subscriptions");
            entity.HasKey(s => s.Id);

            entity.Property(s => s.OriginalTransactionId)
                .HasMaxLength(64)
                .IsRequired();
            entity.Property(s => s.ProductId).HasMaxLength(64).IsRequired();
            entity.Property(s => s.Environment).HasMaxLength(16).IsRequired();

            // One row per subscription at Apple, however many devices,
            // restores or renewals talk about it.
            entity.HasIndex(s => s.OriginalTransactionId).IsUnique();
            entity.HasIndex(s => s.UserId);

            entity.HasOne(s => s.User)
                .WithMany()
                .HasForeignKey(s => s.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<GiftCoinEntry>(entity =>
        {
            entity.ToTable("giftcoin_entries");
            entity.HasKey(e => e.Id);

            entity.Property(e => e.Reason).HasConversion<string>().HasMaxLength(24);

            // What makes a charge safe to repeat. One movement per person per
            // reason per subject: a retry after a dropped connection, a second
            // swipe onto the same card, or the same Giftbox surfacing again
            // next month all land here and change nothing.
            entity.HasIndex(e => new { e.UserId, e.Reason, e.SubjectId })
                .IsUnique();

            // The statement, newest first.
            entity.HasIndex(e => new { e.UserId, e.CreatedAt });

            entity.HasOne(e => e.User)
                .WithMany()
                .HasForeignKey(e => e.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<QuotaUsage>(entity =>
        {
            entity.ToTable("quota_usage");

            // One row per person per day per thing counted. The day is part of
            // the key rather than a column that gets overwritten, so an
            // increment cannot race with a reset — there is no reset.
            entity.HasKey(q => new { q.UserId, q.Day, q.Kind });

            entity.Property(q => q.Kind).HasConversion<string>().HasMaxLength(24);

            entity.HasOne(q => q.User)
                .WithMany()
                .HasForeignKey(q => q.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<DeviceToken>(entity =>
        {
            entity.ToTable("device_tokens");
            entity.HasKey(t => t.Id);

            entity.Property(t => t.Token)
                .HasMaxLength(DeviceToken.MaxTokenLength)
                .IsRequired();
            entity.Property(t => t.Platform).HasConversion<string>().HasMaxLength(12);
            entity.Property(t => t.Language).HasMaxLength(8).IsRequired();

            // One row per device. Registering a token that already exists
            // moves it rather than adding a second.
            entity.HasIndex(t => t.Token).IsUnique();
            entity.HasIndex(t => t.UserId);

            entity.HasOne(t => t.User)
                .WithMany()
                .HasForeignKey(t => t.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<Friendship>(entity =>
        {
            entity.ToTable("friendships");
            entity.HasKey(f => f.Id);

            entity.Property(f => f.Status).HasConversion<string>().HasMaxLength(12);

            // The rule the whole design rests on: one row per pair. With the
            // ids stored in a fixed order, two people asking each other at the
            // same instant collide here instead of both succeeding.
            entity.HasIndex(f => new { f.UserAId, f.UserBId }).IsUnique();

            // Serves "my friends" and "requests waiting on me" from either end.
            entity.HasIndex(f => new { f.UserAId, f.Status });
            entity.HasIndex(f => new { f.UserBId, f.Status });

            entity.HasOne(f => f.UserA)
                .WithMany()
                .HasForeignKey(f => f.UserAId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(f => f.UserB)
                .WithMany()
                .HasForeignKey(f => f.UserBId)
                // One cascade path is enough; a second one from the same table
                // is a multiple-cascade-path error, and the row is removed by
                // the first either way.
                .OnDelete(DeleteBehavior.NoAction);
        });

        builder.Entity<UserBlock>(entity =>
        {
            entity.ToTable("user_blocks");
            entity.HasKey(b => b.Id);

            entity.HasIndex(b => new { b.BlockerId, b.BlockedId }).IsUnique();
            entity.HasIndex(b => b.BlockedId);

            entity.HasOne(b => b.Blocker)
                .WithMany()
                .HasForeignKey(b => b.BlockerId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(b => b.Blocked)
                .WithMany()
                .HasForeignKey(b => b.BlockedId)
                .OnDelete(DeleteBehavior.NoAction);
        });

        builder.Entity<User>()
            .Property(u => u.MessagePolicy)
            .HasConversion<string>()
            .HasMaxLength(16);

        builder.Entity<Conversation>(entity =>
        {
            entity.ToTable("conversations");
            entity.HasKey(c => c.Id);

            entity.Property(c => c.State).HasConversion<string>().HasMaxLength(12);

            // One thread per pair, enforced where a race cannot get around it.
            entity.HasIndex(c => new { c.UserAId, c.UserBId }).IsUnique();

            // The inbox query: someone's threads, newest activity first.
            entity.HasIndex(c => new { c.UserAId, c.LastMessageAt });
            entity.HasIndex(c => new { c.UserBId, c.LastMessageAt });

            entity.HasOne(c => c.UserA)
                .WithMany()
                .HasForeignKey(c => c.UserAId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(c => c.UserB)
                .WithMany()
                .HasForeignKey(c => c.UserBId)
                .OnDelete(DeleteBehavior.NoAction);
        });

        builder.Entity<Message>(entity =>
        {
            entity.ToTable("messages");
            entity.HasKey(m => m.Id);

            entity.Property(m => m.Kind).HasConversion<string>().HasMaxLength(12);
            entity.Property(m => m.Text).HasMaxLength(Message.MaxTextLength);
            entity.Property(m => m.ClientMessageId).HasMaxLength(64).IsRequired();

            // The history page walks this index backwards.
            entity.HasIndex(m => new { m.ConversationId, m.Id });

            // The day's allowance: everyone this person wrote to since
            // midnight. Without it the check is a scan of every message they
            // have ever sent, on every message they send.
            entity.HasIndex(m => new { m.SenderId, m.CreatedAt });

            // Idempotency. A retry after a dropped connection collides here
            // instead of writing the same message twice.
            entity.HasIndex(m => new { m.ConversationId, m.SenderId, m.ClientMessageId })
                .IsUnique();

            entity.HasOne(m => m.Conversation)
                .WithMany(c => c.Messages)
                .HasForeignKey(m => m.ConversationId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(m => m.Sender)
                .WithMany()
                .HasForeignKey(m => m.SenderId)
                .OnDelete(DeleteBehavior.NoAction);

            entity.HasOne(m => m.Media)
                .WithMany()
                .HasForeignKey(m => m.MediaId)
                .OnDelete(DeleteBehavior.SetNull);

            entity.HasOne(m => m.ReplyTo)
                .WithMany()
                .HasForeignKey(m => m.ReplyToMessageId)
                // A quoted message that is later removed leaves the reply
                // standing with nothing quoted, rather than taking it along.
                .OnDelete(DeleteBehavior.SetNull);
        });

        builder.Entity<Report>(entity =>
        {
            entity.ToTable("reports");
            entity.HasKey(r => r.Id);

            entity.Property(r => r.TargetType).HasConversion<string>().HasMaxLength(16);
            entity.Property(r => r.Reason).HasConversion<string>().HasMaxLength(32);
            entity.Property(r => r.Status).HasConversion<string>().HasMaxLength(16);
            entity.Property(r => r.Note).HasMaxLength(Report.MaxNoteLength);
            entity.Property(r => r.ContentSnapshot)
                .HasMaxLength(Report.MaxSnapshotLength);
            entity.Property(r => r.ResolutionNote)
                .HasMaxLength(Report.MaxResolutionNoteLength);

            // One report per person per target, so the takedown threshold
            // counts people rather than taps.
            entity.HasIndex(r => new { r.ReporterId, r.TargetType, r.TargetId })
                .IsUnique();

            // The threshold check, and the moderation queue.
            entity.HasIndex(r => new { r.TargetType, r.TargetId });
            entity.HasIndex(r => new { r.Status, r.CreatedAt });

            entity.HasOne(r => r.Reporter)
                .WithMany()
                .HasForeignKey(r => r.ReporterId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<MessageReaction>(entity =>
        {
            entity.ToTable("message_reactions");
            entity.HasKey(r => r.Id);

            entity.Property(r => r.Emoji)
                .HasMaxLength(MessageReaction.MaxEmojiLength)
                .IsRequired();

            // One per person per message, so reacting again replaces rather
            // than piles up.
            entity.HasIndex(r => new { r.MessageId, r.UserId }).IsUnique();

            entity.HasOne(r => r.Message)
                .WithMany(m => m.Reactions)
                .HasForeignKey(r => r.MessageId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        base.OnModelCreating(builder);
    }
}
