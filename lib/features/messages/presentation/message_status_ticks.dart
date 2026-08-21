import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/chat_models.dart';

/// How far a message you sent has got.
///
/// Three rungs, and each answers a different question: the server has it, their
/// phone has it, they looked at it. Only the last is a claim about a person,
/// which is why it is the only one that changes colour.
class MessageStatusTicks extends StatelessWidget {
  const MessageStatusTicks({
    super.key,
    required this.status,
    this.size = 14,
    this.onBubble = false,
  });

  final MessageStatus status;
  final double size;

  /// Drawn over the outgoing bubble rather than over the page.
  ///
  /// The distinction matters because the bubble is the brand colour: a tick
  /// tinted for the background disappears on it. Colours are taken from the
  /// palette's bubble tokens instead of being passed in, so there is one place
  /// where "does this read on the bubble" is decided.
  final bool onBubble;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final idle = onBubble ? palette.bubbleTick : palette.mutedText;
    final read = onBubble ? palette.bubbleTickRead : palette.primary;

    return switch (status) {
      MessageStatus.sending => SizedBox.square(
        dimension: size - 2,
        child: CircularProgressIndicator(strokeWidth: 1.4, color: idle),
      ),
      MessageStatus.failed => Icon(
        Icons.error_outline,
        size: size,
        color: palette.error,
      ),
      MessageStatus.sent => Icon(Icons.check, size: size, color: idle),
      MessageStatus.delivered => Icon(Icons.done_all, size: size, color: idle),
      MessageStatus.read => Icon(Icons.done_all, size: size, color: read),
    };
  }
}
