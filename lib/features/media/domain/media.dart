import 'package:flutter/foundation.dart';

/// What a piece of media is for.
///
/// One media pipeline serves every feature — avatars, Giftbox photos, profile
/// galleries, message attachments — so no feature grows its own upload path.
enum MediaType {
  avatar('AVATAR'),
  giftbox('GIFTBOX'),
  post('POST'),
  messageAttachment('MESSAGE_ATTACHMENT');

  const MediaType(this.wireValue);

  final String wireValue;

  static MediaType fromWire(String? value) => MediaType.values.firstWhere(
    (type) => type.wireValue == value,
    orElse: () => MediaType.giftbox,
  );
}

/// Whether the image may be fetched by anyone holding the URL.
///
/// Private media is stored with `requireSignedURLs=true`; its URL is minted by
/// the backend, short-lived, and never signed on the client.
enum MediaVisibility {
  public('PUBLIC'),
  private('PRIVATE');

  const MediaVisibility(this.wireValue);

  final String wireValue;

  static MediaVisibility fromWire(String? value) =>
      MediaVisibility.values.firstWhere(
        (visibility) => visibility.wireValue == value,
        orElse: () => MediaVisibility.public,
      );
}

/// The size an image is actually needed at.
///
/// Named variants are configured once in Cloudflare, so the app never asks for
/// the original just to draw a 40dp avatar, and changing a size later needs no
/// database migration.
enum MediaVariant {
  avatarSmall('avatar_sm', 100),
  avatarMedium('avatar_md', 256),
  avatarLarge('avatar_lg', 512),
  giftboxThumbnail('giftbox_thumb', 400),
  giftboxFull('giftbox_full', 1600),
  // A grid tile is a third of a phone's width; asking for the full frame to
  // draw one would download ten times the bytes it can show.
  postThumbnail('post_thumb', 480),
  postFull('post_full', 1350);

  const MediaVariant(this.cloudflareName, this.pixels);

  /// The variant name configured in Cloudflare Images.
  final String cloudflareName;

  /// Longest edge in pixels — also used to size the local decode cache.
  final int pixels;
}

/// A stored image.
///
/// Only the Cloudflare image id is persisted, never a full URL: if the
/// delivery domain or a variant changes, nothing in the database has to move.
@immutable
class Media {
  const Media({
    required this.id,
    required this.type,
    this.ownerId,
    this.cloudflareImageId,
    this.localPath,
    this.base64Bytes,
    this.directUrl,
    this.visibility = MediaVisibility.public,
    this.width,
    this.height,
    this.createdAt,
    this.deletedAt,
  });

  /// A file chosen on the device that has not been uploaded yet.
  factory Media.local(String path, {required MediaType type}) =>
      Media(id: 'local:$path', type: type, localPath: path);

  /// Raw bytes held on the device. A stopgap for avatars until they live in
  /// Cloudflare; deliberately not used for anything larger.
  factory Media.bytes(String base64Bytes, {required MediaType type}) =>
      Media(id: 'bytes', type: type, base64Bytes: base64Bytes);

  /// A plain URL — fixtures, and provider avatars that we did not upload.
  factory Media.url(String url, {required MediaType type}) =>
      Media(id: url, type: type, directUrl: url);

  final String id;
  final MediaType type;
  final String? ownerId;

  /// Set once the upload is confirmed. The delivery URL is derived from it.
  final String? cloudflareImageId;

  final String? localPath;
  final String? base64Bytes;
  final String? directUrl;

  final MediaVisibility visibility;
  final int? width;
  final int? height;
  final DateTime? createdAt;

  /// Soft delete, so an orphan-cleanup worker can reclaim the bytes later.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
  bool get isUploaded => cloudflareImageId != null;
  bool get isPrivate => visibility == MediaVisibility.private;

  double? get aspectRatio => (width != null && height != null && height! > 0)
      ? width! / height!
      : null;

  factory Media.fromJson(Map<String, dynamic> json) => Media(
    id: json['id'] as String,
    type: MediaType.fromWire(json['type'] as String?),
    ownerId: json['ownerId'] as String?,
    cloudflareImageId: json['cloudflareImageId'] as String?,
    directUrl: json['directUrl'] as String?,
    visibility: MediaVisibility.fromWire(json['visibility'] as String?),
    width: json['width'] as int?,
    height: json['height'] as int?,
    createdAt: json['createdAt'] == null
        ? null
        : DateTime.parse(json['createdAt'] as String).toLocal(),
    deletedAt: json['deletedAt'] == null
        ? null
        : DateTime.parse(json['deletedAt'] as String).toLocal(),
  );

  Media copyWith({String? cloudflareImageId, DateTime? deletedAt}) => Media(
    id: id,
    type: type,
    ownerId: ownerId,
    cloudflareImageId: cloudflareImageId ?? this.cloudflareImageId,
    localPath: localPath,
    base64Bytes: base64Bytes,
    directUrl: directUrl,
    visibility: visibility,
    width: width,
    height: height,
    createdAt: createdAt,
    deletedAt: deletedAt ?? this.deletedAt,
  );

  @override
  bool operator ==(Object other) => other is Media && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A one-time upload target minted by the backend.
@immutable
class MediaUploadSession {
  const MediaUploadSession({
    required this.mediaId,
    required this.uploadUrl,
    this.expiresAt,
  });

  final String mediaId;

  /// Cloudflare direct-creator-upload URL. Valid for a limited window — 30
  /// minutes by default — and usable exactly once.
  final String uploadUrl;

  final DateTime? expiresAt;

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  factory MediaUploadSession.fromJson(Map<String, dynamic> json) =>
      MediaUploadSession(
        mediaId: json['mediaId'] as String,
        uploadUrl: json['uploadUrl'] as String,
        expiresAt: json['expiresAt'] == null
            ? null
            : DateTime.parse(json['expiresAt'] as String).toLocal(),
      );
}
