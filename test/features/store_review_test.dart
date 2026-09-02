import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

String _code(String path) => const LineSplitter()
    .convert(_read(path))
    .where((line) => !line.trimLeft().startsWith('//'))
    .join(String.fromCharCode(10));

/// The things a reviewer checks, and the ways they broke here.
///
/// Every test in this file corresponds to something an audit actually found
/// in this codebase rather than to a guideline read in the abstract. They are
/// written as invariants because the failure mode of all of them is silence:
/// nothing crashes, nothing logs, the screen looks finished, and the app is
/// rejected weeks later by somebody who tapped one thing.
void main() {
  group('account deletion works for everybody who can sign in', () {
    test('deletion reopens the same door it came through, and both work', () {
      // Two failure modes, both real, both lived through. The first version
      // re-ran Google sign-in for everybody and compared emails — Apple users
      // could never satisfy it, so the deletion Apple requires was impossible
      // for exactly the users Apple's reviewers are. The fix removed
      // verification entirely, and then the button that said "continue and
      // verify" deleted on the tap with nothing verified — a borrowed
      // unlocked phone could erase an account.
      //
      // Now: the account remembers which provider it came through, deletion
      // reopens that same door, and the server compares provider subjects —
      // never emails, which Apple's relay makes unequal by design.
      final controller = _code(
        'lib/features/auth/presentation/auth_controller.dart',
      );
      final delete = controller.substring(
        controller.indexOf('Future<void> deleteAccount()'),
        controller.indexOf('Future<void> signOut()'),
      );
      expect(delete, contains('AuthProvider.apple'));
      expect(delete, contains('AuthProvider.google'));
      expect(delete, contains('_repository.deleteAccount(provider)'));

      final repository = _code('lib/features/auth/data/auth_repository.dart');
      expect(repository, contains('await _apple.signIn()'));

      // The server is the one that refuses: no fresh token, no deletion.
      // Proven live — an empty token and a forged one both answered 403
      // REAUTH_REQUIRED and the row stayed.
      final server = _code(
        'backend/src/Giftbox.Application/Auth/AuthService.cs',
      );
      expect(server, contains('VerifyOwnershipAsync'));
      expect(server, contains('identity.Subject != expected'));
      expect(server, isNot(contains('identity.Email ==')));

      final endpoint = _code(
        'backend/src/Giftbox.Api/Controllers/UsersController.cs',
      );
      final verify = endpoint.indexOf('VerifyOwnershipAsync');
      final wipe = endpoint.indexOf('users.DeleteAsync');
      expect(verify, greaterThan(-1));
      expect(wipe, greaterThan(verify), reason: 'proof comes before erasure');
    });

    test('both providers are offered, so both must work', () {
      // Apple's 4.8 requires Sign in with Apple wherever another social login
      // is offered; that requirement is what put the two providers in the
      // same flow, and it is why deletion cannot assume either one.
      final welcome = _read(
        'lib/features/auth/presentation/welcome_screen.dart',
      );
      expect(welcome, contains('AuthProvider.google'));
      expect(welcome, contains('AuthProvider.apple'));
    });

    test('the confirmation no longer names a provider it does not use', () {
      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        final source = _read(arb);
        final line = source
            .split(String.fromCharCode(10))
            .firstWhere((l) => l.contains('"deleteAccountConfirmHint"'));
        expect(line.toLowerCase(), isNot(contains('google')));
      }
    });
  });

  group('a report button files a report', () {
    test('nothing claims a report was sent without sending one', () {
      // The message-request sheet said "report sent" and called nothing. A
      // success message for a request that was never made is worse than no
      // button: the person believes they are protected and stops looking for
      // another way.
      final offenders = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) {
            final source = f.readAsStringSync();
            return source.contains('l10n.reportSent') &&
                !source.contains('report_repository');
          })
          .map((f) => f.path)
          .toList();

      expect(
        offenders,
        isEmpty,
        reason: 'these say a report was filed without filing one',
      );
    });

    test('report and block are on the messaging surface itself', () {
      // They were reachable only by tapping through to a profile. The moment
      // somebody needs them is the moment they are reading the message.
      final chat = _read('lib/features/messages/presentation/chat_screen.dart');
      expect(chat, contains('showReportSheet'));
      expect(chat, contains('l10n.blockUser'));
      expect(chat, contains('actions: ['));
    });

    test('message requests report the person, for real', () {
      final requests = _read(
        'lib/features/messages/presentation/messages_screen.dart',
      );
      expect(requests, contains('showReportSheet'));
      expect(requests, contains('ReportTarget.user'));
    });
  });

  group('nothing in the app is unfinished in the reviewer\'s hands', () {
    test('no "coming soon" is reachable', () {
      // Settings had a Premium row that answered a tap with "coming soon"
      // while three auto-renewing subscriptions were attached to the
      // submission. The only remaining use is the shop's own message for a
      // device with no store at all, which a reviewer's device is not.
      final offenders = <String>[];

      for (final file in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final source = _code(file.path);
        if (source.contains('l10n.comingSoon')) offenders.add(file.path);
      }

      expect(offenders, isEmpty);
    });

    test('no control is named for something that does not exist', () {
      // The add-friend sheet was titled "Code / QR" and shipped a text field.
      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        final source = _read(arb);
        // The value, not the whole line: the key's own name would otherwise
        // match itself for ever.
        final value = RegExp('"addFriendByCode": "([^"]*)"')
            .firstMatch(source)!
            .group(1)!;
        expect(value.toUpperCase(), isNot(contains('QR')));
      }
    });
  });

  group('money only changes hands where it can be delivered', () {
    test('the shop is closed on the platform with no verifier', () {
      // Every purchase is delivered to /purchases/apple. A Play purchase sent
      // there cannot verify, so on Android the money would leave and the
      // entitlement would not arrive — a refund queue and a Play rejection.
      final store = _code('lib/features/premium/data/store_service.dart');
      expect(store, contains('if (!Platform.isIOS) return false;'));
      expect(
        store,
        isNot(contains('Platform.isIOS || Platform.isAndroid')),
        reason: 'Android would be charged by a verifier that cannot read it',
      );
    });

    test('cancellation points at the store the person actually bought from', () {
      final manage = _read(
        'lib/features/premium/presentation/manage_subscription_screen.dart',
      );
      expect(manage, contains('play.google.com/store/account/subscriptions'));
      expect(manage, contains('apps.apple.com/account/subscriptions'));
      expect(manage, contains('Platform.isAndroid'));
    });
  });

  group('the documents stay reachable after sign-up', () {
    test('settings carries terms, privacy and support', () {
      // Consent is collected once at sign-up; "the user can review the terms"
      // means afterwards too, and a user-generated-content app is expected to
      // publish contact information somewhere in it.
      final settings = _read(
        'lib/features/settings/presentation/settings_screen.dart',
      );
      expect(settings, contains('LegalLinks.terms('));
      expect(settings, contains('LegalLinks.privacy('));
      expect(settings, contains('LegalLinks.support('));
    });
  });

  group('registration asks only for what the app uses', () {
    test('a phone number is not required to have an account', () {
      // Apple 5.1.1(v): an app may not require personal information that is
      // not directly relevant to its core functionality. Nothing here sends
      // to a number, signs in with one, or verifies one — it was collected,
      // stored and shown back, and that is all. Requiring it also undercut
      // Sign in with Apple, whose whole purpose is withholding exactly this.
      final screen = _code(
        'lib/features/auth/presentation/complete_profile_screen.dart',
      );
      // The validator is still consulted — a half-typed number should stop
      // the button, which is a different thing from an empty one. What must
      // be true is that empty passes.
      final validator = screen.substring(
        screen.indexOf('bool get _isPhoneValid'),
        screen.indexOf('bool get _isNameValid'),
      );
      expect(
        validator,
        contains('if (!_hasPhone) return true;'),
        reason: 'an empty field must not block the sign-up button',
      );

      // And it is sent as absent rather than as a bare dial code, which the
      // server would otherwise store as somebody's phone number.
      expect(screen, contains("_hasPhone ? '+\${_country.dialCode}\$_digits' : ''"));

      // And the label says so, rather than leaving people to guess.
      expect(screen, contains('l10n.phoneNumberOptional'));
    });

    test('the server accepts an account with no number', () {
      final contracts = _read('backend/src/Giftbox.Contracts/AuthContracts.cs');
      final request = contracts.substring(
        contracts.indexOf('record RegisterRequest'),
        contracts.indexOf(';', contracts.indexOf('record RegisterRequest')),
      );
      expect(request, contains('string? PhoneNumber'));

      final user = _read('backend/src/Giftbox.Domain/Entities/User.cs');
      expect(user, contains('public string? PhoneNumber'));
      expect(user, isNot(contains('public required string PhoneNumber')));
    });

    test('the privacy policy no longer calls it mandatory', () {
      // The document describes what the app actually collects. A policy that
      // over-declares is as wrong as one that under-declares, and this one is
      // the answer sheet for the App Privacy questionnaire.
      final tr = _read('frontend/src/i18n/tr.js');
      expect(tr, contains('zorunlu değildir'));
    });
  });

  group('moderation says how fast, not just that it happens', () {
    test('the terms commit to a window and to ejecting violators', () {
      // Apple 1.2 asks for "timely responses to concerns" and its reviewers
      // routinely look for a stated commitment and a stated consequence. The
      // documents described a threshold and never said when a human looks.
      for (final path in [
        'frontend/src/i18n/tr.js',
        'frontend/src/i18n/en.js',
      ]) {
        final source = _read(path);
        expect(
          source,
          anyOf(contains('24 saat içinde'), contains('within 24 hours')),
          reason: '$path states no response window',
        );
      }

      expect(
        _read('frontend/src/i18n/en.js'),
        contains('have their accounts closed'),
      );
    });

    test('the stated threshold is the one the server enforces', () {
      final report = _read('backend/src/Giftbox.Domain/Entities/Report.cs');
      expect(report, contains('AutoTakedownThreshold = 3'));
      // "three independent reports" in the terms — a number in prose that
      // drifts from the code is a promise the app stops keeping.
      expect(_read('frontend/src/i18n/en.js'), contains('three independent'));
    });
  });

  group('nothing on screen is a permanent empty state', () {
    test('the profile has two tabs, both with something in them', () {
      // The third was a bookmark tab behind an icon with nothing to bookmark
      // — a permanent empty state, which teaches people that tabs here might
      // be decoration and gives a reviewer an unfinished screen to point at.
      final profile = _code(
        'lib/features/profile/presentation/profile_screen.dart',
      );
      expect(profile, contains('length: 2,'));
      expect(profile, isNot(contains('Icons.bookmark_border')));

      // And the string it showed is gone rather than left to rot.
      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        expect(_read(arb), isNot(contains('"emptyNearby"')));
      }
    });
  });

  group('the reviewer is told what they need to know', () {
    test('the notes exist and answer the questions review asks', () {
      final notes = _read('docs/REVIEW_NOTES.md');

      // The one risk unique to this app: a map that only shows what is near
      // you, reviewed from a place that might have nothing near it.
      expect(notes, contains('Cupertino'));
      expect(notes, contains('DENY location'));

      // And one line per guideline a reviewer will be checking.
      for (final subject in [
        'Sign in with Apple',
        'Delete Account',
        'Restore purchases',
        'auto-renewing',
        '24 hours',
        'background location',
      ]) {
        expect(
          notes,
          contains(subject),
          reason: 'the notes never mention $subject',
        );
      }
    });
  });

  group('a refusal that will not change is not retried in silence', () {
    test('an owned-elsewhere refusal reaches whoever is waiting', () {
      // Apple returns `restored`, not `purchased`, when somebody buys a
      // subscription their store account already owns. Restore failures were
      // swallowed on the reasoning that Apple still has the transaction and
      // the next attempt will retry it — true for a dropped connection, false
      // for this: the subscription belongs to another Giftbox account, and it
      // will belong to it tomorrow too.
      final store = _code('lib/features/premium/data/store_service.dart');
      expect(store, contains('AppException? _refusal;'));
      expect(
        store,
        contains('purchase.status == PurchaseStatus.purchased || permanent'),
        reason: 'a permanent refusal must complete the waiter, whatever the '
            'status Apple attached to it',
      );
    });

    test('restore stops calling a refusal "nothing to restore"', () {
      final controller = _code(
        'lib/features/premium/data/premium_controller.dart',
      );
      expect(controller, contains('if (found == 0 && refusal != null) throw refusal;'));

      final screen = _code(
        'lib/features/premium/presentation/premium_screen.dart',
      );
      // Both paths — buying and restoring — say the same thing, and both say
      // what to do about it rather than only what went wrong.
      expect(
        RegExp('l10n.purchaseOwnedElsewhereBody').allMatches(screen).length,
        2,
      );
    });

    test('the message says what to do next', () {
      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        final source = _read(arb);
        expect(source, contains('"purchaseOwnedElsewhereBody"'));
      }
      expect(
        _read('lib/l10n/app_en.arb'),
        contains('use a different Apple account'),
      );
    });
  });

  group('no control pretends to be something it is not', () {
    test('the composer never offers to record a voice message', () {
      // On an empty field the send button turned into a microphone: it
      // advertised voice messages that do not exist, did nothing when
      // pressed, and stayed in full colour while doing nothing — so the only
      // way to learn it was dead was to press it. It is the first thing a
      // reviewer taps in a chat.
      final chat = _code(
        'lib/features/messages/presentation/chat_screen.dart',
      );
      expect(chat, isNot(contains('Icons.mic')));
      expect(chat, contains('Icons.send_rounded'));

      // And it looks as disabled as it is.
      expect(chat, contains('opacity: _hasText ? 1 : 0.38'));
    });

    test('the client invents no message kind the server cannot send', () {
      // MessageKind carried a fourth value, `voice`, that the wire parser
      // could never return — the server's enum is Text, Image, System — with
      // a mic icon and a "Voice message" line waiting behind it. Scaffolding
      // for a feature nobody had started reads to everybody else as a feature
      // that exists and is broken.
      final server = _read(
        'backend/src/Giftbox.Domain/Entities/Conversation.cs',
      );
      expect(server, contains('enum MessageKind { Text, Image, System }'));

      final client = _read('lib/features/messages/domain/chat_models.dart');
      expect(client, contains('enum MessageKind { text, image, system }'));

      // And nothing anywhere still renders the value that is gone.
      final offenders = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.contains('l10n'))
          .where((f) => f.readAsStringSync().contains('MessageKind.voice'))
          .map((f) => f.path)
          .toList();
      expect(offenders, isEmpty);
    });

    test('no button anywhere is wired to nothing', () {
      // A control with a null handler looks alive and is not. The audit found
      // none; this keeps it that way.
      final offenders = <String>[];
      final dead = RegExp(r'on(?:Tap|Pressed):\s*null');

      for (final file in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        if (dead.hasMatch(_code(file.path))) offenders.add(file.path);
      }

      expect(offenders, isEmpty);
    });
  });

  group('permissions ask for what is used and nothing more', () {
    test('no background location anywhere', () {
      // The single highest-risk permission for a location app, and the one
      // that turns a review into a conversation.
      final plist = _read('ios/Runner/Info.plist');
      expect(plist, isNot(contains('NSLocationAlwaysUsageDescription')));
      expect(
        plist,
        isNot(contains('NSLocationAlwaysAndWhenInUseUsageDescription')),
      );

      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
    });

    test('android declares nothing that is auto-rejected', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      for (final banned in [
        'QUERY_ALL_PACKAGES',
        'MANAGE_EXTERNAL_STORAGE',
        'READ_SMS',
        'RECEIVE_SMS',
        'READ_CALL_LOG',
        'PROCESS_OUTGOING_CALLS',
      ]) {
        expect(manifest, isNot(contains(banned)));
      }
    });

    test('partial photo access is declared for Android 14', () {
      // The picker builds its own grid, so a "selected photos" grant with no
      // declaration leaves it with nothing to show.
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('READ_MEDIA_VISUAL_USER_SELECTED'));
    });

    test('every iOS purpose string says what it is for', () {
      // Generic strings are a documented rejection reason.
      final plist = _read('ios/Runner/Info.plist');
      for (final key in [
        'NSLocationWhenInUseUsageDescription',
        'NSCameraUsageDescription',
        'NSPhotoLibraryUsageDescription',
      ]) {
        final at = plist.indexOf(key);
        expect(at, greaterThan(0), reason: '$key is missing');
        final value = plist.substring(at, at + 400);
        expect(
          value,
          contains('Giftbox'),
          reason: '$key does not say what the app does with it',
        );
      }
    });
  });

  group('what Apple scans for before a human sees it', () {
    test('the app declares tracking in a privacy manifest', () {
      // Required of any app that links its data with another company's for
      // targeted advertising, which the rewarded advert does. Without it the
      // upload is accepted and an ITMS notice arrives afterwards, which is
      // the worst moment to find out.
      final manifest = File('ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync();

      expect(manifest, contains('NSPrivacyTracking'));
      expect(manifest, contains('NSPrivacyCollectedDataTypeDeviceID'));
      expect(manifest, contains('NSPrivacyCollectedDataTypePurposeThirdPartyAdvertising'));

      // Required-reason APIs. Every plugin declares its own; this is the app
      // target's own use.
      expect(manifest, contains('NSPrivacyAccessedAPICategoryUserDefaults'));
      expect(manifest, contains('CA92.1'));
    });

    test('the manifest and the App Privacy answers are one story', () {
      // Apple generates a privacy report from the manifest and shows the
      // label from the App Store Connect answers. Two different stories about
      // the same app is the kind of thing that gets asked about, so the
      // answer sheet lives beside the manifest and names the same types.
      final manifest = File('ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync();
      final sheet = File('docs/APP_PRIVACY.md').readAsStringSync();

      const types = {
        'EmailAddress': 'Email Address',
        'PhoneNumber': 'Phone Number',
        'PreciseLocation': 'Precise Location',
        'CoarseLocation': 'Coarse Location',
        'PhotosorVideos': 'Photos or Videos',
        'EmailsorTextMessages': 'Emails or Text Messages',
        'ProductInteraction': 'Product Interaction',
        'PurchaseHistory': 'Purchase History',
        'DeviceID': 'Device ID',
      };

      types.forEach((manifestName, humanName) {
        expect(
          manifest,
          contains('NSPrivacyCollectedDataType$manifestName'),
          reason: '$humanName is on the answer sheet but not in the manifest',
        );
        expect(
          sheet,
          contains(humanName),
          reason: '$humanName is in the manifest but not on the answer sheet',
        );
      });

      // The two entries that are tracking, and the only two.
      final tracking = RegExp(
        r'NSPrivacyCollectedDataTypeTracking</key>\s*<true/>',
      ).allMatches(manifest).length;
      expect(
        tracking,
        2,
        reason: 'only the advertising identifier and coarse location track',
      );
    });

    test('the manifest is actually copied into the bundle', () {
      // A file sitting in ios/Runner is a file Xcode ignores. It has to be
      // referenced, grouped and listed in the resources phase — three
      // entries, and the failure mode of missing the third is a manifest
      // that exists in the repository and not in the app.
      final project = File(
        'ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();

      expect(project, contains('PrivacyInfo.xcprivacy */ = {isa = PBXFileReference'));
      expect(project, contains('PrivacyInfo.xcprivacy in Resources */ = {isa = PBXBuildFile'));
      expect(project, contains('PrivacyInfo.xcprivacy in Resources */,'));
    });

    test('the listing fits, and says what the code does', () {
      // Every figure in the listing is a figure in the code. A description
      // that is wrong about what the app does is the metadata rejection, and
      // it is earned quietly, months later, by somebody changing a constant.
      final listing = _read('docs/STORE_LISTING.md');

      final radius = _read(
        'backend/src/Giftbox.Application/Giftboxes/GiftboxService.cs',
      );
      expect(radius, contains('Free = 1000'));
      expect(radius, contains('Premium = 30_000'));
      expect(listing, contains('1 kilometre'));
      expect(listing, contains('30 km'));

      final ads = _read('backend/src/Giftbox.Domain/Entities/RewardedAdView.cs');
      expect(ads, contains('DailyLimit = 5'));
      expect(listing, contains('günde en fazla beş kez'));
      expect(listing, contains('five times a day at most'));

      final auth = _read(
        'backend/src/Giftbox.Application/Auth/AuthService.cs',
      );
      expect(auth, contains('MinimumAge = 18'));
      expect(listing, contains('18 yaş ve üzeri'));
      expect(listing, contains('aged 18 and over'));

      // Guideline 3.1.2: renewal terms and both legal links, in both
      // languages, where somebody can read them before buying.
      for (final needed in [
        'https://dropgiftbox.com/tr/terms',
        'https://dropgiftbox.com/tr/privacy',
        'https://dropgiftbox.com/en/terms',
        'https://dropgiftbox.com/en/privacy',
        'en az 24 saat önce iptal edilmezse',
        'at least 24 hours before the end',
      ]) {
        expect(listing, contains(needed));
      }
    });

    test('the name on the home screen is the name in the store', () {
      // Apple wants the App Store name and the installed name to be the same
      // app. They were "GiftBox" and "Giftbox" — close enough to pass and
      // wrong enough to look like nobody read it. The brand is written
      // GiftBox in the app, on the website and in both legal documents.
      expect(
        _read('ios/Runner/Info.plist'),
        contains('<string>GiftBox</string>'),
      );
      expect(
        _read('android/app/src/main/AndroidManifest.xml'),
        contains('android:label="GiftBox"'),
      );
    });

    test('the app is iPhone only, so no iPad screenshots are owed', () {
      // Apple requires iPad screenshots for any app that runs on iPad, and
      // would review it there. This one is a map, a camera and a location:
      // nothing about it was designed or tested for a tablet, and declaring a
      // device family we have never opened the app on is a promise made to a
      // reviewer who will check it.
      //
      // iPads can still install it and run it in compatibility mode.
      final project = File(
        'ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();

      expect(
        'TARGETED_DEVICE_FAMILY = "1";'.allMatches(project).length,
        3,
        reason: 'Debug, Release and Profile must agree',
      );
      expect(project, isNot(contains('TARGETED_DEVICE_FAMILY = "1,2"')));
    });

    test('nothing asks for a permission it does not use', () {
      // Apple rejects a usage description for a permission the app never
      // requests, and crashes on a permission requested without one.
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      final camera = File(
        'lib/features/media/presentation/camera_screen.dart',
      ).readAsStringSync();

      // The camera is opened without audio, so there is no microphone
      // permission to describe — and describing one we never ask for is its
      // own rejection.
      expect(camera, contains('enableAudio: false'));
      expect(plist, isNot(contains('NSMicrophoneUsageDescription')));

      // Foreground location only: no "Always" string, no background mode.
      expect(plist, contains('NSLocationWhenInUseUsageDescription'));
      expect(plist, isNot(contains('NSLocationAlwaysUsageDescription')));
      expect(plist, isNot(contains('<string>location</string>')));
    });
  });
}
