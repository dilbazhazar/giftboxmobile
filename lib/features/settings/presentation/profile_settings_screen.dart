import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../premium/data/premium_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/responsive.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/data/username_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/username_field.dart';
import '../../profile/presentation/avatar_actions.dart';
import '../../profile/presentation/avatar_viewer.dart';
import 'settings_tiles.dart';

/// Editable identity, immutable contact details, and the account-deletion
/// entry point both stores require to be reachable from inside the app.
class ProfileSettingsScreen extends ConsumerStatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  ConsumerState<ProfileSettingsScreen> createState() =>
      _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends ConsumerState<ProfileSettingsScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();

  UsernameStatus _usernameStatus = UsernameStatus.idle;
  String _initialName = '';
  String _initialUsername = '';
  String _initialBio = '';
  bool _prefilled = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _prefill(String fullName, String username, String bio) {
    if (_prefilled) return;
    _prefilled = true;
    _initialName = fullName;
    _initialUsername = username;
    _initialBio = bio;
    _nameController.text = fullName;
    _usernameController.text = username;
    _bioController.text = bio;
  }

  bool get _isNameValid => _nameController.text.trim().length >= 2;

  bool get _hasChanges =>
      _nameController.text.trim() != _initialName ||
      _usernameController.text != _initialUsername ||
      _bioController.text.trim() != _initialBio;

  bool get _canSave =>
      _hasChanges &&
      _isNameValid &&
      !_saving &&
      (_usernameController.text == _initialUsername ||
          _usernameStatus == UsernameStatus.available);

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context);

    setState(() => _saving = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(
            fullName: _nameController.text.trim(),
            username: _usernameController.text,
            bio: _bioController.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _initialName = _nameController.text.trim();
        _initialUsername = _usernameController.text;
        _initialBio = _bioController.text.trim();
      });
      AppFeedback.success(context, l10n.saved);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppFeedback.error(
        context,
        e.code == AppErrorCodes.usernameTaken
            ? l10n.usernameTaken
            : l10n.errorGeneric,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    _prefill(user.displayName, user.username, user.bio ?? '');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.myProfile),
        actions: [
          TextButton(
            onPressed: _canSave ? _save : null,
            child: _saving
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.primary,
                    ),
                  )
                : Text(l10n.save),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
          children: [
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: Semantics(
                label: user.avatar == null
                    ? l10n.editAvatarSemantics
                    : l10n.viewAvatarSemantics,
                button: true,
                child: GestureDetector(
                  onTap: () => showAvatarViewer(
                    context,
                    ref: ref,
                    media: user.avatar,
                    heroPrefix: avatarHeroPrefix('settings'),
                    isMine: true,
                  ),
                  onLongPress: () => showAvatarActions(context, ref),
                  child: Hero(
                    tag: '${avatarHeroPrefix('settings')}-0',
                    child: UserAvatar(
                      media: user.avatar,
                      fallbackLabel: user.displayName,
                      size: 88,
                      borderColor: palette.border,
                      borderWidth: 1,
                      isPremium: ref.watch(isPremiumProvider),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Label(l10n.fullName),
                  TextField(
                    controller: _nameController,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(hintText: l10n.fullNameHint),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  _Label(l10n.username),
                  UsernameField(
                    controller: _usernameController,
                    enabled: !_saving,
                    // The handle the account already owns must not read as
                    // taken while editing.
                    initialTakenAsAvailable: _initialUsername,
                    onStatusChanged: (status) =>
                        setState(() => _usernameStatus = status),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  _Label(l10n.bio),
                  TextField(
                    controller: _bioController,
                    enabled: !_saving,
                    maxLength: AppUser.maxBioLength,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: l10n.bioHint,
                      // Twenty characters is short enough that the counter is
                      // information rather than clutter — you can run out.
                      counterText:
                          '${_bioController.text.characters.length}'
                          '/${AppUser.maxBioLength}',
                    ),
                  ),
                ],
              ),
            ),

            SettingsSection(
              title: l10n.account,
              children: [
                _ReadOnlyRow(
                  icon: Icons.mail_outline,
                  label: l10n.emailAddress,
                  value: user.email ?? '—',
                ),
                _ReadOnlyRow(
                  icon: Icons.phone_outlined,
                  label: l10n.phoneNumber,
                  value: user.phoneNumber ?? '—',
                ),
                if (user.birthDate != null)
                  _ReadOnlyRow(
                    icon: Icons.cake_outlined,
                    label: l10n.birthDate,
                    value: _formatBirthDate(user.birthDate!),
                  ),
              ],
            ),

            const SizedBox(height: AppSpacing.xxxl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: OutlinedButton.icon(
                onPressed: () => _confirmDelete(context, ref),
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.error,
                  side: BorderSide(color: palette.error.withValues(alpha: 0.4)),
                ),
                icon: const Icon(Icons.delete_outline, size: 20),
                label: Text(l10n.deleteAccount),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The same reading the registration field produced: day, month, year.
String _formatBirthDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.'
    '${date.month.toString().padLeft(2, '0')}.'
    '${date.year}';

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// Contact details are proven at sign-up and are not editable afterwards —
/// shown with a lock so that reads as deliberate rather than broken.
class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(icon, size: 21, color: palette.mutedText),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                ),
                const SizedBox(height: 2),
                Text(value, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
          Tooltip(
            message: l10n.cannotBeChanged,
            child: Icon(Icons.lock_outline, size: 17, color: palette.mutedText),
          ),
        ],
      ),
    );
  }
}

/// Deletion is permanent, so it is spelled out before anything is destroyed.
Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);

  final confirmed = await showAppConfirm(
    context: context,
    icon: Icons.warning_amber_rounded,
    title: l10n.deleteAccountWarningTitle,
    message: l10n.deleteAccountWarningBody,
    note: l10n.deleteAccountConfirmHint,
    confirmLabel: l10n.deleteAccountContinue,
    cancelLabel: l10n.cancel,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;

  try {
    await ref.read(authControllerProvider.notifier).deleteAccount();
    if (!context.mounted) return;
    AppFeedback.success(context, l10n.deleteAccountDone);
  } on AppException catch (_) {
    if (!context.mounted) return;
    AppFeedback.error(context, l10n.errorGeneric);
  }
}
