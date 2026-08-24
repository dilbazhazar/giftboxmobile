using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Giftbox.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class GenderAndGiftCoinLedger : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "Gender",
                table: "users",
                type: "character varying(8)",
                maxLength: 8,
                nullable: true);

            migrationBuilder.AlterColumn<string>(
                name: "Reason",
                table: "reports",
                type: "character varying(32)",
                maxLength: 32,
                nullable: false,
                oldClrType: typeof(string),
                oldType: "character varying(16)",
                oldMaxLength: 16);

            migrationBuilder.AddColumn<string>(
                name: "City",
                table: "giftboxes",
                type: "character varying(80)",
                maxLength: 80,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "CreatorGender",
                table: "giftboxes",
                type: "character varying(8)",
                maxLength: 8,
                nullable: true);

            migrationBuilder.CreateTable(
                name: "giftcoin_entries",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    UserId = table.Column<Guid>(type: "uuid", nullable: false),
                    Reason = table.Column<string>(type: "character varying(24)", maxLength: 24, nullable: false),
                    Delta = table.Column<int>(type: "integer", nullable: false),
                    BalanceAfter = table.Column<int>(type: "integer", nullable: false),
                    SubjectId = table.Column<Guid>(type: "uuid", nullable: false),
                    CreatedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_giftcoin_entries", x => x.Id);
                    table.ForeignKey(
                        name: "FK_giftcoin_entries_users_UserId",
                        column: x => x.UserId,
                        principalTable: "users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_giftcoin_entries_UserId_CreatedAt",
                table: "giftcoin_entries",
                columns: new[] { "UserId", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_giftcoin_entries_UserId_Reason_SubjectId",
                table: "giftcoin_entries",
                columns: new[] { "UserId", "Reason", "SubjectId" },
                unique: true);

            // Everything anybody already holds, entered as one opening line.
            //
            // Coins existed before the ledger did, earned from a run of daily
            // claims nobody wrote down. Starting the book at zero would leave
            // those accounts holding a balance the book cannot account for,
            // and the only reason to keep a book is that it can. The subject
            // is the account itself, which is unique per person and makes this
            // safe to run twice.
            migrationBuilder.Sql(
                """
                INSERT INTO giftcoin_entries
                    ("Id", "UserId", "Reason", "Delta", "BalanceAfter",
                     "SubjectId", "CreatedAt")
                SELECT gen_random_uuid(), u."Id", 'OpeningBalance',
                       u."GiftCoins", u."GiftCoins", u."Id", now()
                FROM users u
                WHERE u."GiftCoins" > 0
                ON CONFLICT ("UserId", "Reason", "SubjectId") DO NOTHING
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "giftcoin_entries");

            migrationBuilder.DropColumn(
                name: "Gender",
                table: "users");

            migrationBuilder.DropColumn(
                name: "City",
                table: "giftboxes");

            migrationBuilder.DropColumn(
                name: "CreatorGender",
                table: "giftboxes");

            migrationBuilder.AlterColumn<string>(
                name: "Reason",
                table: "reports",
                type: "character varying(16)",
                maxLength: 16,
                nullable: false,
                oldClrType: typeof(string),
                oldType: "character varying(32)",
                oldMaxLength: 32);
        }
    }
}
