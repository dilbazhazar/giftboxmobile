namespace Giftbox.Domain.Entities;

/// <summary>
/// One person bringing one other person in, and both being paid for it.
/// </summary>
/// <remarks>
/// A row per successful referral rather than a counter on the referrer,
/// because everything the feature promises hangs off the individual event:
/// the invitee's face filling a slot on the referrer's page, the notification
/// naming who joined, and the ledger entry explaining where 300 coins came
/// from. A counter would know the number and nothing else.
/// <para>
/// The rewards are stamped onto the row at the moment they are paid, not read
/// from settings when the row is displayed. The whole point of keeping the
/// amounts in the database is that somebody will change them — and the day
/// they do, history must keep saying what was actually paid, not what would
/// be paid now.
/// </para>
/// <para>
/// <see cref="InviteeId"/> is unique: a person is referred at most once, ever.
/// It could not be otherwise anyway — the code is entered at registration and
/// a person registers once — but the index makes the retry-safety structural
/// rather than circumstantial.
/// </para>
/// </remarks>
public class Referral
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    /// <summary>Who shared the code.</summary>
    public Guid ReferrerId { get; set; }
    public User? Referrer { get; set; }

    /// <summary>Who typed it in while signing up.</summary>
    public Guid InviteeId { get; set; }
    public User? Invitee { get; set; }

    /// <summary>The code as it was entered, for the audit trail.</summary>
    public string CodeUsed { get; set; } = string.Empty;

    /// <summary>What the referrer was paid, at the time.</summary>
    public int ReferrerReward { get; set; }

    /// <summary>What the newcomer was paid, at the time.</summary>
    public int InviteeReward { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
}

/// <summary>
/// What a referral pays and how many times a code works.
/// </summary>
/// <remarks>
/// One row, in the database, edited with an UPDATE and never with a deploy.
/// That is a requirement, not a convenience: the amounts are a campaign knob,
/// and a campaign knob that needs a release to turn is a knob nobody turns.
/// <code>
/// UPDATE referral_settings
/// SET "ReferrerReward" = 600, "UpdatedAt" = now();
/// </code>
/// The app never sees this table directly — the numbers travel through the
/// API, so the page, the registration hint and the payment always agree.
/// </remarks>
public class ReferralSettings
{
    /// <summary>Always 1. The table is a single row wearing a schema.</summary>
    public int Id { get; set; } = 1;

    /// <summary>Paid to the person whose code was used.</summary>
    public int ReferrerReward { get; set; } = 300;

    /// <summary>Paid to the person who typed it in.</summary>
    public int InviteeReward { get; set; } = 300;

    /// <summary>How many sign-ups one person's code can pay for.</summary>
    public int MaxUses { get; set; } = 5;

    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;
}
