using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Giftbox.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class PremiumFoundations : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Who opened a Giftbox stopped being a notification and became
            // something you read on the Giftbox. The rows already written
            // would otherwise sit in the bell forever, describing a feature
            // that no longer exists — and tapping one would open a screen
            // that no longer answers for it.
            //
            // The enum value stays. It is persisted as a string, and removing
            // it would turn any row this misses into a parse failure that
            // empties somebody's whole notification list.
            migrationBuilder.Sql(
                "DELETE FROM notifications WHERE \"Type\" = 'GiftboxOpened'");

            migrationBuilder.CreateTable(
                name: "profile_views",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    ProfileId = table.Column<Guid>(type: "uuid", nullable: false),
                    ViewerId = table.Column<Guid>(type: "uuid", nullable: false),
                    ViewedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_profile_views", x => x.Id);
                    table.ForeignKey(
                        name: "FK_profile_views_users_ProfileId",
                        column: x => x.ProfileId,
                        principalTable: "users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_profile_views_users_ViewerId",
                        column: x => x.ViewerId,
                        principalTable: "users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "quota_usage",
                columns: table => new
                {
                    UserId = table.Column<Guid>(type: "uuid", nullable: false),
                    Day = table.Column<DateOnly>(type: "date", nullable: false),
                    Kind = table.Column<string>(type: "character varying(24)", maxLength: 24, nullable: false),
                    Count = table.Column<int>(type: "integer", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_quota_usage", x => new { x.UserId, x.Day, x.Kind });
                    table.ForeignKey(
                        name: "FK_quota_usage_users_UserId",
                        column: x => x.UserId,
                        principalTable: "users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_profile_views_ProfileId_Id",
                table: "profile_views",
                columns: new[] { "ProfileId", "Id" });

            migrationBuilder.CreateIndex(
                name: "IX_profile_views_ProfileId_ViewerId_ViewedAt",
                table: "profile_views",
                columns: new[] { "ProfileId", "ViewerId", "ViewedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_profile_views_ViewerId",
                table: "profile_views",
                column: "ViewerId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "profile_views");

            migrationBuilder.DropTable(
                name: "quota_usage");
        }
    }
}
