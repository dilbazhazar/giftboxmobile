import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/feedback/app_haptics.dart';

/// Records what the app asks the platform for, so the patterns can be read
/// back rather than felt.
class _Recorder {
  final List<String> haptics = [];
  final List<String> sounds = [];

  void install() {
    TestDefaultBinaryMessengerBinding
        .instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          switch (call.method) {
            case 'HapticFeedback.vibrate':
              haptics.add(call.arguments as String? ?? 'vibrate');
            case 'SystemSound.play':
              sounds.add(call.arguments as String);
          }
          return null;
        });
  }

  void clear() {
    haptics.clear();
    sounds.clear();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final recorder = _Recorder();

  setUp(() {
    recorder.install();
    recorder.clear();
    AppHaptics.configure(haptics: true, sounds: true);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    AppHaptics.configure(haptics: true, sounds: true);
  });

  /// The platform channel is asynchronous, and the notification patterns are
  /// timed, so the test has to let the clock run.
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  group('the vocabulary', () {
    test('a tap is felt and heard', () async {
      AppHaptics.tap();
      await settle();

      expect(recorder.haptics, ['HapticFeedbackType.selectionClick']);
      expect(recorder.sounds, ['SystemSoundType.click']);
    });

    test('a selection is felt but silent', () async {
      AppHaptics.selection();
      await settle();

      // Moving through a picker clicks once per option. A sound for each
      // would be a rattle.
      expect(recorder.haptics, ['HapticFeedbackType.selectionClick']);
      expect(recorder.sounds, isEmpty);
    });

    test('an impact is a single weighty beat', () async {
      AppHaptics.impact();
      await settle();

      expect(recorder.haptics, ['HapticFeedbackType.mediumImpact']);
    });
  });

  group('outcomes have their own shapes', () {
    test('success rises', () async {
      AppHaptics.success();
      await settle();

      expect(recorder.haptics, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.mediumImpact',
      ]);
    });

    test('warning falls, which is success reversed', () async {
      AppHaptics.warning();
      await settle();

      expect(recorder.haptics, [
        'HapticFeedbackType.mediumImpact',
        'HapticFeedbackType.lightImpact',
      ]);
    });

    test('error is three, so it cannot be mistaken for either', () async {
      AppHaptics.error();
      await settle();

      expect(recorder.haptics, hasLength(3));
      expect(recorder.haptics.first, 'HapticFeedbackType.heavyImpact');
    });

    test('the three outcomes are all distinguishable', () async {
      final patterns = <String, List<String>>{};
      for (final entry in {
        'success': AppHaptics.success,
        'warning': AppHaptics.warning,
        'error': AppHaptics.error,
      }.entries) {
        recorder.clear();
        entry.value();
        await settle();
        patterns[entry.key] = List.of(recorder.haptics);
      }

      expect(patterns['success'], isNot(patterns['warning']));
      expect(patterns['success'], isNot(patterns['error']));
      expect(patterns['warning'], isNot(patterns['error']));
    });
  });

  group('the switches', () {
    test('haptics off silences every pattern', () async {
      AppHaptics.configure(haptics: false, sounds: true);

      AppHaptics.tap();
      AppHaptics.selection();
      AppHaptics.impact();
      AppHaptics.success();
      AppHaptics.warning();
      AppHaptics.error();
      AppHaptics.longPress();
      await settle();

      expect(recorder.haptics, isEmpty);
      // The sound is a separate preference and is untouched by this one.
      expect(recorder.sounds, ['SystemSoundType.click']);
    });

    test('sound off leaves the feel alone', () async {
      AppHaptics.configure(haptics: true, sounds: false);

      AppHaptics.tap();
      await settle();

      expect(recorder.haptics, ['HapticFeedbackType.selectionClick']);
      expect(recorder.sounds, isEmpty);
    });
  });

  group('platform manners', () {
    test('android is not given a second click', () async {
      // Every Material tap there already plays the system click through the
      // framework, and that one follows the device's own touch-sound setting.
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      AppHaptics.tap();
      await settle();

      expect(recorder.sounds, isEmpty);
      expect(recorder.haptics, ['HapticFeedbackType.selectionClick']);
    });
  });
}
