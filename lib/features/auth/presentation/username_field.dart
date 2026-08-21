import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/username_service.dart';

/// Handle input with a live availability check.
///
/// The `@` is part of the field furniture rather than the value, so the user
/// types the handle directly and what they see is what gets reserved. Checks
/// are debounced — one request per pause, not per keystroke.
class UsernameField extends ConsumerStatefulWidget {
  const UsernameField({
    super.key,
    required this.controller,
    required this.onStatusChanged,
    this.enabled = true,
    this.initialTakenAsAvailable,
  });

  final TextEditingController controller;
  final ValueChanged<UsernameStatus> onStatusChanged;
  final bool enabled;

  /// The handle the account already owns, which must not report as taken when
  /// editing an existing profile.
  final String? initialTakenAsAvailable;

  @override
  ConsumerState<UsernameField> createState() => _UsernameFieldState();
}

class _UsernameFieldState extends ConsumerState<UsernameField> {
  Timer? _debounce;
  UsernameStatus _status = UsernameStatus.idle;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    if (widget.controller.text.isNotEmpty) _schedule();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final normalized = UsernameRules.normalize(widget.controller.text);
    if (normalized != widget.controller.text) {
      // Keep the field showing exactly what will be reserved.
      widget.controller.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
      return;
    }
    _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    final value = widget.controller.text;

    if (value == widget.initialTakenAsAvailable) {
      _setStatus(UsernameStatus.available);
      return;
    }
    if (!UsernameRules.isValid(value)) {
      _setStatus(value.isEmpty ? UsernameStatus.idle : UsernameStatus.invalid);
      return;
    }

    _setStatus(UsernameStatus.checking);
    _debounce = Timer(const Duration(milliseconds: 450), () => _check(value));
  }

  Future<void> _check(String value) async {
    try {
      final available = await ref
          .read(usernameServiceProvider)
          .isAvailable(value);
      if (!mounted || widget.controller.text != value) return;
      _setStatus(available ? UsernameStatus.available : UsernameStatus.taken);
    } catch (_) {
      if (!mounted) return;
      _setStatus(UsernameStatus.error);
    }
  }

  void _setStatus(UsernameStatus status) {
    if (_status == status) return;
    setState(() => _status = status);
    widget.onStatusChanged(status);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final message = switch (_status) {
      UsernameStatus.available => (l10n.usernameAvailable, palette.success),
      UsernameStatus.taken => (l10n.usernameTaken, palette.error),
      UsernameStatus.invalid => (l10n.usernameInvalid, palette.error),
      UsernameStatus.error => (l10n.errorGeneric, palette.error),
      _ => (l10n.usernameHelp, palette.mutedText),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            LengthLimitingTextInputFormatter(UsernameRules.maxLength),
          ],
          decoration: InputDecoration(
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.lg, right: 2),
              child: Text(
                '@',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: palette.mutedText),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0),
            suffixIcon: _StatusIndicator(status: _status),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message.$1,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: message.$2),
        ),
      ],
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({required this.status});

  final UsernameStatus status;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      width: 46,
      child: Center(
        child: switch (status) {
          UsernameStatus.checking => SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: palette.mutedText,
            ),
          ),
          UsernameStatus.available => Icon(
            Icons.check_circle,
            size: 20,
            color: palette.success,
          ),
          UsernameStatus.taken ||
          UsernameStatus.invalid ||
          UsernameStatus.error => Icon(
            Icons.error_outline,
            size: 20,
            color: palette.error,
          ),
          UsernameStatus.idle => const SizedBox.shrink(),
        },
      ),
    );
  }
}
