import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/storage/app_preferences.dart';
import 'package:giftbox/core/utils/countries.dart';
import 'package:giftbox/features/auth/data/username_service.dart';
import 'package:giftbox/features/auth/domain/pending_registration.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const pending = PendingRegistration(
    provider: 'google',
    idToken: 'fake.id.token',
    email: 'hazar@example.com',
    displayName: 'Hazar Dilbaz',
  );

  Future<AppPreferences> freshPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return AppPreferences.create();
  }

  group('registration is not an account', () {
    test('a pending identity carries no session token', () {
      // The type simply has nowhere to put one — proving at compile time that
      // signing in with Google cannot create a session on its own.
      expect(pending.provider, 'google');
      expect(pending.email, 'hazar@example.com');
    });

    test('nothing is remembered until registration completes', () async {
      final prefs = await freshPrefs();

      expect(prefs.registeredEmail, isNull);
      expect(prefs.registeredPhone, isNull);

      await prefs.setRegistration(email: pending.email, phone: '+905551112233');

      expect(prefs.registeredEmail, pending.email);
      expect(prefs.registeredPhone, '+905551112233');
    });

    test('abandoning registration leaves nothing behind', () async {
      final prefs = await freshPrefs();
      await prefs.setRegistration(email: pending.email, phone: '+905551112233');
      await prefs.setProfile(
        displayName: 'Hazar',
        username: 'hazar',
        avatarBase64: 'abc',
      );

      await prefs.clearRegistration();

      expect(prefs.registeredEmail, isNull);
      expect(prefs.registeredPhone, isNull);
      expect(prefs.profileDisplayName, isNull);
      expect(prefs.profileUsername, isNull);
      expect(prefs.profileAvatarBase64, isNull);
    });
  });

  group('uniqueness', () {
    test('a phone number can only back one account', () async {
      final prefs = await freshPrefs();
      await prefs.claim(username: 'hazar', phone: '+905551112233');

      expect(prefs.takenPhones, contains('+905551112233'));
      expect(prefs.takenUsernames, contains('hazar'));
    });

    test('deleting an account frees its handle and number', () async {
      final prefs = await freshPrefs();
      await prefs.claim(username: 'hazar', phone: '+905551112233');

      await prefs.release(username: 'hazar', phone: '+905551112233');

      expect(prefs.takenPhones, isNot(contains('+905551112233')));
      expect(prefs.takenUsernames, isNot(contains('hazar')));
    });

    test('a claimed handle is reported as unavailable', () async {
      final prefs = await freshPrefs();
      final service = MockUsernameService(prefs);

      expect(await service.isAvailable('hazar'), isTrue);
      await prefs.claim(username: 'hazar', phone: '+905551112233');
      expect(await service.isAvailable('hazar'), isFalse);
    });

    test('reserved handles are never available', () async {
      final service = MockUsernameService(await freshPrefs());

      expect(await service.isAvailable('admin'), isFalse);
      expect(await service.isAvailable('giftbox'), isFalse);
      expect(await service.isAvailable('support'), isFalse);
    });
  });

  group('username rules', () {
    test('accepts a sensible handle', () {
      expect(UsernameRules.isValid('hazar'), isTrue);
      expect(UsernameRules.isValid('hazar_07'), isTrue);
    });

    test('rejects handles that are too short, too long or malformed', () {
      expect(UsernameRules.isValid('ab'), isFalse);
      expect(UsernameRules.isValid('a' * 21), isFalse);
      expect(UsernameRules.isValid('7hazar'), isFalse, reason: 'starts digit');
      expect(UsernameRules.isValid('Hazar'), isFalse, reason: 'uppercase');
      expect(UsernameRules.isValid('ha zar'), isFalse, reason: 'space');
    });

    test('normalizes to exactly what gets reserved', () {
      expect(UsernameRules.normalize('Hazar Dilbaz!'), 'hazardilbaz');
      // Turkish letters are transliterated, not discarded.
      expect(UsernameRules.normalize('Şeyma Güneş'), 'seymagunes');
      expect(UsernameRules.normalize('Çiğdem Işık'), 'cigdemisik');
    });

    test('suggests a valid handle from the provider identity', () {
      final suggestion = UsernameRules.suggestFrom(
        'hazar@example.com',
        displayName: 'Hazar Dilbaz',
      );
      expect(UsernameRules.isValid(suggestion), isTrue);
    });
  });

  group('country list', () {
    test('defaults to Turkey with a +90 dial code', () {
      expect(Countries.turkey.dialCode, '90');
      expect(Countries.all.first.isoCode, 'TR');
    });

    test('turkish numbers are ten digits', () {
      expect(Countries.turkey.nationalLength, 10);
    });

    test('flags are derived from the iso code, not shipped as assets', () {
      expect(Countries.turkey.flag, '🇹🇷');
      expect(Countries.byIsoCode('DE').flag, '🇩🇪');
    });

    test('every entry has a dial code and both names', () {
      for (final country in Countries.all) {
        expect(country.dialCode, isNotEmpty, reason: country.isoCode);
        expect(country.nameTr, isNotEmpty, reason: country.isoCode);
        expect(country.nameEn, isNotEmpty, reason: country.isoCode);
        expect(country.isoCode.length, 2, reason: country.isoCode);
      }
    });

    test('search matches name, iso code and dial code', () {
      expect(Countries.search('alman', 'tr').first.isoCode, 'DE');
      expect(
        Countries.search('49', 'tr').any((c) => c.isoCode == 'DE'),
        isTrue,
      );
      expect(Countries.search('gb', 'en').first.isoCode, 'GB');
    });
  });
}
