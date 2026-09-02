import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/friends/data/friendship_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/app_feedback.dart';
import 'app_routes.dart';

/// The other half of the QR code.
///
/// The code on somebody's profile encodes `giftbox://friend/AB12CD`, and until
/// now nothing listened for it: scanning it opened a link the phone had no
/// idea what to do with, which is indistinguishable from a broken feature and
/// is exactly the kind of thing App Review opens a rejection for.
///
/// Two arrivals, and both matter. A link can start the app from nothing, in
/// which case it is waiting before any widget exists; or it can arrive while
/// the app is already open, in which case the router is live and the person is
/// mid-something. `getInitialLink` answers the first and the stream answers
/// the second.
///
/// The link is resolved before it is followed: a friend code is not a user id,
/// so the code is exchanged for a profile and the router is sent to that
/// person. A code nobody owns does nothing at all — better than a screen
/// apologising for a QR the reader did not type.
class DeepLinks {
  DeepLinks(this._ref);

  final Ref _ref;

  final _links = AppLinks();
  StreamSubscription<Uri>? _stream;
  bool _started = false;

  /// The scheme the QR encodes. Registered in `Info.plist` and in the Android
  /// manifest; changing it here changes nothing on its own.
  static const scheme = 'giftbox';

  /// `giftbox://friend/AB12CD`, and the `/u/AB12CD` path the website bounces
  /// people through when the app is not installed.
  static const friendHost = 'friend';
  static const webPrefix = '/u/';

  /// Reads a friend code out of anything we might be handed.
  ///
  /// Written as one function taking a whole [Uri] so both shapes — the app's
  /// own scheme and the website's path — are decided in one place. A second
  /// parser somewhere else is a second answer to the same question.
  static String? codeIn(Uri uri) {
    if (uri.scheme == scheme && uri.host == friendHost) {
      final segments = uri.pathSegments.where((s) => s.isNotEmpty);
      return segments.isEmpty ? null : segments.first;
    }

    if (uri.path.startsWith(webPrefix)) {
      final rest = uri.path.substring(webPrefix.length);
      return rest.isEmpty ? null : rest.split('/').first;
    }

    return null;
  }

  /// Starts listening. Safe to call more than once.
  Future<void> start(GoRouter router) async {
    if (_started) return;
    _started = true;

    try {
      // The one that started the app, if any. Read before subscribing so a
      // cold start is not raced by the stream replaying it.
      final initial = await _links.getInitialLink();
      if (initial != null) await _follow(router, initial);
    } catch (error) {
      debugPrint('deep link: could not read the initial link: $error');
    }

    _stream = _links.uriLinkStream.listen(
      (uri) => _follow(router, uri),
      onError: (Object error) => debugPrint('deep link: $error'),
    );
  }

  Future<void> _follow(GoRouter router, Uri uri) async {
    final code = codeIn(uri);
    if (code == null) return;

    try {
      // A friend code is not a user id, so it is exchanged before it is
      // followed. This is also what makes an invented code harmless: it fails
      // here and nothing is navigated to.
      final friend = await _ref
          .read(friendshipRepositoryProvider)
          .byFriendCode(code);

      router.push(AppRoutes.person(friend.id));
    } catch (error) {
      // A code for somebody who deleted their account, or a QR from a poster
      // that outlived them. Silence was the first answer here and it was the
      // wrong one: a person who deliberately pointed a camera at something did
      // ask a question, and an app that opens and does nothing is
      // indistinguishable from an app that is broken.
      debugPrint('deep link: no profile for "$code": $error');
      _sayNothingWasFound(router);
    }
  }

  /// Tells the person, in their language, that the code led nowhere.
  ///
  /// The context comes from the router's own navigator, because a link can
  /// arrive before any screen has been built and there is no `BuildContext`
  /// to be handed one from.
  void _sayNothingWasFound(GoRouter router) {
    final context = router.routerDelegate.navigatorKey.currentContext;
    if (context == null || !context.mounted) return;

    final l10n = AppLocalizations.of(context);
    _ref
        .read(appFeedbackProvider.notifier)
        .show(
          AppFeedbackVariant.error,
          l10n.linkProfileMissing,
          description: l10n.linkProfileMissingBody,
        );
  }

  void dispose() {
    _stream?.cancel();
    _stream = null;
  }
}

final deepLinksProvider = Provider<DeepLinks>((ref) {
  final links = DeepLinks(ref);
  ref.onDispose(links.dispose);
  return links;
});
