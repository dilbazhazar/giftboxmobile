using System.Text.Json;
using Giftbox.Application.Errors;
using Giftbox.Contracts;

namespace Giftbox.Api.Middleware;

/// <summary>
/// Turns every failure into RFC 7807 Problem Details carrying a stable
/// <c>code</c>.
/// </summary>
/// <remarks>
/// Expected failures keep their code so the client can react. Unexpected ones
/// are logged in full and reported as a bare 500: stack traces and database
/// messages are for us, not for the internet.
/// </remarks>
public sealed class ProblemDetailsMiddleware(
    RequestDelegate next,
    ILogger<ProblemDetailsMiddleware> logger)
{
    private const string TypeBase = "https://api.dropgiftbox.com/errors/";

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await next(context);
        }
        catch (AppException e)
        {
            logger.LogInformation(
                "Handled {Code} on {Path}", e.Code, context.Request.Path);
            await WriteAsync(context, e.StatusCode, e.Code, e.Message);
        }
        catch (Exception e)
        {
            logger.LogError(e, "Unhandled error on {Path}", context.Request.Path);
            await WriteAsync(context, StatusCodes.Status500InternalServerError,
                "INTERNAL_ERROR", null);
        }
    }

    private static async Task WriteAsync(
        HttpContext context,
        int status,
        string code,
        string? detail)
    {
        if (context.Response.HasStarted) return;

        context.Response.Clear();
        context.Response.StatusCode = status;
        context.Response.ContentType = "application/problem+json";

        var problem = new ApiProblem(
            $"{TypeBase}{code.ToLowerInvariant().Replace('_', '-')}",
            code,
            status,
            code,
            detail,
            context.TraceIdentifier);

        await context.Response.WriteAsync(JsonSerializer.Serialize(
            problem,
            new JsonSerializerOptions
            {
                PropertyNamingPolicy = JsonNamingPolicy.CamelCase
            }));
    }
}
