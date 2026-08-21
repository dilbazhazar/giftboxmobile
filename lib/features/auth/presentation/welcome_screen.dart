import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/auth_repository.dart';
import 'auth_controller.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  bool get _isApplePlatform => !kIsWeb && Platform.isIOS;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final auth = ref.watch(authControllerProvider);
    final busy = auth.status == AuthStatus.authenticating;

    return Scaffold(
      body: SafeArea(
        child: PageWidth(
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Column(
              children: [
                const Spacer(flex: 3),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: palette.border),
                    boxShadow: [
                      BoxShadow(
                        color: palette.shadow,
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Center(child: GiftGlyph(size: 52)),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  l10n.appName,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.welcomeTagline,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: palette.mutedText),
                ),
                const Spacer(flex: 4),
                _ProviderButton(
                  label: l10n.continueWithGoogle,
                  icon: const _GoogleMark(),
                  loading: busy && auth.pendingProvider == AuthProvider.google,
                  enabled: !busy,
                  onPressed: () => ref
                      .read(authControllerProvider.notifier)
                      .signIn(AuthProvider.google),
                ),
                if (_isApplePlatform) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ProviderButton(
                    label: l10n.continueWithApple,
                    icon: Icon(Icons.apple, size: 22, color: palette.text),
                    loading: busy && auth.pendingProvider == AuthProvider.apple,
                    enabled: !busy,
                    onPressed: () => ref
                        .read(authControllerProvider.notifier)
                        .signIn(AuthProvider.apple),
                  ),
                ],
                if (auth.error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    switch (auth.error!.code) {
                      AppErrorCodes.signInConfiguration =>
                        l10n.errorSignInConfiguration,
                      AppErrorCodes.signInFailed => l10n.errorSignInFailed,
                      _ => l10n.errorGeneric,
                    },
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: palette.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => ref
                            .read(authControllerProvider.notifier)
                            .signIn(AuthProvider.email),
                  child: Text(
                    l10n.continueWithEmail,
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: palette.mutedText),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Text(
                    l10n.termsNotice,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.loading = false,
    this.enabled = true,
  });

  final String label;
  final Widget icon;
  final VoidCallback onPressed;
  final bool loading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        backgroundColor: palette.surface,
        side: BorderSide(color: palette.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 22,
            child: loading
                ? CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.primary,
                  )
                : icon,
          ),
          const SizedBox(width: AppSpacing.md),
          Text(label),
        ],
      ),
    );
  }
}

/// Placeholder mark. Replace with the official Google branding asset when
/// `google_sign_in` is wired up — Google's guidelines require their artwork.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      child: const Text(
        'G',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Color(0xFF4285F4),
          height: 1.1,
        ),
      ),
    );
  }
}
