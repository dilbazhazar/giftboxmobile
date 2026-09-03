import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/routing/app_routes.dart';
import 'core/routing/deep_links.dart';
import 'features/messages/data/chat_realtime.dart';
import 'core/settings/settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_feedback.dart';
import 'l10n/gen/app_localizations.dart';
import 'core/app_lifecycle.dart';
import 'core/session/session_scope.dart';
import 'features/notifications/data/push_service.dart';

class GiftboxApp extends ConsumerWidget {
  const GiftboxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final router = ref.watch(routerProvider);

    // Built here so the connection follows the session rather than a
    // screen: a message must be able to arrive while the map is open.
    ref.watch(chatRealtimeProvider);

    // Watched at the root so it is alive for the whole run: it is what makes
    // signing in as someone else start from a clean slate.
    ref.watch(sessionScopeProvider);

    // A tapped notification has somewhere to go only once a router exists,
    // and a push can land before any screen has been built — so the way there
    // is handed over rather than looked up.
    ref.watch(pushServiceProvider).navigate = (route) =>
        AppRoutes.isShellTab(route) ? router.go(route) : router.push(route);

    // The QR on somebody's profile encodes a link, and a link nothing listens
    // for is a picture of a link. Started here for the same reason as the
    // push service: a scan can open the app from nothing, so the listener has
    // to exist before any screen does.
    ref.watch(deepLinksProvider).start(router);

    return MaterialApp.router(
      title: 'GiftBox',
      debugShowCheckedModeBanner: false,
      routerConfig: router,

      // Both themes are built up front; `ThemeMode.system` is the default so
      // the app follows the OS appearance until the user overrides it.
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,

      // One feedback surface above every route, so no screen has to reach
      // for a SnackBar.
      builder: (context, child) => AppLifecycleObserver(
        child: AppFeedbackHost(child: child ?? const SizedBox.shrink()),
      ),

      locale: settings.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
