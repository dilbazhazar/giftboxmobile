import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media/data/cloudflare_image_url_builder.dart';
import '../../media/domain/media.dart';
import '../data/avatar_repository.dart';
import 'avatar_editor_screen.dart';

/// The menu behind your own avatar.
///
/// Editing lives on the avatar itself rather than behind Settings → Profile →
/// Change photo: the thing you want to change is the thing you press.
Future<void> showAvatarActions(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final avatar = ref.read(currentUserProvider)?.avatar;

  AppHaptics.selection();

  final choice = await showAppActionSheet(
    context: context,
    title: l10n.myProfile,
    cancelLabel: l10n.cancel,
    actions: [
      AppSheetAction(
        label: l10n.editAvatar,
        icon: Icons.photo_camera_outlined,
        value: 'edit',
      ),
      // Re-cropping needs no gallery trip and no upload of anything new: it
      // is the framing that was wrong, not the photo.
      if (avatar != null)
        AppSheetAction(
          label: l10n.recropAvatar,
          icon: Icons.crop_rotate,
          value: 'recrop',
        ),
      if (avatar != null)
        AppSheetAction(
          label: l10n.removeAvatar,
          icon: Icons.delete_outline,
          value: 'remove',
          destructive: true,
        ),
    ],
  );
  if (choice == null || !context.mounted) return;

  switch (choice) {
    case 'remove':
      await _remove(context, ref);
    case 'recrop':
      await _recrop(context, ref, avatar!);
    default:
      await _edit(context, ref);
  }
}

/// Re-frames the photo already on the account.
Future<void> _recrop(
  BuildContext context,
  WidgetRef ref,
  Media avatar,
) async {
  final l10n = AppLocalizations.of(context);

  final bytes = await _bytesOf(avatar);
  if (!context.mounted) return;
  if (bytes == null) {
    AppFeedback.error(context, l10n.avatarLoadFailed);
    return;
  }

  final cropped = await AvatarEditorScreen.open(context, bytes);
  if (cropped == null || !context.mounted) return;

  await _save(context, ref, cropped);
}

/// The raw bytes behind a stored avatar, wherever it happens to live.
Future<Uint8List?> _bytesOf(Media avatar) async {
  try {
    final inline = avatar.base64Bytes;
    if (inline != null && inline.isNotEmpty) return base64Decode(inline);

    final path = avatar.localPath;
    if (path != null && path.isNotEmpty) return await File(path).readAsBytes();

    // The largest variant: cropping a thumbnail would bake its blur in.
    final url = CloudflareImageUrlBuilder.source(avatar, MediaVariant.avatarLarge);
    if (url == null || !url.startsWith('http')) return null;

    final response = await Dio().get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data;
    return data == null ? null : Uint8List.fromList(data);
  } catch (_) {
    return null;
  }
}

Future<void> _edit(BuildContext context, WidgetRef ref) async {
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
  if (source == null || !context.mounted) return;

  final picked = await ImagePicker().pickImage(
    source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
    // Plenty for a 512px avatar, and it keeps decoding cheap on old phones.
    maxWidth: 1600,
    maxHeight: 1600,
  );
  if (picked == null || !context.mounted) return;

  final bytes = await picked.readAsBytes();
  if (!context.mounted) return;

  final cropped = await AvatarEditorScreen.open(context, bytes);
  if (cropped == null || !context.mounted) return;

  await _save(context, ref, cropped);
}

Future<void> _save(
  BuildContext context,
  WidgetRef ref,
  Uint8List cropped,
) async {
  final l10n = AppLocalizations.of(context);
  try {
    await ref.read(avatarRepositoryProvider).update(cropped);
    await ref.read(authControllerProvider.notifier).refreshUser();
    if (!context.mounted) return;
    AppFeedback.success(context, l10n.avatarUpdated);
  } catch (_) {
    if (!context.mounted) return;
    // The old avatar is still in place: the write is what failed, not the
    // account.
    AppFeedback.error(
      context,
      l10n.avatarFailed,
      description: l10n.avatarFailedBody,
    );
  }
}

Future<void> _remove(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);

  final confirmed = await showAppConfirm(
    context: context,
    icon: Icons.delete_outline,
    title: l10n.removeAvatarTitle,
    message: l10n.removeAvatarBody,
    confirmLabel: l10n.removeAvatar,
    cancelLabel: l10n.cancel,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;

  try {
    await ref.read(avatarRepositoryProvider).remove();
    await ref.read(authControllerProvider.notifier).refreshUser();
    if (!context.mounted) return;
    AppFeedback.success(context, l10n.avatarRemoved);
  } catch (_) {
    if (!context.mounted) return;
    AppFeedback.error(context, l10n.errorGeneric);
  }
}
