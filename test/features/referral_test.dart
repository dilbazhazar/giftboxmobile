import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/referral/data/referral_repository.dart';

String _read(String path) => File(path).readAsStringSync();

/// Bring a friend, both get paid — and the amounts belong to the database.
void main() {
  group('the numbers are nobody’s constants', () {
    test('the page and the field compute, never quote', () {
      // The amounts are a campaign knob turned with an UPDATE on the server.
      // A "300" typed into a screen would keep promising the old campaign in
      // every unupdated app, which is forever.
      for (final screen in [
        'lib/features/referral/presentation/referral_screen.dart',
        'lib/features/auth/presentation/complete_profile_screen.dart',
      ]) {
        final source = _read(screen);
        expect(
          source,
          isNot(contains('300')),
          reason: '$screen carries a hardcoded campaign amount',
        );
      }
    });

    test('the headline is arithmetic over the server’s numbers', () {
      const config = ReferralConfig(
        referrerReward: 300,
        inviteeReward: 300,
        maxUses: 5,
      );
      expect(config.referrerTotal, 1500);

      // Change the campaign in the database and the headline follows without
      // an app update — the whole reason the getter exists.
      const doubled = ReferralConfig(
        referrerReward: 600,
        inviteeReward: 300,
        maxUses: 5,
      );
      expect(doubled.referrerTotal, 3000);
    });

    test('remaining never goes negative', () {
      const mine = ReferralMine(
        code: 'X',
        used: 9,
        config: ReferralConfig(
          referrerReward: 1,
          inviteeReward: 1,
          maxUses: 5,
        ),
        invitees: [],
      );
      expect(mine.remaining, 0);
    });
  });

  group('the two sides speak the same wire', () {
    test('the notification kind matches the server enum', () {
      final server = _read('backend/src/Giftbox.Domain/Entities/Notification.cs');
      expect(server, contains('ReferralJoined'));

      final client = _read(
        'lib/features/notifications/domain/app_notification.dart',
      );
      expect(client, contains("referralJoined('REFERRALJOINED')"));
    });

    test('the error codes the field shows are the ones the server throws', () {
      final server = _read('backend/src/Giftbox.Application/Errors/AppError.cs');
      final screen = _read(
        'lib/features/auth/presentation/complete_profile_screen.dart',
      );

      for (final code in ['REFERRAL_INVALID', 'REFERRAL_EXHAUSTED']) {
        expect(server, contains('"$code"'));
        expect(screen, contains("'$code'"));
      }
    });

    test('registration sends the code, absent unless filled', () {
      final repository = _read('lib/features/auth/data/auth_repository.dart');
      expect(repository, contains("'referralCode': referralCode.trim()"));
      expect(
        repository,
        contains('if (referralCode != null'),
        reason: 'an empty string would look like a code and be refused as one',
      );
    });

    test('a code is refused before the account exists, and paid after', () {
      // Order is the guarantee: a typo fails the form field instead of
      // half-creating a user, and a payment failure never takes a finished
      // registration down with it.
      final auth = _read('backend/src/Giftbox.Application/Auth/AuthService.cs');
      final validate = auth.indexOf('ValidateCodeAsync');
      final create = auth.indexOf('await users.AddAsync(user, ct)');
      final apply = auth.indexOf('referralService.ApplyAsync');

      expect(validate, greaterThan(-1));
      expect(create, greaterThan(validate));
      expect(apply, greaterThan(create));
    });

    test('the cap lives inside the insert', () {
      // Two sign-ups racing for the last slot must be ordered by the
      // database. Checked in C#, both read four and a five-use code pays six
      // times. Proven live: five guarded inserts wrote, the sixth wrote
      // nothing, a duplicate invitee wrote nothing.
      final repo = _read(
        'backend/src/Giftbox.Infrastructure/Persistence/ReferralRepository.cs',
      );
      expect(repo, contains('WHERE "ReferrerId" = {1}) < {7}'));
      expect(repo, contains('ON CONFLICT ("InviteeId") DO NOTHING'));
    });

    test('the push banner carries the amount that was true when it was sent', () {
      // The client row deliberately names no number — an old row must not
      // claim today's campaign. The banner is written at send time, on the
      // server, where the number is momentarily a fact.
      final wording = _read('backend/src/Giftbox.Infrastructure/Push/PushWording.cs');
      expect(wording, contains('NotificationType.ReferralJoined'));
      expect(wording, contains('{detail} GiftCoin'));
      expect(wording, contains('🫂'));

      final row = _read(
        'lib/features/notifications/presentation/notification_row.dart',
      );
      expect(row, contains('NotificationKind.referralJoined'));
    });
  });

  group('once per cold start, in order', () {
    test('the artwork is in the bundle, not on a desktop', () {
      // The screens reference these paths; a missing file is a grey box at
      // runtime and nothing at build time.
      for (final asset in [
        'assets/brand/referral_icon.png',
        'assets/brand/referral_banner.png',
      ]) {
        expect(File(asset).existsSync(), isTrue, reason: '$asset is missing');
      }
      expect(_read('pubspec.yaml'), contains('assets/brand/'));
    });

    test('the notification card fires only on a firm no', () {
      // notDetermined means the system prompt has not run yet — the push
      // service asks right after sign-in, and putting our card in front of
      // that would be asking twice in one breath.
      final source = _read('lib/core/startup/launch_prompts.dart');
      expect(source, contains('AuthorizationStatus.denied'));
      expect(source, isNot(contains('notDetermined ||')));

      // And the question can actually be asked: Firebase starts inside the
      // push service, after sign-in, while this runs on the map's first
      // frame. Without its own initialize the status check threw, the catch
      // swallowed it, and the card never appeared on any cold start.
      expect(source, contains('Firebase.apps.isEmpty'));

      // Straight to this app's notification switch, not the Settings front
      // page.
      expect(source, contains('AppSettingsType.notification'));
    });

    test('once means once: the flag lives for the process', () {
      final source = _read('lib/core/startup/launch_prompts.dart');
      expect(source, contains('if (_shown) return;'));

      // Hooked where a signed-in person first stands.
      expect(
        _read('lib/features/map/presentation/map_screen.dart'),
        contains('launchPromptsProvider'),
      );
    });

    test('the feature wears one face everywhere', () {
      // Settings row, launch card and the page all use the same
      // illustration, so the three read as one feature.
      for (final screen in [
        'lib/features/settings/presentation/settings_screen.dart',
        'lib/core/startup/launch_prompts.dart',
      ]) {
        expect(_read(screen), contains('assets/brand/referral_icon.png'));
      }
      expect(
        _read('lib/features/referral/presentation/referral_screen.dart'),
        contains('assets/brand/referral_banner.png'),
      );
    });
  });

  group('the way in', () {
    test('the settings row and the route both exist', () {
      expect(
        _read('lib/features/settings/presentation/settings_screen.dart'),
        contains('AppRoutes.referral'),
      );
      expect(
        _read('lib/core/routing/app_router.dart'),
        contains('const ReferralScreen()'),
      );
    });

    test('the share message uses the invite link the QR already earns', () {
      final screen = _read(
        'lib/features/referral/presentation/referral_screen.dart',
      );
      expect(screen, contains(r'https://dropgiftbox.com/u/${mine.code}'));
    });
  });
}
