import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart'
    show AppleLogoPainter;

import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/legal_notice.dart';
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
                  _ProviderButton(
                    label: l10n.continueWithApple,
                    icon: const AppleMark(),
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
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  // The two documents are reachable from the sentence that
                  // claims consent to them. Flat text here was a claim the
                  // app could not back up.
                  child: const LegalNotice(),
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

/// Apple's mark, painted from the path they publish.
///
/// Public so a test can lay it out and measure what was actually drawn —
/// which is the only way the squashing this fixed could have been caught.
///
/// The painter comes from Apple's own plugin rather than being traced here:
/// their guidelines forbid redrawing the mark, and a hand-made approximation
/// is a redrawing however close it lands.
///
/// The button around it is ours, so the two providers sit at the same height,
/// in the same font, reading the same sentence in the same language. Apple's
/// ready-made button was correct in isolation and wrong in a row of two —
/// it arrived in English, at its own size, in its own typeface.
class AppleMark extends StatelessWidget {
  const AppleMark({super.key});

  /// The glyph's true proportions, taken from Apple's own button, which sizes
  /// the mark `width: fontSize * (25 / 31), height: fontSize`.
  ///
  /// It has to be stated here because `CustomPaint`'s own `size` is only a
  /// preference: under the tight constraints of the button's icon slot it is
  /// ignored, and the painter is handed the square instead. That is what was
  /// happening — a 22×22 box, so the apple was drawn a quarter wider than it
  /// is, which reads as bloated and squat rather than as a wrong number.
  static const _ratio = 25 / 31;

  /// Slightly under the 22 the slot allows, so the solid glyph does not
  /// out-weigh Google's four-colour G beside it: a filled shape and an
  /// outlined one at the same height do not look the same height.
  static const _height = 20.0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        height: _height,
        width: _height * _ratio,
        child: CustomPaint(
          painter: AppleLogoPainter(color: context.palette.text),
        ),
      ),
    );
  }
}
