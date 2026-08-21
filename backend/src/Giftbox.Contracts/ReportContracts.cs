namespace Giftbox.Contracts;

/// <summary>
/// A report being filed.
/// </summary>
/// <remarks>
/// <paramref name="Reason"/> is one of <c>SPAM</c>, <c>NUDITY</c>,
/// <c>HARASSMENT</c>, <c>VIOLENCE</c>, <c>HATE</c>, <c>SELF_HARM</c>,
/// <c>ILLEGAL</c> or <c>OTHER</c>. A reason is required rather than optional:
/// "this is wrong" without saying how is close to unactionable, and the reason
/// decides how fast it needs looking at.
/// </remarks>
public record SubmitReportRequest(
    string TargetType,
    string TargetId,
    string Reason,
    string? Note);

public record ReportResponse(
    string Id,
    string TargetType,
    string TargetId,
    string Status,
    DateTimeOffset CreatedAt);
