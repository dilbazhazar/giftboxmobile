import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../premium/data/premium_controller.dart';
import '../../../core/config/legal_links.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/responsive.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../messages/data/message_policy_repository.dart';
import 'language_picker.dart';
import 'message_policy_picker.dart';
import 'settings_tiles.dart';
import 'theme_picker.dart';
import '../../../core/widgets/app_feedback.dart';
import '../data/presence_repository.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final settings = ref.watch(settingsControllerProvider);
    final messagePolicy = ref.watch(messagePolicyProvider);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.settings),
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
          children: [
            SettingsSection(
              title: l10n.account,
              children: [
                SettingsTile(
                  icon: Icons.person_outline,
                  leadingWidget: UserAvatar(
                    media: user?.avatar,
                    fallbackLabel: user?.displayName,
                    size: 30,
                    // Through the provider rather than off the user, so a
                    // purchase shows here before the next profile fetch.
                    isPremium: ref.watch(isPremiumProvider),
                  ),
                  title: l10n.myProfile,
                  subtitle: user == null ? null : '@${user.username}',
                  onTap: () => context.push(AppRoutes.profileSettings),
                ),
                _PlanTile(isPremium: ref.watch(isPremiumProvider)),
                SettingsTile(
                  icon: Icons.card_giftcard_rounded,
                  // The campaign's own face, not a glyph: the same
                  // illustration the launch card and the page wear, so the
                  // three read as one feature.
                  leadingWidget: Image.asset(
                    'assets/brand/referral_icon.png',
                    width: 30,
                    height: 30,
                  ),
                  title: l10n.referralTitle,
                  subtitle: l10n.referralSettingsBody,
                  onTap: () => context.push(AppRoutes.referral),
                ),
              ],
            ),

            SettingsSection(
              title: l10n.privacy,
              children: [
                SettingsTile(
                  icon: Icons.shield_outlined,
                  title: l10n.blockedAndRemoved,
                  subtitle: l10n.blockedAndRemovedBody,
                  onTap: () => context.push(AppRoutes.privacySettings),
                ),
                SettingsTile(
                  icon: Icons.forum_outlined,
                  title: l10n.messageRequestsSetting,
                  subtitle: messagePolicyDetail(l10n, messagePolicy),
                  trailing: Text(
                    messagePolicyLabel(l10n, messagePolicy),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: palette.mutedText),
                  ),
                  onTap: () => showMessagePolicyPicker(context),
                ),
                SettingsTile(
                  icon: Icons.circle_outlined,
                  title: l10n.onlineStatus,
                  subtitle: l10n.onlineStatusBody,
                  // A switch, not a picker: it is one boolean, and burying it
                  // behind a sheet would make it look like a bigger decision
                  // than it is.
                  trailing: Switch(
                    value: ref.watch(presenceProvider),
                    onChanged: (value) => _setPresence(context, ref, value),
                  ),
                ),
              ],
            ),

            SettingsSection(
              title: l10n.preferences,
              children: [
                SettingsTile(
                  icon: Icons.vibration,
                  title: l10n.hapticFeedback,
                  subtitle: l10n.hapticFeedbackBody,
                  trailing: Switch(
                    value: settings.haptics,
                    onChanged: (value) => ref
                        .read(settingsControllerProvider.notifier)
                        .setHaptics(value),
                  ),
                ),
                SettingsTile(
                  icon: Icons.notifications_active_outlined,
                  title: l10n.inAppSound,
                  subtitle: l10n.inAppSoundBody,
                  trailing: Switch(
                    value: settings.appSound,
                    onChanged: (value) => ref
                        .read(settingsControllerProvider.notifier)
                        .setAppSound(value),
                  ),
                ),
                SettingsTile(
                  icon: Icons.volume_up_outlined,
                  title: l10n.tapSound,
                  subtitle: l10n.tapSoundBody,
                  trailing: Switch(
                    value: settings.tapSound,
                    onChanged: (value) => ref
                        .read(settingsControllerProvider.notifier)
                        .setTapSound(value),
                  ),
                ),
                SettingsTile(
                  icon: Icons.palette_outlined,
                  title: l10n.theme,
                  // The current choice is legible without opening the picker.
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ThemePreview(mode: settings.themeMode),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        themeModeLabel(l10n, settings.themeMode),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => showThemePicker(context, ref),
                ),
                SettingsTile(
                  icon: Icons.translate,
                  title: l10n.language,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LanguageBadge(flag: languageFlag(settings.locale)),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        languageLabel(l10n, settings.locale),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => showLanguagePicker(context, ref),
                ),
              ],
            ),

            // The documents and a way to reach a person. Consent is collected
            // at sign-up, but "the user can review the terms" means reachable
            // afterwards too — and a user-generated-content app is expected to
            // publish contact information somewhere the reviewer can find it
            // without leaving the app.
            SettingsSection(
              title: l10n.about,
              children: [
                SettingsTile(
                  icon: Icons.description_outlined,
                  title: l10n.termsOfUse,
                  onTap: () => LegalLinks.open(
                    LegalLinks.terms(Localizations.localeOf(context)),
                  ),
                ),
                SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: l10n.privacyPolicy,
                  onTap: () => LegalLinks.open(
                    LegalLinks.privacy(Localizations.localeOf(context)),
                  ),
                ),
                SettingsTile(
                  icon: Icons.help_outline,
                  title: l10n.support,
                  subtitle: l10n.supportBody,
                  onTap: () => LegalLinks.open(
                    LegalLinks.support(Localizations.localeOf(context)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xxxl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: OutlinedButton.icon(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.error,
                  side: BorderSide(color: palette.error.withValues(alpha: 0.4)),
                ),
                icon: const Icon(Icons.logout, size: 20),
                label: Text(l10n.logout),
              ),
            ),

            if (kDebugMode) ...[
              const SizedBox(height: AppSpacing.xl),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: Text(
                  '${AppConfig.environment.name} · '
                  'auth ${AppConfig.useLiveAuth ? 'live' : 'mock'} · '
                  'giftbox ${AppConfig.useLiveGiftboxes ? 'live' : 'mock'} · '
                  'sosyal ${AppConfig.useMockData ? 'mock' : 'live'}\n'
                  '${AppConfig.apiBaseUrl}\n'
                  '${AppConfig.realtimeBaseUrl}',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: palette.mutedText),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Saves the online-status switch, and says so if it did not take.
Future<void> _setPresence(
  BuildContext context,
  WidgetRef ref,
  bool shares,
) async {
  final l10n = AppLocalizations.of(context);
  try {
    AppHaptics.selection();
    await ref.read(presenceProvider.notifier).set(shares: shares);
  } catch (_) {
    if (!context.mounted) return;
    AppFeedback.error(context, l10n.errorGeneric);
  }
}

/// Where this account stands, and the one tap that changes it.
///
/// Two destinations behind one row, chosen by what the account already has: a
/// subscriber wants the page that shows their plan and renewal date, and
/// somebody without one wants the page that sells it. A single row that
/// answers "what am I on" and "how do I change it" is why it reads the state
/// rather than being two rows, one of which is always wrong for the reader.
class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.isPremium});

  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return SettingsTile(
      icon: isPremium ? Icons.workspace_premium_outlined : Icons.star_outline,
      title: l10n.myPlan,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isPremium) ...[
            const PremiumTick(size: 17),
            const SizedBox(width: 5),
          ],
          Text(
            isPremium ? l10n.planPremium : l10n.planFree,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: isPremium ? AppColors.premium : palette.mutedText,
              fontWeight: isPremium ? FontWeight.w700 : null,
            ),
          ),
        ],
      ),
      onTap: () => context.push(
        isPremium ? AppRoutes.manageSubscription : AppRoutes.premium,
      ),
    );
  }
}
