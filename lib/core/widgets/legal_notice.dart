import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../config/legal_links.dart';
import '../theme/app_colors.dart';
import '../../l10n/gen/app_localizations.dart';

/// "By continuing you accept the Terms and the Privacy Policy" — with the two
/// documents actually reachable.
///
/// It sat as flat grey text for months, which is the version of this sentence
/// that cannot survive review: both stores treat consent as consent only when
/// the thing being consented to is one tap away, and Apple's 3.1.2 names the
/// links explicitly for anything that sells a subscription. A sentence
/// claiming somebody agreed to documents it never offered them is worse than
/// no sentence.
///
/// The two names are found in the translated string rather than concatenated
/// around it, so Turkish word order and English word order both work without
/// this widget knowing which language it is in.
class LegalNotice extends StatefulWidget {
  const LegalNotice({super.key, this.align = TextAlign.center, this.style});

  final TextAlign align;
  final TextStyle? style;

  @override
  State<LegalNotice> createState() => _LegalNoticeState();
}

class _LegalNoticeState extends State<LegalNotice> {
  /// Recognisers hold gesture state and must outlive a single build, so they
  /// are created once and disposed with the widget rather than allocated in
  /// build the way a naive version would.
  final _terms = TapGestureRecognizer();
  final _privacy = TapGestureRecognizer();

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);

    _terms.onTap = () => LegalLinks.open(LegalLinks.terms(locale));
    _privacy.onTap = () => LegalLinks.open(LegalLinks.privacy(locale));

    final base =
        widget.style ??
        Theme.of(
          context,
        ).textTheme.bodySmall!.copyWith(color: palette.mutedText);

    final link = base.copyWith(
      color: palette.primary,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: palette.primary,
    );

    return Text.rich(
      TextSpan(
        children: _split(
          l10n.termsNotice,
          terms: l10n.termsOfUse,
          privacy: l10n.privacyPolicy,
          base: base,
          link: link,
        ),
      ),
      textAlign: widget.align,
    );
  }

  /// Cuts the sentence around the two document names, wherever they fall.
  ///
  /// If a translation ever stops containing one of the names the span simply
  /// is not linked — the sentence still reads, which is the right failure for
  /// a string a translator can edit.
  List<InlineSpan> _split(
    String sentence, {
    required String terms,
    required String privacy,
    required TextStyle base,
    required TextStyle link,
  }) {
    final marks = <({int start, int end, TapGestureRecognizer tap})>[];

    void find(String needle, TapGestureRecognizer tap) {
      final at = sentence.indexOf(needle);
      if (at >= 0) {
        marks.add((start: at, end: at + needle.length, tap: tap));
      }
    }

    find(terms, _terms);
    find(privacy, _privacy);
    marks.sort((a, b) => a.start.compareTo(b.start));

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final mark in marks) {
      if (mark.start < cursor) continue;
      if (mark.start > cursor) {
        spans.add(
          TextSpan(text: sentence.substring(cursor, mark.start), style: base),
        );
      }
      spans.add(
        TextSpan(
          text: sentence.substring(mark.start, mark.end),
          style: link,
          recognizer: mark.tap,
        ),
      );
      cursor = mark.end;
    }
    if (cursor < sentence.length) {
      spans.add(TextSpan(text: sentence.substring(cursor), style: base));
    }
    return spans;
  }
}
