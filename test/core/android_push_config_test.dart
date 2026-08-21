import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What a push looks like on Android before anyone opens it.
///
/// None of this is reachable from a widget test: the channel is created by
/// Kotlin, the icon is chosen by the manifest, and the id that ties them
/// together is chosen by the server. Each of the three can be edited without
/// the other two complaining, and the failure is silent — the notification
/// still arrives, it just arrives under "Miscellaneous" with a white square
/// for an icon. So the three are compared here instead.
void main() {
  String read(String path) => File(path).readAsStringSync();

  late String manifest;
  late String activity;
  late String sender;

  setUp(() {
    manifest = read('android/app/src/main/AndroidManifest.xml');
    activity = read('android/app/src/main/kotlin/com/dropgiftbox/MainActivity.kt');
    sender = read(
      'backend/src/Giftbox.Infrastructure/Push/FirebasePushSender.cs',
    );
  });

  String channelIdIn(String source, RegExp pattern) {
    final match = pattern.firstMatch(source);
    expect(match, isNotNull, reason: 'no channel id found in this file');
    return match!.group(1)!;
  }

  group('the notification channel', () {
    test('the server, the manifest, and the activity name the same one', () {
      final fromServer = channelIdIn(
        sender,
        RegExp(r'channel_id\s*=\s*"([^"]+)"'),
      );
      final fromActivity = channelIdIn(
        activity,
        RegExp(r'CHANNEL_ID\s*=\s*"([^"]+)"'),
      );
      final fromManifest = channelIdIn(
        manifest,
        RegExp(
          r'default_notification_channel_id"\s*\n\s*android:value="([^"]+)"',
        ),
      );

      expect(
        {fromServer, fromActivity, fromManifest},
        hasLength(1),
        reason:
            'the server asks for "$fromServer", the app creates '
            '"$fromActivity", the manifest falls back to "$fromManifest" — '
            'any disagreement drops notifications into FCM\'s own '
            '"Miscellaneous" channel',
      );
    });

    test('something actually creates it', () {
      // The manifest entry is only a fallback for a message that names no
      // channel; it does not bring a channel into existence.
      expect(activity, contains('NotificationChannel'));
      expect(activity, contains('createNotificationChannel'));
      expect(
        activity,
        contains('IMPORTANCE_HIGH'),
        reason: 'a low-importance channel shows no banner and makes no sound',
      );
    });

    test('it is named in words a stranger can act on', () {
      // This string is rendered by Android in system settings, so it is the
      // one piece of Giftbox wording that cannot come from the ARB files.
      for (final path in const [
        'android/app/src/main/res/values/strings.xml',
        'android/app/src/main/res/values-tr/strings.xml',
      ]) {
        final strings = read(path);
        expect(strings, contains('notification_channel_name'));
        expect(strings, contains('notification_channel_description'));
      }
    });
  });

  group('the status bar icon', () {
    test('the manifest points at one', () {
      expect(
        manifest,
        contains('com.google.firebase.messaging.default_notification_icon'),
        reason: 'without it Android silhouettes the launcher icon, and ours '
            'is full-bleed — the status bar would show a white square',
      );
      expect(
        manifest,
        contains('android:resource="@drawable/ic_notification"'),
      );
    });

    test('it is a silhouette, not a picture', () {
      // Android keeps only the alpha channel. A drawable with colour in it
      // looks right in the previewer and wrong on the phone.
      final icon = read('android/app/src/main/res/drawable/ic_notification.xml');
      final colours = RegExp(r'#[0-9A-Fa-f]{6,8}')
          .allMatches(icon)
          .map((m) => m.group(0)!.toUpperCase())
          .toSet();
      expect(colours, {'#FFFFFFFF'});
    });

    test('the accent colour the shade tints with exists', () {
      expect(
        manifest,
        contains('android:resource="@color/notification_accent"'),
      );
      expect(
        read('android/app/src/main/res/values/colors.xml'),
        contains('notification_accent'),
      );
    });
  });

  test('Android 13 and up are asked for permission', () {
    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
  });
}
