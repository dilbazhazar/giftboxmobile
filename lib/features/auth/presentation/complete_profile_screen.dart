import 'package:flutter/gestures.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/config/legal_links.dart';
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
import 'package:image_picker/image_picker.dart';
import '../../profile/presentation/avatar_editor_screen.dart';
import '../../referral/data/referral_repository.dart';
import 'birth_date_field.dart';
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
  final _birthController = TextEditingController();
  final _referralController = TextEditingController();
  bool _kvkk = false;

  /// A photo chosen on this screen, replacing the provider's. Base64 because
  /// that is the shape the registration call already speaks.
  String? _avatarOverride;
  bool _showValidation = false;
  bool _prefilled = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _birthController.dispose();
    _referralController.dispose();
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

  DateTime? get _birthDate => BirthDateField.parse(_birthController.text);

  /// Old enough, by the same arithmetic the server uses.
  ///
  /// Drawn here as well as there so nobody fills in a whole form and is
  /// refused at the end — but the server is the one that decides, because a
  /// client is a messenger.
  bool get _isOldEnough {
    final birth = _birthDate;
    if (birth == null) return false;
    return BirthDateField.ageOn(birth, DateTime.now()) >= _minimumAge;
  }

  static const _minimumAge = 18;

  /// The server's verdict on the referral code, shown at the field it
  /// belongs to rather than in the generic banner.
  String? get _referralError {
    final l10n = AppLocalizations.of(context);
    final error = ref.read(authControllerProvider).error;
    return switch (error?.code) {
      'REFERRAL_INVALID' => l10n.referralInvalid,
      'REFERRAL_EXHAUSTED' => l10n.referralExhausted,
      _ => null,
    };
  }

  String? get _birthError {
    if (!_showValidation) return null;
    final l10n = AppLocalizations.of(context);
    if (_birthDate == null) return l10n.birthDateInvalid;
    if (!_isOldEnough) return l10n.birthDateTooYoung;
    return null;
  }

  bool get _canSubmit =>
      _isNameValid &&
      _isPhoneValid &&
      _gender != null &&
      _isOldEnough &&
      _kvkk &&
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

  /// The calendar, opened on a plausible year rather than on today.
  ///
  /// A date picker that starts in 2026 asks somebody born in 1988 to swipe
  /// through four hundred months. It opens on the youngest date that is
  /// allowed, which is also the boundary most people near it are aiming at.
  /// The same three steps the profile screen uses — sheet, picker, crop —
  /// ending in state instead of an upload, because there is no account to
  /// upload to yet. The photo travels with the registration call.
  Future<void> _pickAvatar() async {
    final l10n = AppLocalizations.of(context);

    final source = await showAppActionSheet(
      context: context,
      title: l10n.editAvatar,
      cancelLabel: l10n.cancel,
      actions: [
        AppSheetAction(
          label: l10n.chooseFromGallery,
          icon: Icons.photo_library_outlined,
          value: 'gallery',
        ),
        AppSheetAction(
          label: l10n.takePhoto,
          icon: Icons.photo_camera_outlined,
          value: 'camera',
        ),
      ],
    );
    if (source == null || !mounted) return;

    final picked = await ImagePicker().pickImage(
      source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    final cropped = await AvatarEditorScreen.open(context, bytes);
    if (cropped == null || !mounted) return;

    setState(() => _avatarOverride = base64Encode(cropped));
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final newest = DateTime(now.year - _minimumAge, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25, 1, 1),
      firstDate: DateTime(1900),
      lastDate: newest,
      helpText: AppLocalizations.of(context).birthDate,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _birthController.text =
          '${picked.day.toString().padLeft(2, '0')}.'
          '${picked.month.toString().padLeft(2, '0')}.'
          '${picked.year}';
    });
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
          // ISO on the wire. The dots are a Turkish reading of a date, not a
          // format a server should have to parse.
          birthDate:
              '${_birthDate!.year.toString().padLeft(4, '0')}-'
              '${_birthDate!.month.toString().padLeft(2, '0')}-'
              '${_birthDate!.day.toString().padLeft(2, '0')}',
          referralCode: _referralController.text.trim().isEmpty
              ? null
              : _referralController.text.trim(),
          avatarBase64: _avatarOverride,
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
                        avatarBase64: _avatarOverride ?? pending?.avatarBase64,
                        avatarUrl: pending?.photoUrl,
                        email: pending?.email ?? '',
                        onEdit: busy ? null : _pickAvatar,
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

                      _FieldLabel(l10n.birthDate),
                      BirthDateField(
                        controller: _birthController,
                        enabled: !busy,
                        error: _birthError,
                        onChanged: () {
                          if (_showValidation) setState(() {});
                        },
                        onPick: _pickBirthDate,
                      ),
                      const SizedBox(height: 6),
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
                              l10n.birthDateLocked,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: palette.mutedText),
                            ),
                          ),
                        ],
                      ),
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

                      const SizedBox(height: AppSpacing.xl),

                      // A friend's code, optional. The two amounts under it
                      // come from the server: they are a campaign knob turned
                      // in the database, and a number typed here would keep
                      // promising the old campaign in every unupdated app.
                      _FieldLabel(l10n.referralField),
                      TextField(
                        controller: _referralController,
                        enabled: !busy,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: l10n.referralFieldHint,
                          errorText: _referralError,
                        ),
                        onChanged: (_) {
                          if (_showValidation) setState(() {});
                        },
                      ),
                      Consumer(
                        builder: (context, ref, _) {
                          final config = ref
                              .watch(referralConfigProvider)
                              .valueOrNull;
                          if (config == null) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              l10n.referralFieldBody(
                                config.inviteeReward,
                                config.referrerReward,
                              ),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: palette.mutedText),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: AppSpacing.xl),
                      _KvkkConsent(
                        value: _kvkk,
                        enabled: !busy,
                        error: _showValidation && !_kvkk
                            ? l10n.kvkkRequired
                            : null,
                        onChanged: (value) => setState(() => _kvkk = value),
                      ),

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
    this.onEdit,
  });

  final String? avatarBase64;
  final String? avatarUrl;
  final String email;

  /// Opens the pick-and-crop flow. Null while the form is submitting.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bytes = avatarBase64 == null ? null : base64Decode(avatarBase64!);

    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surface2,
                // A quiet ring, not the accent: the red border read as a
                // warning wrapped around somebody's face, and this screen is
                // a welcome.
                border: Border.all(color: palette.border, width: 1.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: bytes != null
                  ? Image.memory(bytes, fit: BoxFit.cover)
                  // The encoded copy can fail; the provider URL is the fallback.
                  : (avatarUrl != null && avatarUrl!.isNotEmpty)
                  ? Image.network(
                      avatarUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.person,
                        size: 40,
                        color: palette.mutedText,
                      ),
                    )
                  : Icon(Icons.person, size: 40, color: palette.mutedText),
            ),
            // The pencil, where every app puts it. The provider's photo is a
            // starting point, not a sentence.
            Positioned(
              right: 0,
              bottom: 0,
              child: Material(
                color: palette.primary,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onEdit,
                  child: const SizedBox(
                    width: 28,
                    height: 28,
                    child: Icon(Icons.edit, size: 15, color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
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

/// The KVKK notice, accepted deliberately.
///
/// A separate consent from the terms, because it is a separate thing under a
/// separate law: Turkish data protection requires that people be *informed*
/// about processing, and being informed is not the same as agreeing to a
/// contract. Bundling the two into one sentence would make neither of them
/// count.
///
/// Unticked by default, and the button above it will not fire until it is
/// ticked — a pre-ticked box is not consent in any reading of the law that
/// matters.
class _KvkkConsent extends StatefulWidget {
  const _KvkkConsent({
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.error,
  });

  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final String? error;

  @override
  State<_KvkkConsent> createState() => _KvkkConsentState();
}

class _KvkkConsentState extends State<_KvkkConsent> {
  final _notice = TapGestureRecognizer();

  @override
  void dispose() {
    _notice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);

    _notice.onTap = () => LegalLinks.open(LegalLinks.kvkk(locale));

    final base = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: palette.mutedText);

    final link = base.copyWith(
      color: palette.primary,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: palette.primary,
    );

    // The document's name is found inside the sentence rather than
    // concatenated around it, so Turkish and English word order both work.
    final sentence = l10n.kvkkConsent;
    final name = l10n.kvkkNotice;
    final at = sentence.indexOf(name);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: Checkbox(
                value: widget.value,
                onChanged: widget.enabled
                    ? (v) => widget.onChanged(v ?? false)
                    : null,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              // Tapping the words toggles the box; tapping the document's
              // name opens it. Anything else asks people to hit a 26-point
              // square.
              child: GestureDetector(
                onTap: widget.enabled
                    ? () => widget.onChanged(!widget.value)
                    : null,
                behavior: HitTestBehavior.opaque,
                child: Text.rich(
                  TextSpan(
                    children: at < 0
                        ? [TextSpan(text: sentence, style: base)]
                        : [
                            TextSpan(
                              text: sentence.substring(0, at),
                              style: base,
                            ),
                            TextSpan(
                              text: name,
                              style: link,
                              recognizer: _notice,
                            ),
                            TextSpan(
                              text: sentence.substring(at + name.length),
                              style: base,
                            ),
                          ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (widget.error != null) ...[
          const SizedBox(height: 6),
          Text(
            widget.error!,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: palette.error),
          ),
        ],
      ],
    );
  }
}
