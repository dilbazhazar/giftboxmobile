import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';

/// Your friend code, full screen.
///
/// Full screen rather than a sheet because this is a thing being *shown to
/// someone else* — usually a phone held out across a table — and a code that
/// has to be squinted at is a code that does not get scanned.
class FriendCodeScreen extends ConsumerStatefulWidget {
  const FriendCodeScreen({super.key});

  @override
  ConsumerState<FriendCodeScreen> createState() => _FriendCodeScreenState();
}

class _FriendCodeScreenState extends ConsumerState<FriendCodeScreen> {
  /// Wraps the card that gets shared, so what leaves the app is exactly what
  /// the user was looking at.
  final _cardKey = GlobalKey();

  bool _sharing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        title: Text(l10n.friendCode),
        centerTitle: false,
        titleTextStyle: Theme.of(context).textTheme.titleLarge,
        leading: IconButton(
          icon: Icon(Icons.close, color: palette.text),
          tooltip: l10n.closeViewer,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: PageWidth(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // The code scales with the screen instead of sitting at a fixed
              // 170px: on a tablet that reads as a postage stamp, and on a
              // small phone a fixed large value overflows.
              final qrSize = (constraints.maxWidth - AppSpacing.page * 2 - 56)
                  .clamp(160.0, 320.0);

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                child: Column(
                  children: [
                    RepaintBoundary(
                      key: _cardKey,
                      child: _CodeCard(
                        username: user.username,
                        friendCode: user.friendCode,
                        qrSize: qrSize.toDouble(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      l10n.friendCodeIntro,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _sharing ? null : () => _share(user.friendCode),
                        icon: _sharing
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.ios_share, size: 20),
                        label: Text(l10n.shareCode),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _copy(user.friendCode),
                        icon: const Icon(Icons.copy, size: 18),
                        label: Text(l10n.copyCode),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _copy(String code) {
    final l10n = AppLocalizations.of(context);
    Clipboard.setData(ClipboardData(text: code));
    AppHaptics.selection();
    AppFeedback.success(context, l10n.codeCopied);
  }

  /// Hands the card to the OS share sheet as an image.
  ///
  /// An image rather than a link: it is the thing that gets scanned, and it
  /// survives WhatsApp, Instagram and "save to photos" alike without the app
  /// needing gallery permissions of its own.
  Future<void> _share(String code) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _sharing = true);
    try {
      final bytes = await _renderCard();
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/giftbox-$code.png');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;

      // iPad anchors the share popover to whatever was tapped; without an
      // origin it throws rather than guessing.
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: l10n.shareCodeMessage(code),
          subject: l10n.friendCode,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      AppFeedback.error(context, l10n.shareFailed);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<Uint8List> _renderCard() async {
    final boundary =
        _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // 3x so the code stays crisp after a messenger re-compresses it.
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }
}

/// The shareable card.
///
/// Always light, never themed: this image ends up in someone else's chat, and
/// a dark card with a dark QR is a code that will not scan.
class _CodeCard extends StatelessWidget {
  const _CodeCard({
    required this.username,
    required this.friendCode,
    required this.qrSize,
  });

  final String username;
  final String friendCode;
  final double qrSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QrImageView(
            // A web address, not the app's own scheme. A camera pointed at
            // giftbox://… on a phone without the app installed reports a link
            // it cannot open; pointed at this, it opens a page that offers
            // both the app and the download. The page hands off to
            // giftbox://friend/<code> when the app is there.
            data: 'https://dropgiftbox.com/u/$friendCode',
            size: qrSize,
            padding: EdgeInsets.zero,
            backgroundColor: Colors.white,
            // A code that is going to be photographed off a screen needs the
            // headroom; the default level does not survive glare.
            errorCorrectionLevel: QrErrorCorrectLevel.H,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            '@$username',
            style: const TextStyle(
              color: Color(0xFF111111),
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            friendCode,
            style: const TextStyle(
              color: Color(0xFF6B6B6B),
              fontSize: 15,
              letterSpacing: 2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
