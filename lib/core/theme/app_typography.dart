import 'package:flutter/material.dart';

/// Typography scale.
///
/// Inter is bundled as an asset rather than fetched at runtime: it renders
/// identically offline, on first launch and in tests. It was chosen for its
/// Turkish diacritic coverage (ğ ı İ ş ö ü ç) and its unambiguous digits,
/// which carry the distances on the map and the timestamps in chat.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  static TextTheme textTheme(Color text, Color muted) {
    TextStyle style(
      double size,
      FontWeight weight, {
      double? letterSpacing,
      double? height,
      Color? color,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
      color: color ?? text,
    );

    return TextTheme(
      displaySmall: style(
        34,
        FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.15,
      ),
      headlineMedium: style(
        28,
        FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.2,
      ),
      headlineSmall: style(22, FontWeight.w700, letterSpacing: -0.4),
      titleLarge: style(18, FontWeight.w600, letterSpacing: -0.2),
      titleMedium: style(16, FontWeight.w600),
      titleSmall: style(14, FontWeight.w600),
      bodyLarge: style(16, FontWeight.w400, height: 1.45),
      bodyMedium: style(14, FontWeight.w400, height: 1.45),
      bodySmall: style(12, FontWeight.w400, height: 1.35, color: muted),
      labelLarge: style(15, FontWeight.w600, letterSpacing: 0.2),
      labelMedium: style(12, FontWeight.w500, color: muted),
      labelSmall: style(11, FontWeight.w500, letterSpacing: 0.2, color: muted),
    );
  }
}
