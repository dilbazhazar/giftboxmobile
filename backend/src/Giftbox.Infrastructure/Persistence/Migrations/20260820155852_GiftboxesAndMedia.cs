using System;
using Microsoft.EntityFrameworkCore.Migrations;
using NetTopologySuite.Geometries;

#nullable disable

namespace Giftbox.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class GiftboxesAndMedia : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "giftboxes",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    CreatorId = table.Column<Guid>(type: "uuid", nullable: false),
                    Location = table.Column<Point>(type: "geography (point, 4326)", nullable: false),
                    Caption = table.Column<string>(type: "character varying(280)", maxLength: 280, nullable: true),
                    IconId = table.Column<string>(type: "character varying(48)", maxLength: 48, nullable: false),
                    Status = table.Column<string>(type: "character varying(12)", maxLength: 12, nullable: false),
                    CreatedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false),
                    ExpiresAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_giftboxes", x => x.Id);
                    table.ForeignKey(
                        name: "FK_giftboxes_users_CreatorId",
                        column: x => x.CreatorId,
                        principalTable: "users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "media",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    OwnerId = table.Column<Guid>(type: "uuid", nullable: false),
                    Type = table.Column<string>(type: "character varying(24)", maxLength: 24, nullable: false),
                    Visibility = table.Column<string>(type: "character varying(12)", maxLength: 12, nullable: false),
                    StorageKey = table.Column<string>(type: "character varying(256)", maxLength: 256, nullable: true),
                    CloudflareImageId = table.Column<string>(type: "character varying(128)", maxLength: 128, nullable: true),
                    ContentType = table.Column<string>(type: "character varying(64)", maxLength: 64, nullable: true),
                    ByteSize = table.Column<long>(type: "bigint", nullable: true),
                    Width = table.Column<int>(type: "integer", nullable: true),
                    Height = table.Column<int>(type: "integer", nullable: true),
                    CreatedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false),
                    ConfirmedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: true),
                    DeletedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_media", x => x.Id);
                    table.ForeignKey(
                        name: "FK_media_users_OwnerId",
                        column: x => x.OwnerId,
                        principalTable: "users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "giftbox_views",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    GiftboxId = table.Column<Guid>(type: "uuid", nullable: false),
                    ViewerId = table.Column<Guid>(type: "uuid", nullable: false),
                    OpenedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_giftbox_views", x => x.Id);
                    table.ForeignKey(
                        name: "FK_giftbox_views_giftboxes_GiftboxId",
                        column: x => x.GiftboxId,
                        principalTable: "giftboxes",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_giftbox_views_users_ViewerId",
                        column: x => x.ViewerId,
                        principalTable: "users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "giftbox_media",
                columns: table => new
                {
                    GiftboxId = table.Column<Guid>(type: "uuid", nullable: false),
                    MediaId = table.Column<Guid>(type: "uuid", nullable: false),
                    Position = table.Column<int>(type: "integer", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_giftbox_media", x => new { x.GiftboxId, x.MediaId });
                    table.ForeignKey(
                        name: "FK_giftbox_media_giftboxes_GiftboxId",
                        column: x => x.GiftboxId,
                        principalTable: "giftboxes",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_giftbox_media_media_MediaId",
                        column: x => x.MediaId,
                        principalTable: "media",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_users_AvatarMediaId",
                table: "users",
                column: "AvatarMediaId");

            migrationBuilder.CreateIndex(
                name: "IX_giftbox_media_MediaId",
                table: "giftbox_media",
                column: "MediaId");

            migrationBuilder.CreateIndex(
                name: "IX_giftbox_views_GiftboxId_ViewerId",
                table: "giftbox_views",
                columns: new[] { "GiftboxId", "ViewerId" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_giftbox_views_ViewerId",
                table: "giftbox_views",
                column: "ViewerId");

            migrationBuilder.CreateIndex(
                name: "IX_giftboxes_CreatorId",
                table: "giftboxes",
                column: "CreatorId");

            migrationBuilder.CreateIndex(
                name: "IX_giftboxes_Location",
                table: "giftboxes",
                column: "Location")
                .Annotation("Npgsql:IndexMethod", "gist");

            migrationBuilder.CreateIndex(
                name: "IX_giftboxes_Status_ExpiresAt",
                table: "giftboxes",
                columns: new[] { "Status", "ExpiresAt" });

            migrationBuilder.CreateIndex(
                name: "IX_media_ConfirmedAt_CreatedAt",
                table: "media",
                columns: new[] { "ConfirmedAt", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_media_OwnerId",
                table: "media",
                column: "OwnerId");

            migrationBuilder.AddForeignKey(
                name: "FK_users_media_AvatarMediaId",
                table: "users",
                column: "AvatarMediaId",
                principalTable: "media",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_users_media_AvatarMediaId",
                table: "users");

            migrationBuilder.DropTable(
                name: "giftbox_media");

            migrationBuilder.DropTable(
                name: "giftbox_views");

            migrationBuilder.DropTable(
                name: "media");

            migrationBuilder.DropTable(
                name: "giftboxes");

            migrationBuilder.DropIndex(
                name: "IX_users_AvatarMediaId",
                table: "users");
        }
    }
}
