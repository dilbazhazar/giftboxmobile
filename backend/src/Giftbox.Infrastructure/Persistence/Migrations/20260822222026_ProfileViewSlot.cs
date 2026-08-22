using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Giftbox.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class ProfileViewSlot : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_profile_views_ProfileId_ViewerId_ViewedAt",
                table: "profile_views");

            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "Window",
                table: "profile_views",
                type: "timestamp with time zone",
                nullable: false,
                defaultValue: new DateTimeOffset(new DateTime(1, 1, 1, 0, 0, 0, 0, DateTimeKind.Unspecified), new TimeSpan(0, 0, 0, 0, 0)));

            // Every existing row landed on the column default, so they would
            // all collide. Give them the slot their timestamp actually falls
            // in — the same arithmetic ProfileView.SlotOf does, and it lines up
            // because .NET ticks and Unix seconds agree on a quarter hour.
            migrationBuilder.Sql(
                @"UPDATE profile_views
                  SET ""Window"" = to_timestamp(
                      floor(extract(epoch from ""ViewedAt"") / 900) * 900)");

            // The duplicates this index exists to prevent are already in the
            // table — two of them, written half a millisecond apart by two
            // requests that both read ""nobody has looked recently"". The
            // earliest of each pair is the real visit.
            migrationBuilder.Sql(
                @"DELETE FROM profile_views a
                  USING profile_views b
                  WHERE a.""ProfileId"" = b.""ProfileId""
                    AND a.""ViewerId"" = b.""ViewerId""
                    AND a.""Window"" = b.""Window""
                    AND (a.""ViewedAt"", a.""Id"") > (b.""ViewedAt"", b.""Id"")");

            migrationBuilder.CreateIndex(
                name: "IX_profile_views_ProfileId_ViewerId_Window",
                table: "profile_views",
                columns: new[] { "ProfileId", "ViewerId", "Window" },
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_profile_views_ProfileId_ViewerId_Window",
                table: "profile_views");

            migrationBuilder.DropColumn(
                name: "Window",
                table: "profile_views");

            migrationBuilder.CreateIndex(
                name: "IX_profile_views_ProfileId_ViewerId_ViewedAt",
                table: "profile_views",
                columns: new[] { "ProfileId", "ViewerId", "ViewedAt" });
        }
    }
}
