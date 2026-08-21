import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/theme/app_colors.dart';
import 'package:giftbox/core/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('light theme uses the required primary action colour', () {
      expect(AppTheme.light.colorScheme.primary, const Color(0xFF8F2C2C));
      expect(AppTheme.light.brightness, Brightness.light);
    });

    test('dark theme uses the warm red accent', () {
      expect(AppTheme.dark.colorScheme.primary, const Color(0xFFFF5757));
      expect(AppTheme.dark.brightness, Brightness.dark);
    });

    test('both themes expose the semantic palette extension', () {
      expect(AppTheme.light.extension<AppPalette>(), isNotNull);
      expect(AppTheme.dark.extension<AppPalette>(), isNotNull);
    });

    test('no blue or purple is used as a brand colour', () {
      for (final palette in [AppPalette.light, AppPalette.dark]) {
        for (final color in [palette.primary, palette.primaryDark]) {
          // Red must dominate every brand colour.
          expect(color.r, greaterThan(color.b));
          expect(color.r, greaterThan(color.g));
        }
      }
    });
  });
}
