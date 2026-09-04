import 'package:app_settings/app_settings.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ads/data/ad_consent.dart';
import '../../features/referral/data/referral_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../routing/app_routes.dart';
import '../widgets/app_sheet.dart';

/// The two things the app asks for once per cold start, in order.
///
/// First, notifications: if they are switched off, a card explains what is
/// being missed and offers the phone's own settings — offers, because the
/// system prompt is shown once ever, and after a refusal Settings is the only
/// door left. Second, the referral nudge: while there are invitation slots
/// unspent, a card says how many and offers the page.
///
/// One after the other, never on top of each other, and only once per process:
/// the flag lives in a provider, and providers live exactly as long as a cold
/// start's process does. Backgrounding and returning shows nothing, which is
/// what "cold start" means.
class LaunchPrompts {
  LaunchPrompts(this._ref);

  final Ref _ref;
  bool _shown = false;

  /// Runs the sequence. Safe to call again; only the first call shows.
  Future<void> show(BuildContext context) async {
    if (_shown) return;
    _shown = true;

    // App Tracking Transparency, first and unconditionally.
    //
    // This used to run lazily, the first time a rewarded advert was loaded —
    // which meant somebody who never opened the daily reward screen was never
    // asked, and App Review, looking for the prompt, could not find it
    // (Guideline 2.1, build 40). Asking here also puts the question where
    // Apple requires it: before anything that could track is initialised,
    // since the Mobile Ads SDK starts inside this same call, after the answer.
    //
    // It is not awaited into the cards below by accident: the system prompt
    // and one of our own sheets must never be on screen together.
    await AdConsent.instance.ensure();

    if (!context.mounted) return;

    if (await _notificationsOff()) {
      if (!context.mounted) return;
      await _askForNotifications(context);
    }

    final remaining = await _referralSlotsLeft();
    if (remaining > 0) {
      if (!context.mounted) return;
      await _nudgeReferral(context, remaining);
    }
  }

  /// Whether the phone would currently show this app's banners.
  Future<bool> _notificationsOff() async {
    try {
      // Firebase starts inside the push service, which runs after sign-in —
      // and this runs on the map's first frame, which is usually earlier.
      // Asking FirebaseMessaging before core exists throws, the catch below
      // swallowed it, and the card silently never appeared. Starting it here
      // is idempotent: whoever gets there first wins, the other reuses it.
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();

      final settings =
          await FirebaseMessaging.instance.getNotificationSettings();
      // Only a firm no. `notDetermined` means the system prompt has not run
      // yet — the push service asks it right after sign-in, and putting our
      // card in front of that would be asking twice in one breath.
      return settings.authorizationStatus == AuthorizationStatus.denied;
    } catch (error) {
      // No Firebase on this build — nothing to ask about.
      debugPrint('launch prompts: $error');
      return false;
    }
  }

  Future<int> _referralSlotsLeft() async {
    try {
      final mine = await _ref.read(referralRepositoryProvider).mine();
      return mine.remaining;
    } catch (error) {
      debugPrint('launch prompts: $error');
      return 0;
    }
  }

  Future<void> _askForNotifications(BuildContext context) async {
    final l10n = AppLocalizations.of(context);

    final go = await showAppConfirm(
      context: context,
      icon: Icons.notifications_active_outlined,
      title: l10n.notifPromptTitle,
      message: l10n.notifPromptBody,
      confirmLabel: l10n.notifPromptAllow,
      cancelLabel: l10n.promptDismiss,
    );

    if (go) {
      // Straight to this app's notification switch, not the Settings front
      // page: every screen between a decision and its switch loses people.
      await AppSettings.openAppSettings(type: AppSettingsType.notification);
    }
  }

  Future<void> _nudgeReferral(BuildContext context, int remaining) async {
    final l10n = AppLocalizations.of(context);

    final go = await showAppConfirm(
      context: context,
      title: l10n.referralPromptTitle,
      message: l10n.referralPromptBody(remaining),
      confirmLabel: l10n.referralPromptInvite,
      cancelLabel: l10n.promptDismiss,
      // The illustration, not an icon: this card is an invitation, and an
      // invitation with a face on it reads warmer than a glyph in a circle.
      header: Image.asset(
        'assets/brand/referral_icon.png',
        width: 96,
        height: 96,
      ),
    );

    if (go && context.mounted) {
      context.push(AppRoutes.referral);
    }
  }
}

final launchPromptsProvider = Provider<LaunchPrompts>(LaunchPrompts.new);
