import '../../../core/config/app_config.dart';
import '../domain/media.dart';

/// Builds Cloudflare Images delivery URLs from an image id and a variant.
///
/// The database stores only the image id, so this is the single place that
/// knows the delivery shape. Changing the domain or renaming a variant is a
/// change here and nowhere else.
///
/// Format: `https://imagedelivery.net/<account hash>/<image id>/<variant>`
///
/// The account hash is a public identifier — it appears in every delivered
/// URL. The API *token* is a different thing entirely and never leaves the
/// backend.
abstract final class CloudflareImageUrlBuilder {
  static const String deliveryHost = 'https://imagedelivery.net';

  static String? url(String? imageId, MediaVariant variant) {
    if (imageId == null || imageId.isEmpty) return null;
    final hash = AppConfig.cloudflareAccountHash;
    if (hash.isEmpty) return null;
    return '$deliveryHost/$hash/$imageId/${variant.cloudflareName}';
  }

  /// Resolves what to render for [media] at [variant].
  ///
  /// Private media is deliberately excluded: its URL has to be signed by the
  /// backend after a permission check, so it is fetched rather than built.
  static String? source(Media? media, MediaVariant variant) {
    if (media == null || media.isDeleted) return null;
    if (media.base64Bytes != null) return null;
    if (media.localPath != null) return media.localPath;
    if (media.isPrivate) return null;

    final resolved = url(media.cloudflareImageId, variant) ?? media.directUrl;
    if (resolved == null) return null;

    // Media the API serves itself comes back as an origin-relative path, so
    // that the backend does not have to know its own public hostname.
    if (resolved.startsWith('/')) return '${AppConfig.apiBaseUrl}$resolved';
    return resolved;
  }
}
