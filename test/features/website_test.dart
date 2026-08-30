import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/config/legal_links.dart';

String _read(String path) => File(path).readAsStringSync();

/// The website and the app, held to the same story.
///
/// The site is a separate codebase in `frontend/`, which is exactly why these
/// tests exist: nothing else ever runs the two against each other, and the
/// failure mode of drift here is a store rejection or a legal document the
/// paywall points at that says something different from the app.
void main() {
  group('the legal links', () {
    test('point at pages the site actually routes', () {
      final router = _read('frontend/src/main.jsx');

      for (final locale in [const Locale('tr'), const Locale('en')]) {
        for (final uri in [
          LegalLinks.terms(locale),
          LegalLinks.privacy(locale),
          LegalLinks.support(locale),
        ]) {
          expect(uri.host, 'dropgiftbox.com');
          expect(uri.scheme, 'https');
          // /{lang}/{page} — the page segment must be a route the SPA serves.
          final page = uri.pathSegments[1];
          expect(
            router,
            contains("path: '$page'"),
            reason: '$uri would land on the 404 page',
          );
        }
      }
    });

    test('speak the languages the site speaks', () {
      // The site redirects unknown languages to English, so the app mapping
      // unknown locales to English is the same decision made twice — but the
      // two known languages must be the same two.
      expect(LegalLinks.terms(const Locale('tr')).pathSegments.first, 'tr');
      expect(LegalLinks.terms(const Locale('en')).pathSegments.first, 'en');
      expect(LegalLinks.terms(const Locale('de')).pathSegments.first, 'en');

      final i18n = _read('frontend/src/i18n/index.jsx');
      expect(i18n, contains("DEFAULT_LANG = 'en'"));
    });

    test('the paywall and the shop use them, placeholders gone', () {
      for (final screen in [
        'lib/features/premium/presentation/premium_screen.dart',
        'lib/features/premium/presentation/buy_giftcoins_screen.dart',
      ]) {
        final source = _read(screen);
        expect(source, contains('LegalLinks.terms'));
        expect(source, contains('LegalLinks.privacy'));
        expect(
          source,
          isNot(contains('AppFeedback.info(context, l10n.premiumTerms)')),
          reason: 'a legal link that only shows a toast is a placeholder',
        );
      }
    });
  });

  group('the documents themselves', () {
    test('both languages carry the same structure', () {
      // A section that exists in one language and not the other is a promise
      // made to half the readers. Counting `h:` entries per document is crude
      // and enough: the day the counts differ, somebody forgot a translation.
      int sections(String source, String doc) {
        final start = source.indexOf('$doc: {');
        final end = source.indexOf('sections: [', start);
        final body = source.substring(
          end,
          _matchingBracket(source, source.indexOf('[', end)),
        );
        return RegExp("h: '").allMatches(body).length;
      }

      final tr = _read('frontend/src/i18n/tr.js');
      final en = _read('frontend/src/i18n/en.js');

      for (final doc in ['privacy', 'terms']) {
        expect(
          sections(tr, doc),
          sections(en, doc),
          reason: '$doc has untranslated sections',
        );
        expect(sections(tr, doc), greaterThanOrEqualTo(12));
      }
    });

    test('the terms forbid everything the app can report', () {
      // The store-layer rule: the acceptable-use list and the in-app report
      // reasons must be the same list. The reasons are Turkish in the sheet
      // and Turkish in the terms, so the Turkish document is the one checked.
      final terms = _read('frontend/src/i18n/tr.js');

      for (final phrase in [
        'spam',
        'müstehcen',
        'taciz',
        'nefret',
        'şiddet',
        'kendine zarar',
        'hukuka aykırı',
        'yanıltıcı cinsiyet',
        'izinsiz paylaşmak',
      ]) {
        expect(
          terms.toLowerCase(),
          contains(phrase),
          reason:
              'users can report "$phrase" but the terms never forbade it',
        );
      }
    });

    test('what the stores will look for is present', () {
      final tr = _read('frontend/src/i18n/tr.js');

      // Auto-renewal explained with the 24-hour rule, cancellation pointed at
      // the App Store, coins declared not-real-money, deletion instructions,
      // and a copyright channel reachable by non-users.
      expect(tr, contains('24 saat'));
      expect(tr, contains('App Store hesap ayarları'));
      expect(tr, contains('Gerçek para değildir'));
      expect(tr, contains('Hesabı Sil'));
      expect(tr, contains('kullanıcısı olmanız gerekmez'));
    });

    test('the addresses are the config\'s, not hand-typed copies', () {
      // The dictionaries carry {legalEmail}/{supportEmail} placeholders and
      // the renderer substitutes from config.js — so a mailbox change is one
      // edit. A raw address in a dictionary would survive that edit.
      for (final dict in [
        'frontend/src/i18n/tr.js',
        'frontend/src/i18n/en.js',
      ]) {
        final source = _read(dict);
        expect(source, contains('{legalEmail}'));
        expect(source, isNot(contains('@dropgiftbox.com')));
      }

      final config = _read('frontend/src/config.js');
      expect(config, contains("'support@dropgiftbox.com'"));
      expect(config, contains("'legal@dropgiftbox.com'"));
    });
  });
  group('consent is consent only if the documents are reachable', () {
    test('the notice links both documents', () {
      final widget = _read('lib/core/widgets/legal_notice.dart');
      expect(widget, contains('LegalLinks.terms(locale)'));
      expect(widget, contains('LegalLinks.privacy(locale)'));
      expect(widget, contains('TapGestureRecognizer'));
    });

    test('it appears on both doors into an account', () {
      // The welcome screen shows it before a provider sheet that can be
      // cancelled; the profile screen carries the tap that actually creates
      // the account. Somebody who signs up has seen it either way.
      for (final screen in [
        'lib/features/auth/presentation/welcome_screen.dart',
        'lib/features/auth/presentation/complete_profile_screen.dart',
      ]) {
        expect(_read(screen), contains('LegalNotice()'));
      }
    });

    test('the names it links are the names in the sentence', () {
      // The widget finds the document names inside the translated sentence
      // rather than concatenating around it, so a name that does not appear
      // verbatim silently stops being a link.
      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        final source = _read(arb);
        String value(String key) => RegExp('"$key": "([^"]*)"')
            .firstMatch(source)!
            .group(1)!;

        final notice = value('termsNotice');
        expect(notice, contains(value('termsOfUse')));
        expect(notice, contains(value('privacyPolicy')));
      }
    });
  });

}

int _matchingBracket(String source, int open) {
  var depth = 0;
  for (var i = open; i < source.length; i++) {
    if (source[i] == '[') depth++;
    if (source[i] == ']') {
      depth--;
      if (depth == 0) return i;
    }
  }
  return source.length;
}
