using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Giftbox.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AdVerification : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "TransactionId",
                table: "rewarded_ad_views",
                type: "text",
                nullable: true);

            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "VerifiedAt",
                table: "rewarded_ad_views",
                type: "timestamp with time zone",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "TransactionId",
                table: "rewarded_ad_views");

            migrationBuilder.DropColumn(
                name: "VerifiedAt",
                table: "rewarded_ad_views");
        }
    }
}
