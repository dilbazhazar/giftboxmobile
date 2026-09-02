import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/complete_profile_screen.dart';
import '../../features/auth/presentation/gender_question_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/discover/presentation/discover_screen.dart';
import '../../features/friends/presentation/friends_screen.dart';
import '../../features/giftbox/presentation/create_giftbox_screen.dart';
import '../../features/giftbox/presentation/giftbox_detail_screen.dart';
import '../../features/map/presentation/map_screen.dart';
import '../../features/messages/presentation/chat_screen.dart';
import '../../features/messages/presentation/messages_screen.dart';
import '../../features/onboarding/presentation/location_permission_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/friend_code_screen.dart';
import '../../features/referral/presentation/referral_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/posts/presentation/create_post_screen.dart';
import '../../features/posts/presentation/post_detail_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/premium/presentation/buy_giftcoins_screen.dart';
import '../../features/premium/presentation/daily_rewards_screen.dart';
import '../../features/premium/presentation/premium_screen.dart';
import '../../features/premium/presentation/manage_subscription_screen.dart';
import '../../features/giftbox/presentation/giftbox_viewers_screen.dart';
import '../../features/premium/presentation/visitors_screen.dart';
import '../../features/settings/presentation/profile_settings_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../location/location_permission_controller.dart';
import '../settings/settings_controller.dart';
import '../widgets/splash_screen.dart';
import 'app_routes.dart';
import 'app_shell.dart';
import '../../features/profile/presentation/public_profile_screen.dart';
import '../../features/settings/presentation/privacy_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  // GoRouter re-evaluates `redirect` whenever this notifier ticks.
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(authControllerProvider, (_, __) => refresh.value++)
    ..listen(onboardingSeenProvider, (_, __) => refresh.value++)
    ..listen(locationPermissionControllerProvider, (_, __) => refresh.value++)
    ..onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final onboardingSeen = ref.read(onboardingSeenProvider);
      final permission = ref.read(locationPermissionControllerProvider);
      final location = state.matchedLocation;

      // Session restore still in flight — hold on the splash screen.
      if (!auth.isResolved) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (!onboardingSeen) {
        return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
      }

      // Identity proven but no account yet: the only way forward is to
      // finish (or abandon) registration.
      if (auth.needsRegistration) {
        return location == AppRoutes.completeProfile
            ? null
            : AppRoutes.completeProfile;
      }

      if (!auth.isAuthenticated) {
        return location == AppRoutes.welcome ? null : AppRoutes.welcome;
      }

      // An account that predates the question. Ahead of the location prompt
      // because that one is about this phone and this one is about the
      // account: the answer travels with them to their next device, and the
      // permission does not.
      if (auth.user?.gender == null) {
        return location == AppRoutes.genderQuestion
            ? null
            : AppRoutes.genderQuestion;
      }

      // Location is asked for once, on its own screen, right before the map —
      // the map is the product and it does not work without a fix.
      if (!permission.resolved) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }
      if (permission.needsPrompt) {
        return location == AppRoutes.locationPermission
            ? null
            : AppRoutes.locationPermission;
      }

      final atEntry =
          location == AppRoutes.splash ||
          location == AppRoutes.welcome ||
          location == AppRoutes.onboarding ||
          location == AppRoutes.completeProfile ||
          location == AppRoutes.genderQuestion ||
          location == AppRoutes.locationPermission;

      return atEntry ? AppRoutes.map : null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.completeProfile,
        builder: (_, __) => const CompleteProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.genderQuestion,
        builder: (_, __) => const GenderQuestionScreen(),
      ),
      GoRoute(
        path: AppRoutes.locationPermission,
        builder: (_, __) => const LocationPermissionScreen(),
      ),
      StatefulShellRoute.indexedStack(
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.map,
                builder: (_, __) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.discover,
                builder: (_, __) => const DiscoverScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.messages,
                builder: (_, __) => const MessagesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, __) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.createGiftbox,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (_, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const CreateGiftboxScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.giftboxPattern,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            GiftboxDetailScreen(giftboxId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.chatPattern,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            ChatScreen(conversationId: state.pathParameters['id']!),
      ),
      GoRoute(
        // Declared before the two-parameter Post route so that "new" is read
        // as the word it is, not as somebody's id.
        path: AppRoutes.createPost,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (_, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const CreatePostScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.postPattern,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => PostDetailScreen(
          authorId: state.pathParameters['authorId']!,
          postId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        // Declared before the single-parameter Giftbox route, so "viewers" is
        // not read as part of an id.
        path: AppRoutes.giftboxViewersPattern,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            GiftboxViewersScreen(giftboxId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.visitors,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const VisitorsScreen(),
      ),
      GoRoute(
        // Before the run's own route, so "buy" is not read as part of it.
        path: AppRoutes.buyGiftCoins,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (_, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const BuyGiftCoinsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.dailyRewards,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (_, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const DailyRewardsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.premium,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (_, state) => MaterialPage(
          key: state.pageKey,
          // Over everything, including the tab bar. It is asking for money,
          // and leaving the tabs visible underneath invites a stray tap into
          // the middle of that.
          fullscreenDialog: true,
          child: const PremiumScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.manageSubscription,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const ManageSubscriptionScreen(),
      ),
      GoRoute(
        path: AppRoutes.friends,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => FriendsScreen(
          showRequests: state.uri.queryParameters['tab'] == 'requests',
        ),
      ),
      GoRoute(
        path: AppRoutes.personPattern,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            PublicProfileScreen(userId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.friendCode,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const FriendCodeScreen(),
      ),
      GoRoute(
        path: AppRoutes.referral,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const ReferralScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'profile',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (_, __) => const ProfileSettingsScreen(),
          ),
          GoRoute(
            path: 'privacy',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (_, __) => const PrivacyScreen(),
          ),
        ],
      ),
    ],
  );
});
