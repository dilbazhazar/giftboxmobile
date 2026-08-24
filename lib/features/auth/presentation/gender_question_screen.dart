import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/gender.dart';
import 'auth_controller.dart';
import 'gender_choice.dart';

/// The question an account older than the question has to answer.
///
/// Registration collects this now, so only accounts that predate it ever see
/// this screen — once each, and then never again. It is a screen rather than a
/// banner or a sheet because there is nothing useful to do underneath it: an
/// account with no answer cannot be filtered and cannot be shown in Discover,
/// so a dismissible prompt would leave people in a half-working app wondering
/// why the map kept ignoring them.
///
/// There is no way past it and no way back. Signing out is the only other
/// door, and it is on the screen, because trapping somebody in a question is
/// worse than losing them at it.
class GenderQuestionScreen extends ConsumerStatefulWidget {
  const GenderQuestionScreen({super.key});

  @override
  ConsumerState<GenderQuestionScreen> createState() =>
      _GenderQuestionScreenState();
}

class _GenderQuestionScreenState extends ConsumerState<GenderQuestionScreen> {
  Gender? _value;
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    final value = _value;
    if (value == null || _busy) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).setGender(value);
      // No navigation. The router is watching the account and moves on by
      // itself the moment the answer lands — pushing from here as well would
      // race it, and one of the two would win by a frame.
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.code == AppErrorCodes.genderAlreadySet
            ? AppLocalizations.of(context).genderAlreadySet
            : AppLocalizations.of(context).errorGeneric;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppLocalizations.of(context).errorGeneric;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: PageWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Column(
              children: [
                const Spacer(),

                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.primary.withValues(alpha: 0.10),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 30,
                    color: palette.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                Text(
                  l10n.genderQuestion,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.genderQuestionBody,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: palette.mutedText),
                ),
                const SizedBox(height: AppSpacing.xxl),

                GenderChoice(
                  value: _value,
                  enabled: !_busy,
                  onChanged: (value) => setState(() {
                    _value = value;
                    _error = null;
                  }),
                ),

                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 13,
                      color: palette.mutedText,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        l10n.genderOnce,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                  ],
                ),

                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: palette.error),
                  ),
                ],

                const Spacer(),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _value == null || _busy ? null : _submit,
                    child: _busy
                        ? SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.onPrimary,
                            ),
                          )
                        : Text(l10n.next),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                // The other door. A question with no way out is a way to lose
                // an account permanently rather than for one screen.
                TextButton(
                  onPressed: _busy
                      ? null
                      : () =>
                            ref.read(authControllerProvider.notifier).signOut(),
                  child: Text(
                    l10n.logout,
                    style: TextStyle(color: palette.mutedText),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
