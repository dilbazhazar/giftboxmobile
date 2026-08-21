import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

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

  /// The height both buttons share, so the two providers read as equals
  /// rather than as a main choice and an afterthought.
  static const double _buttonHeight = 52;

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
                  _AppleButton(
                    loading:
                        busy && auth.pendingProvider == AuthProvider.apple,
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
        minimumSize: const Size.fromHeight(WelcomeScreen._buttonHeight),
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

/// Google's own mark, rendered from the file they publish.
///
/// Not drawn here and not recoloured: Google's branding terms forbid altering
/// the mark, and a hand-made approximation is an alteration however close it
/// looks. The four-colour G is the same in light and dark themes because that
/// is how they ship it.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/brand/google_g.svg',
    width: 20,
    height: 20,
    semanticsLabel: 'Google',
  );
}

/// Apple's own button, in the black style.
///
/// Deliberately theirs rather than one of ours wearing their logo. Apple's
/// guidelines fix the mark, the corner radius, the minimum size and the
/// wording per language, and the plugin ships all of it — including the
/// translated label, which a hand-built button would have to carry itself and
/// would get wrong in some locale.
///
/// It looks different from the Google button above, and that is correct: this
/// is the shape people already recognise as Sign in with Apple.
class _AppleButton extends StatelessWidget {
  const _AppleButton({
    required this.onPressed,
    required this.loading,
    required this.enabled,
  });

  final VoidCallback onPressed;
  final bool loading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      // The button's own label cannot show progress, so the whole thing is
      // replaced rather than left looking idle mid-sheet.
      return Container(
        height: WelcomeScreen._buttonHeight,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        alignment: Alignment.center,
        child: const SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        ),
      );
    }

    return SizedBox(
      height: WelcomeScreen._buttonHeight,
      child: IgnorePointer(
        ignoring: !enabled,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: SignInWithAppleButton(
            onPressed: onPressed,
            style: SignInWithAppleButtonStyle.black,
            height: WelcomeScreen._buttonHeight,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
    );
  }
}
