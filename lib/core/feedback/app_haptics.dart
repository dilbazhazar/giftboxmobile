import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Tactile and audible answers to touch.
///
/// Flutter's own [Feedback] is deliberately a no-op on iOS and plays only a
/// sound on Android, so out of the box an iPhone gives nothing back for a tap
/// and an Android gives a click with no feel. This is the layer that fixes
/// both, and it is the only place in the app that talks to [HapticFeedback].
///
/// The vocabulary is small on purpose. A haptic that fires for everything
/// stops meaning anything, and one that varies without a rule is noise; six
/// patterns, each with a job, is what a person can actually learn:
///
/// * [tap] — you pressed something that does something.
/// * [selection] — you moved through a set: a tab, a picker, a toggle.
/// * [impact] — a deliberate, weighty action.
/// * [success] / [warning] / [error] — how it turned out.
/// * [longPress] — a press-and-hold registered.
abstract final class AppHaptics {
  /// Both default to on, and both are the user's to switch off. Some people
  /// find haptics unpleasant and some find tap sounds unbearable; neither is
  /// a preference to argue with.
  static bool _haptics = true;
  static bool _sounds = true;

  /// Set from the settings controller when preferences load or change.
  ///
  /// Deliberately a pair of statics rather than something threaded through a
  /// provider: this is read at hundreds of touch points, it is a property of
  /// the device rather than of any screen, and passing it down would put a
  /// parameter on every widget between here and the finger.
  static void configure({required bool haptics, required bool sounds}) {
    _haptics = haptics;
    _sounds = sounds;
  }

  static bool get hapticsEnabled => _haptics;
  static bool get soundsEnabled => _sounds;

  /// The everyday one: a button, a row, a card.
  static void tap() {
    if (_haptics) HapticFeedback.selectionClick();
    _click();
  }

  /// Moving through a set of choices.
  static void selection() {
    if (_haptics) HapticFeedback.selectionClick();
  }

  /// Something committed — sending, publishing, opening.
  static void impact() {
    if (_haptics) HapticFeedback.mediumImpact();
  }

  /// It worked.
  ///
  /// Two rising taps, which is the shape iOS uses for a success notification.
  /// The real `UINotificationFeedbackGenerator` is not exposed by Flutter, so
  /// this composes the same rhythm out of impacts — near enough to feel right
  /// on a Taptic Engine, and it works on Android too, which the native
  /// generator would not.
  static void success() => _pattern(const [
    (_Weight.light, 0),
    (_Weight.medium, 110),
  ]);

  /// Careful. A firm tap, then a softer one — the reverse of success.
  static void warning() => _pattern(const [
    (_Weight.medium, 0),
    (_Weight.light, 130),
  ]);

  /// It did not work. Three, evenly, the way a refusal reads.
  static void error() => _pattern(const [
    (_Weight.heavy, 0),
    (_Weight.medium, 100),
    (_Weight.heavy, 100),
  ]);

  static void longPress() {
    if (_haptics) HapticFeedback.mediumImpact();
  }

  /// Fires a timed sequence without making the caller wait for it.
  ///
  /// Nothing here is awaited: feedback that delays the thing it is confirming
  /// is worse than no feedback.
  static void _pattern(List<(_Weight, int)> steps) {
    if (!_haptics) return;
    for (final (weight, delayMs) in steps) {
      if (delayMs == 0) {
        weight.fire();
      } else {
        Timer(Duration(milliseconds: delayMs), weight.fire);
      }
    }
  }

  /// The short system click that goes with a tap.
  ///
  /// Only on iOS, because every Material tap on Android already plays one
  /// through the framework — and that one follows the device's own touch-sound
  /// setting, which ours has no business overriding. Playing a second would be
  /// two clicks for one finger.
  static void _click() {
    if (!_sounds) return;
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    SystemSound.play(SystemSoundType.click);
  }
}

enum _Weight {
  light,
  medium,
  heavy;

  void fire() {
    switch (this) {
      case _Weight.light:
        HapticFeedback.lightImpact();
      case _Weight.medium:
        HapticFeedback.mediumImpact();
      case _Weight.heavy:
        HapticFeedback.heavyImpact();
    }
  }
}
