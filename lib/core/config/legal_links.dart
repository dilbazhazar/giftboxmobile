import 'dart:ui';

import 'package:url_launcher/url_launcher.dart';

/// The published legal pages, in the reader's language.
///
/// The site serves both documents under a language prefix and redirects
/// unknown languages to English, so a locale this map does not know still
/// lands on a readable page rather than a 404. These URLs also go into App
/// Store Connect's metadata fields — the app and the store listing must point
/// at the same documents, and this file is where the app's half lives.
abstract final class LegalLinks {
  static const _site = 'https://dropgiftbox.com';

  static String _lang(Locale locale) =>
      locale.languageCode == 'tr' ? 'tr' : 'en';

  static Uri terms(Locale locale) => Uri.parse('$_site/${_lang(locale)}/terms');

  static Uri privacy(Locale locale) =>
      Uri.parse('$_site/${_lang(locale)}/privacy');

  static Uri support(Locale locale) =>
      Uri.parse('$_site/${_lang(locale)}/support');

  /// The Turkish data-protection notice (KVKK aydınlatma metni).
  ///
  /// Its own document rather than a section of the privacy policy, because
  /// Turkish law treats being *informed* about processing as a separate act
  /// from agreeing to terms — and the consent box at registration has to
  /// point at something a reader can hold up on its own.
  static Uri kvkk(Locale locale) => Uri.parse('$_site/${_lang(locale)}/kvkk');

  /// In the browser rather than a WebView: the store guidelines are happier
  /// with it, and the reader gets their browser's font size and translate.
  static Future<void> open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}
