import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/legal_notice.dart';
import '../../../core/utils/countries.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/username_service.dart';
import 'auth_controller.dart';
import 'country_picker.dart';
import '../domain/gender.dart';
import 'gender_choice.dart';
import 'username_field.dart';

/// The screen that actually creates the account.
///
/// Until "complete sign-up" succeeds the user does not exist: the provider
/// identity is held in memory, no token is stored, and leaving discards
/// everything. See [AuthController.cancelRegistration].
class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();

  Country _country = Countries.turkey;
  UsernameStatus _usernameStatus = UsernameStatus.idle;
  Gender? _gender;
  bool _showValidation = false;
  bool _prefilled = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  /// Seeds the form from the provider identity, once.
  void _prefill(String email, String? displayName) {
    if (_prefilled) return;
    _prefilled = true;
    _nameController.text = displayName ?? '';
    _usernameController.text = UsernameRules.suggestFrom(
      email,
      displayName: displayName,
    );
  }

  String get _digits => _phoneController.text.replaceAll(RegExp(r'\D'), '');

  /// Whether a number has been started at all.
  bool get _hasPhone => _digits.isNotEmpty;

  /// Valid, or absent — which is also fine.
  ///
  /// The field stopped being required because Apple's 5.1.1(v) forbids
  /// demanding personal information that is not directly relevant to the core
  /// functionality, and nothing in this app sends to a number, signs in with
  /// one, or verifies one. A half-typed number is still worth catching; an
  /// empty one is somebody declining, which is their answer.
  bool get _isPhoneValid {
    if (!_hasPhone) return true;
    final length = _country.nationalLength;
    if (length != null) return _digits.length == length;
    return _digits.length >= 6 && _digits.length <= 15;
  }

  bool get _isNameValid => _nameController.text.trim().length >= 2;

  bool get _canSubmit =>
      _isNameValid &&
      _isPhoneValid &&
      _gender != null &&
      _usernameStatus == UsernameStatus.available;

  Future<void> _pickCountry() async {
    final selected = await showCountryPicker(context, _country);
    if (selected != null && mounted) {
      setState(() {
        _country = selected;
        _showValidation = false;
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _showValidation = true);
    if (!_canSubmit) return;

    await ref
        .read(authControllerProvider.notifier)
        .completeRegistration(
          fullName: _nameController.text.trim(),
          username: _usernameController.text,
          // E.164 is the only phone format worth storing, and an empty
          // string is how "none" travels — the server reads it as absent.
          phoneNumber: _hasPhone ? '+${_country.dialCode}$_digits' : '',
          gender: _gender!,
        );
  }

  Future<void> _confirmCancel() async {
    final l10n = AppLocalizations.of(context);

    final discard = await showAppConfirm(
      context: context,
      icon: Icons.exit_to_app_rounded,
      title: l10n.cancelSignUpTitle,
      message: l10n.cancelSignUpBody,
      confirmLabel: l10n.cancelSignUpConfirm,
      cancelLabel: l10n.cancelSignUpKeep,
      destructive: true,
    );

    if (discard) {
      await ref.read(authControllerProvider.notifier).cancelRegistration();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final auth = ref.watch(authControllerProvider);
    final pending = auth.pending;
    final busy = auth.status == AuthStatus.registering;

    if (pending != null) _prefill(pending.email, pending.displayName);

    return PopScope(
      // Back must go through the same confirmation as the close button;
      // silently dropping out would be indistinguishable from a crash.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) _confirmCancel();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: busy ? null : _confirmCancel,
          ),
          title: Text(l10n.completeSignUpTitle),
        ),
        body: SafeArea(
          child: PageWidth(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    children: [
                      const SizedBox(height: AppSpacing.lg),
                      _IdentityHeader(
                        avatarBase64: pending?.avatarBase64,
                        avatarUrl: pending?.photoUrl,
                        email: pending?.email ?? '',
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Text(
                        l10n.completeSignUpBody,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),

                      _FieldLabel(l10n.fullName),
                      TextField(
                        controller: _nameController,
                        enabled: !busy,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {
                          if (_showValidation) setState(() {});
                        },
                        decoration: InputDecoration(
                          hintText: l10n.fullNameHint,
                          errorText: _showValidation && !_isNameValid
                              ? l10n.fullNameRequired
                              : null,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      _FieldLabel(l10n.username),
                      UsernameField(
                        controller: _usernameController,
                        enabled: !busy,
                        onStatusChanged: (status) =>
                            setState(() => _usernameStatus = status),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      _FieldLabel(l10n.phoneNumberOptional),
                      _PhoneField(
                        country: _country,
                        controller: _phoneController,
                        onPickCountry: _pickCountry,
                        enabled: !busy,
                        onChanged: () {
                          if (_showValidation) setState(() {});
                        },
                        onSubmitted: (_) => _submit(),
                      ),
                      if (_showValidation && _hasPhone && !_isPhoneValid) ...[
                        const SizedBox(height: 6),
                        Text(
                          _country.nationalLength == null
                              ? l10n.phoneInvalid
                              : l10n.phoneDigitsRequired(
                                  _country.nationalLength!,
                                ),
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: palette.error),
                        ),
                      ],

                      const SizedBox(height: AppSpacing.xl),

                      _FieldLabel(l10n.gender),
                      GenderChoice(
                        value: _gender,
                        enabled: !busy,
                        onChanged: (value) => setState(() => _gender = value),
                      ),
                      const SizedBox(height: 8),
                      // Said before the choice is made rather than after. It
                      // is the only field on this form that cannot be edited
                      // from the profile afterwards, and finding that out
                      // later is finding it out too late.
                      Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 13,
                            color: palette.mutedText,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              l10n.genderOnce,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: palette.mutedText),
                            ),
                          ),
                        ],
                      ),
                      if (_showValidation && _gender == null) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.genderRequired,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: palette.error),
                        ),
                      ],

                      if (auth.error != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _ErrorBanner(error: auth.error!),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  // Repeated here, above the button that actually creates the
                  // account. The welcome screen's copy is shown before a
                  // provider sheet that can be cancelled; this is the tap that
                  // makes somebody a user, and it is the one that has to be
                  // able to say what they agreed to.
                  child: const LegalNotice(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.lg,
                  ),
                  child: ElevatedButton(
                    onPressed: busy ? null : _submit,
                    child: busy
                        ? SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.onPrimary,
                            ),
                          )
                        : Text(l10n.completeSignUp),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

/// Avatar and email straight from the provider — shown, not edited.
class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader({
    required this.avatarBase64,
    required this.avatarUrl,
    required this.email,
  });

  final String? avatarBase64;
  final String? avatarUrl;
  final String email;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bytes = avatarBase64 == null ? null : base64Decode(avatarBase64!);

    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.surface2,
            border: Border.all(color: palette.primary, width: 2.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: bytes != null
              ? Image.memory(bytes, fit: BoxFit.cover)
              // The encoded copy can fail; the provider URL is the fallback.
              : (avatarUrl != null && avatarUrl!.isNotEmpty)
              ? Image.network(
                  avatarUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Icon(Icons.person, size: 40, color: palette.mutedText),
                )
              : Icon(Icons.person, size: 40, color: palette.mutedText),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mail_outline, size: 15, color: palette.mutedText),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                email,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.error});

  final AppException error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final message = switch (error.code) {
      AppErrorCodes.phoneAlreadyRegistered => l10n.phoneAlreadyRegistered,
      AppErrorCodes.usernameTaken => l10n.usernameTaken,
      _ => l10n.errorGeneric,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.error.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 18, color: palette.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: palette.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({
    required this.country,
    required this.controller,
    required this.onPickCountry,
    required this.enabled,
    required this.onChanged,
    required this.onSubmitted,
  });

  final Country country;
  final TextEditingController controller;
  final VoidCallback onPickCountry;
  final bool enabled;
  final VoidCallback onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      children: [
        InkWell(
          onTap: enabled ? onPickCountry : null,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              children: [
                Text(country.flag, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '+${country.dialCode}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(width: 2),
                Icon(Icons.expand_more, size: 18, color: palette.mutedText),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            onChanged: (_) => onChanged(),
            onSubmitted: onSubmitted,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(country.nationalLength ?? 15),
            ],
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(letterSpacing: 1.2),
            decoration: InputDecoration(
              hintText: country.nationalLength == 10 ? '5XX XXX XX XX' : null,
              counterText: '',
            ),
          ),
        ),
      ],
    );
  }
}
