using Giftbox.Application.Errors;

namespace Giftbox.Application.Common;

/// <summary>
/// Reading an enum off the wire.
/// </summary>
/// <remarks>
/// The wire spells compound names SELF_HARM and the enum spells them SelfHarm,
/// so the two are never string-equal and every caller would otherwise write
/// the same underscore-stripping by hand. Collected here once, after the
/// second copy of it appeared.
/// </remarks>
public static class WireEnum
{
    public static TEnum Parse<TEnum>(string? value, string errorCode)
        where TEnum : struct
    {
        var name = (value ?? string.Empty).Replace("_", string.Empty);
        if (!Enum.TryParse<TEnum>(name, ignoreCase: true, out var parsed))
        {
            throw AppException.BadRequest(errorCode);
        }
        return parsed;
    }

    /// <summary>
    /// The same, but a missing value is an absent filter rather than an error.
    /// </summary>
    /// <remarks>
    /// For query parameters that narrow a list. "No filter" and "a filter I
    /// could not read" are different answers and must not collapse into each
    /// other: silently ignoring a misspelt one would hand back the unfiltered
    /// map to somebody who asked for half of it.
    /// </remarks>
    public static TEnum? ParseOptional<TEnum>(string? value, string errorCode)
        where TEnum : struct =>
        string.IsNullOrWhiteSpace(value) ? null : Parse<TEnum>(value, errorCode);
}
