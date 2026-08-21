import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The two sounds the app makes on its own.
///
/// Separate from [AppHaptics] because they answer different questions. A
/// haptic confirms something the finger just did; these two announce something
/// the app did — a notification that arrived, a list that refreshed. One is a
/// reply, the other is news.
///
/// Both are deliberately short and both are silent by default in the one place
/// it matters: a sound that plays while the phone is on silent is not a
/// feature, so playback goes through the media route the OS mutes.
abstract final class AppSounds {
  /// Kept alive between plays. Building a player per sound costs a decoder
  /// spin-up each time, which is audible as a late tick on the exact
  /// interactions these are meant to make feel immediate.
  static final AudioPlayer _notification = AudioPlayer(playerId: 'giftbox-note')
    ..setReleaseMode(ReleaseMode.stop);
  static final AudioPlayer _refresh = AudioPlayer(playerId: 'giftbox-refresh')
    ..setReleaseMode(ReleaseMode.stop);

  static bool _enabled = true;

  /// Set from the settings controller when preferences load or change.
  static void configure({required bool enabled}) => _enabled = enabled;

  static bool get enabled => _enabled;

  /// Something arrived: a like, a request, a message.
  static Future<void> notification() => _play(
    _notification,
    AssetSource('sound/notification.mp3'),
  );

  /// A list was pulled and let go.
  static Future<void> refresh() => _play(
    _refresh,
    AssetSource('sound/refresh.wav'),
  );

  static Future<void> _play(AudioPlayer player, Source source) async {
    if (!_enabled) return;
    try {
      // Stopped first so a second cue interrupts the first rather than
      // queueing behind it. Two refreshes in a row should tick twice, not
      // play the same half-second twice over.
      await player.stop();
      await player.play(source, volume: 0.6);
    } catch (e) {
      // A cue that cannot play is not worth an error to the user, and on a
      // device with no audio route it is the expected outcome.
      debugPrint('AppSounds: $e');
    }
  }
}
