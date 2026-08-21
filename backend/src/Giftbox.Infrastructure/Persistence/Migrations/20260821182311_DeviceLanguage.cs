using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Giftbox.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class DeviceLanguage : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "Language",
                table: "device_tokens",
                type: "character varying(8)",
                maxLength: 8,
                nullable: false,
                defaultValue: "");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Language",
                table: "device_tokens");
        }
    }
}
