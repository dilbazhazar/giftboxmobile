using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Giftbox.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class DeliveryReceipts : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "UserADeliveredAt",
                table: "conversations",
                type: "timestamp with time zone",
                nullable: true);

            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "UserBDeliveredAt",
                table: "conversations",
                type: "timestamp with time zone",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "UserADeliveredAt",
                table: "conversations");

            migrationBuilder.DropColumn(
                name: "UserBDeliveredAt",
                table: "conversations");
        }
    }
}
