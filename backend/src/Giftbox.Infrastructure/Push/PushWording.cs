using Giftbox.Domain.Entities;

namespace Giftbox.Infrastructure.Push;

/// <summary>
/// What a push banner says.
/// </summary>
/// <remarks>
/// The one place in the system where the server writes a sentence, and it is
/// here under protest. Everywhere else — the API, the socket — the server
/// sends a type and some ids and the client does the writing, because only
/// the client knows the reader's language.
/// <para>
/// A push banner cannot work that way. On iOS it is drawn by the operating
/// system from text inside the payload, and a data-only message shows nothing
/// at all: it is not even guaranteed to be delivered once the app has been
/// closed. Anything that must reach a phone in a pocket has to arrive with
/// its words already written.
/// </para>
/// <para>
/// So the device tells us its language when it registers, and this writes in
/// that language. Short strings, no arguments beyond a name — the banner is a
/// nudge towards the app, and the list inside it is where the detail lives.
/// </para>
/// </remarks>
public static class PushWording
{
    public static (string Title, string Body) For(
        NotificationType type,
        string actorName,
        string language,
        string? detail = null)
    {
        var turkish = language.StartsWith("tr", StringComparison.OrdinalIgnoreCase);

        return type switch
        {
            NotificationType.FriendRequest => turkish
                ? ("Arkadaşlık isteği", $"{actorName} sana arkadaşlık isteği gönderdi.")
                : ("Friend request", $"{actorName} sent you a friend request."),

            NotificationType.FriendAccepted => turkish
                ? ("Yeni arkadaş 🫂", $"{actorName} arkadaşlık isteğini kabul etti.")
                : ("New friend 🫂", $"{actorName} accepted your friend request."),

            NotificationType.MessageRequest => turkish
                ? ("Mesaj isteği", $"{actorName} sana bir mesaj isteği gönderdi.")
                : ("Message request", $"{actorName} sent you a message request."),

            NotificationType.PostLiked => turkish
                ? ("Yeni beğeni", $"{actorName} gönderini beğendi.")
                : ("New like", $"{actorName} liked your post."),

            // The one banner whose news is a number, and the number is a
            // campaign knob in the database — so it arrives with the event
            // rather than being hardcoded into a sentence here.
            NotificationType.ReferralJoined => turkish
                ? ("Kodun kullanıldı 🫂",
                   $"{actorName} senin kodunla üye oldu — {detail} GiftCoin kazandın!")
                : ("Your code was used 🫂",
                   $"{actorName} signed up with your code — you earned {detail} GiftCoins!"),

            NotificationType.GiftboxOpened => turkish
                ? ("Giftbox açıldı 🎁", $"{actorName} giftbox'ını açtı.")
                : ("Giftbox opened 🎁", $"{actorName} opened your Giftbox."),

            // An enum value this build does not know. Saying something plain
            // beats saying nothing, which is what an unhandled case would do.
            _ => turkish
                ? ("Giftbox", "Yeni bir bildirimin var.")
                : ("Giftbox", "You have a new notification.")
        };
    }

    /// <summary>What a message banner says.</summary>
    /// <remarks>
    /// Not a sentence this time — the sender's name and the sender's own words.
    /// The only thing written here is what stands in for a message that has no
    /// words: a photo has to be described, and describing it is the same
    /// problem as any other banner, so it is solved in the same place.
    /// </remarks>
    public static (string Title, string Body) ForMessage(
        string senderName,
        string? text,
        string language)
    {
        var turkish = language.StartsWith("tr", StringComparison.OrdinalIgnoreCase);

        var body = text is { Length: > 0 }
            ? Shorten(text)
            : turkish ? "📷 Fotoğraf" : "📷 Photo";

        return (senderName, body);
    }

    /// <summary>
    /// A banner is two lines on the largest phone made. Sending two thousand
    /// characters spends payload on text nobody will see, and APNs rejects a
    /// payload over 4KB outright — so the cut happens here rather than at
    /// Apple's door.
    /// </summary>
    private static string Shorten(string text)
    {
        const int limit = 240;
        if (text.Length <= limit) return text;

        // Cut at a word if there is one nearby, so the ellipsis does not land
        // in the middle of a word.
        var cut = text.LastIndexOf(' ', limit - 1);
        if (cut < limit - 40) cut = limit - 1;
        return text[..cut].TrimEnd() + "…";
    }
}
