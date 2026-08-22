using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Giftbox.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class MessagesBySender : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Conversations stopped being counted and started being read from
            // the messages, so the rows that counted them describe nothing.
            // The enum value stays — it is persisted as a string — but these
            // would otherwise sit in the table forever meaning nothing.
            migrationBuilder.Sql(
                "DELETE FROM quota_usage WHERE \"Kind\" = 'NewConversations'");

            migrationBuilder.DropIndex(
                name: "IX_messages_SenderId",
                table: "messages");

            migrationBuilder.CreateIndex(
                name: "IX_messages_SenderId_CreatedAt",
                table: "messages",
                columns: new[] { "SenderId", "CreatedAt" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_messages_SenderId_CreatedAt",
                table: "messages");

            migrationBuilder.CreateIndex(
                name: "IX_messages_SenderId",
                table: "messages",
                column: "SenderId");
        }
    }
}
