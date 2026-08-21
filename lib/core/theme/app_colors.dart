import 'package:flutter/material.dart';

/// Central color tokens. Never hard-code raw hex values inside widgets —
/// read them from `Theme.of(context).extension<AppPalette>()!` instead.
abstract final class AppColors {
  /// Premium, on both themes.
  ///
  /// Deliberately outside the palette: the brand red is the app and shifts
  /// between themes, while this one colour has to mean the same thing on both
  /// so that a premium badge is recognisable wherever it appears.
  static const Color premium = Color(0xFFC67DE0);
  static const Color premiumDeep = Color(0xFF7A3E96);
  static const Color premiumGlow = Color(0xFFE9B8F5);

  /// Read receipts, on both themes. Light enough to carry on the
  /// outgoing bubble in either.
  static const Color tickRead = Color(0xFF8ED9FF);

  // ---- Light ----
  static const lightBackground = Color(0xFFF8F8F6);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurface2 = Color(0xFFF1F1EF);
  static const lightPrimary = Color(0xFF8F2C2C);
  static const lightPrimaryDark = Color(0xFF6F2020);
  static const lightText = Color(0xFF171717);
  static const lightMutedText = Color(0xFF6F6F73);
  static const lightBorder = Color(0xFFE5E5E2);
  static const lightSuccess = Color(0xFF3F7D58);
  static const lightError = Color(0xFFB42318);

  // ---- Dark ----
  static const darkBackground = Color(0xFF0D0D0F);
  static const darkSurface = Color(0xFF171719);
  static const darkSurface2 = Color(0xFF202023);
  static const darkPrimary = Color(0xFFFF5757);
  static const darkPrimaryDark = Color(0xFF8F2C2C);
  static const darkText = Color(0xFFFFFFFF);
  static const darkMutedText = Color(0xFFA5A5AA);
  static const darkBorder = Color(0xFF2A2A2E);
  static const darkSuccess = Color(0xFF6FAF83);
  static const darkError = Color(0xFFFF6B6B);
}

/// Semantic palette exposed through the [ThemeData] extension mechanism so the
/// same widget code renders correctly in both themes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surface2,
    required this.primary,
    required this.primaryDark,
    required this.text,
    required this.mutedText,
    required this.border,
    required this.success,
    required this.error,
    required this.onPrimary,
    required this.bubbleOutgoing,
    required this.bubbleIncoming,
    required this.bubbleTick,
    required this.bubbleTickRead,
    required this.radiusFill,
    required this.radiusStroke,
    required this.shadow,
  });

  final Color background;
  final Color surface;
  final Color surface2;
  final Color primary;
  final Color primaryDark;
  final Color text;
  final Color mutedText;
  final Color border;
  final Color success;
  final Color error;
  final Color onPrimary;

  /// Chat bubble for messages sent by the current user.
  final Color bubbleOutgoing;

  /// Ticks on the outgoing bubble, before the message has been read.
  ///
  /// Chosen against [bubbleOutgoing] rather than against the page: the ticks
  /// sit on the bubble, and picking a colour that reads on the background is
  /// how "read" once ended up brand-red on a brand-red bubble.
  final Color bubbleTick;

  /// The tick that says someone actually looked.
  ///
  /// Blue in both themes. It is the one signal in a messenger that everybody
  /// already knows how to read, and it has to be unmistakably not the colour
  /// of the other two states.
  final Color bubbleTickRead;

  /// Chat bubble for messages received from the other participant.
  final Color bubbleIncoming;

  /// Access-radius circle on the map.
  final Color radiusFill;
  final Color radiusStroke;

  final Color shadow;

  static const light = AppPalette(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    surface2: AppColors.lightSurface2,
    primary: AppColors.lightPrimary,
    primaryDark: AppColors.lightPrimaryDark,
    text: AppColors.lightText,
    mutedText: AppColors.lightMutedText,
    border: AppColors.lightBorder,
    success: AppColors.lightSuccess,
    error: AppColors.lightError,
    onPrimary: Color(0xFFFFFFFF),
    bubbleOutgoing: AppColors.lightPrimary,
    bubbleIncoming: AppColors.lightSurface2,
    bubbleTick: Color(0x8CFFFFFF),
    bubbleTickRead: AppColors.tickRead,
    radiusFill: Color(0x1A8F2C2C),
    radiusStroke: Color(0x668F2C2C),
    shadow: Color(0x14000000),
  );

  static const dark = AppPalette(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surface2: AppColors.darkSurface2,
    primary: AppColors.darkPrimary,
    primaryDark: AppColors.darkPrimaryDark,
    text: AppColors.darkText,
    mutedText: AppColors.darkMutedText,
    border: AppColors.darkBorder,
    success: AppColors.darkSuccess,
    error: AppColors.darkError,
    onPrimary: Color(0xFFFFFFFF),
    bubbleOutgoing: Color(0xFF9B2226),
    bubbleIncoming: AppColors.darkSurface2,
    bubbleTick: Color(0x8CFFFFFF),
    bubbleTickRead: AppColors.tickRead,
    radiusFill: Color(0x26FF5757),
    radiusStroke: Color(0x80FF5757),
    shadow: Color(0x66000000),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surface2,
    Color? primary,
    Color? primaryDark,
    Color? text,
    Color? mutedText,
    Color? border,
    Color? success,
    Color? error,
    Color? onPrimary,
    Color? bubbleOutgoing,
    Color? bubbleIncoming,
    Color? bubbleTick,
    Color? bubbleTickRead,
    Color? radiusFill,
    Color? radiusStroke,
    Color? shadow,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      text: text ?? this.text,
      mutedText: mutedText ?? this.mutedText,
      border: border ?? this.border,
      success: success ?? this.success,
      error: error ?? this.error,
      onPrimary: onPrimary ?? this.onPrimary,
      bubbleOutgoing: bubbleOutgoing ?? this.bubbleOutgoing,
      bubbleIncoming: bubbleIncoming ?? this.bubbleIncoming,
      bubbleTick: bubbleTick ?? this.bubbleTick,
      bubbleTickRead: bubbleTickRead ?? this.bubbleTickRead,
      radiusFill: radiusFill ?? this.radiusFill,
      radiusStroke: radiusStroke ?? this.radiusStroke,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      text: Color.lerp(text, other.text, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      bubbleOutgoing: Color.lerp(bubbleOutgoing, other.bubbleOutgoing, t)!,
      bubbleIncoming: Color.lerp(bubbleIncoming, other.bubbleIncoming, t)!,
      bubbleTick: Color.lerp(bubbleTick, other.bubbleTick, t)!,
      bubbleTickRead: Color.lerp(bubbleTickRead, other.bubbleTickRead, t)!,
      radiusFill: Color.lerp(radiusFill, other.radiusFill, t)!,
      radiusStroke: Color.lerp(radiusStroke, other.radiusStroke, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
