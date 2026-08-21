using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace Giftbox.Infrastructure.Persistence;

/// <summary>
/// Lets <c>dotnet ef migrations</c> build the model without a running
/// database or the API's configuration.
/// </summary>
public sealed class DesignTimeDbContextFactory : IDesignTimeDbContextFactory<GiftboxDbContext>
{
    public GiftboxDbContext CreateDbContext(string[] args)
    {
        // Building the model needs no database, but applying a migration
        // does — so a real connection string is honoured when one is present.
        var connection =
            Environment.GetEnvironmentVariable("ConnectionStrings__Postgres")
            ?? "Host=localhost;Database=giftbox;Username=giftbox;Password=design-time";

        var options = new DbContextOptionsBuilder<GiftboxDbContext>()
            .UseNpgsql(connection, npgsql => npgsql.UseNetTopologySuite())
            .Options;
        return new GiftboxDbContext(options);
    }
}
