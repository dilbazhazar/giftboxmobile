import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Everything about the iOS release that can be checked without a Mac.
///
/// The build itself runs on Codemagic and takes twenty minutes to tell you it
/// is unhappy. Most of what goes wrong is not the build: it is a missing
/// Info.plist key, a bundle id that drifted, or a secret that slipped past
/// .gitignore. All of that is readable from Windows in under a second, so it
/// is read here instead of on a build machine.
void main() {
  String read(String path) => File(path).readAsStringSync();

  group('bundle identity', () {
    test('the app is com.dropgiftbox everywhere it is named', () {
      final project = read('ios/Runner.xcodeproj/project.pbxproj');
      final ids = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
          .allMatches(project)
          .map((m) => m.group(1)!.trim())
          .toSet();

      // The test target legitimately carries a suffix; nothing else may.
      expect(
        ids.where((id) => !id.endsWith('.RunnerTests')),
        {'com.dropgiftbox'},
        reason: 'the signing profile is issued for exactly one bundle id',
      );
    });

    test('codemagic signs the same bundle id the project builds', () {
      expect(read('codemagic.yaml'), contains('com.dropgiftbox'));
    });
  });

  group('Firebase', () {
    // A file can sit in ios/Runner/ for months, tracked in git, opened by
    // anyone who looks — and still never reach the phone, because Xcode only
    // ships what the project file lists. That is what happened here: the plist
    // was present and unreferenced, so `Firebase.initializeApp()` threw on
    // every iOS launch, push_service returned early, and the app never even
    // asked for notification permission. Nothing crashed. It just never
    // worked, and there was no way to see that from Windows.
    late String project;
    late String plist;

    setUp(() {
      project = read('ios/Runner.xcodeproj/project.pbxproj');
      plist = read('ios/Runner/GoogleService-Info.plist');
    });

    test('GoogleService-Info.plist exists', () {
      expect(File('ios/Runner/GoogleService-Info.plist').existsSync(), isTrue);
    });

    test('the Runner target actually copies it into the bundle', () {
      final buildFile = RegExp(
        r'([0-9A-F]{24}) /\* GoogleService-Info\.plist in Resources \*/ = '
        r'\{isa = PBXBuildFile;',
      ).firstMatch(project);

      expect(
        buildFile,
        isNotNull,
        reason: 'no PBXBuildFile — the plist is not part of any target',
      );

      final resources = RegExp(
        r'97C146EC1CF9000F007C117D /\* Resources \*/ = \{(.*?)\};',
        dotAll: true,
      ).firstMatch(project);

      expect(resources, isNotNull, reason: "the Runner target's Resources "
          'phase moved; this test needs its new id');
      expect(
        resources!.group(1),
        contains(buildFile!.group(1)!),
        reason: 'the plist is in the project but not in the Resources build '
            'phase, so it never reaches the app bundle and Firebase cannot '
            'configure itself',
      );
    });

    test('it is configured for the app being built', () {
      expect(plist, contains('com.dropgiftbox'));
      expect(plist, contains('giftbox-8c960'));
    });

    test('push is enabled in it', () {
      // IS_GCM_ENABLED false would disable messaging while leaving every
      // other part of the setup looking correct.
      // Firebase writes `<true></true>`, not the canonical `<true/>`. Both
      // parse; only one of them matches a naive pattern.
      final gcm = RegExp(
        r'<key>IS_GCM_ENABLED</key>\s*<(true|false)\s*(?:/>|></\1>)',
      ).firstMatch(plist);
      expect(gcm?.group(1), 'true');
    });
  });

  group('Info.plist', () {
    late String plist;

    setUp(() => plist = read('ios/Runner/Info.plist'));

    test('declares encryption compliance', () {
      // Without it every upload stops at "Missing Compliance" in App Store
      // Connect and never reaches a tester — a silent wait, not an error.
      expect(plist, contains('ITSAppUsesNonExemptEncryption'));
    });

    test('explains every permission it asks for', () {
      // Both stores reject a build that prompts without a purpose string, and
      // the prompt itself crashes the app on iOS when the key is absent.
      for (final key in const [
        'NSLocationWhenInUseUsageDescription',
        'NSCameraUsageDescription',
        'NSPhotoLibraryUsageDescription',
      ]) {
        expect(plist, contains(key), reason: '$key is missing');
        // The value has to be a sentence, not a placeholder.
        final value = RegExp(
          '<key>$key</key>\\s*<string>([^<]*)</string>',
        ).firstMatch(plist)?.group(1);
        expect(value, isNotNull, reason: '$key has no string');
        expect(
          value!.trim().length,
          greaterThan(20),
          reason: '$key reads as a placeholder',
        );
      }
    });

    test('takes the Maps key from a build setting, never from the file', () {
      expect(plist, contains(r'$(GOOGLE_MAPS_API_KEY)'));
      expect(
        plist,
        isNot(contains('AIza')),
        reason: 'a real key has been pasted into a committed file',
      );
    });

    test('is valid XML', () {
      // A plist that does not parse fails at packaging time, after the whole
      // build has already run.
      final opens = RegExp('<dict>').allMatches(plist).length;
      final closes = RegExp('</dict>').allMatches(plist).length;
      expect(opens, closes, reason: 'unbalanced <dict>');
      expect(plist.trim(), endsWith('</plist>'));
    });
  });

  group('sign in with apple', () {
    test('the entitlement exists and asks for the capability', () {
      final entitlements = read('ios/Runner/Runner.entitlements');
      expect(entitlements, contains('com.apple.developer.applesignin'));
      expect(entitlements.trim(), endsWith('</plist>'));
    });

    test('push asks for the production environment', () {
      // A build signed with a distribution profile talks to Apple's
      // production APNs. Left on "development" it receives a token the
      // production servers do not recognise, and push silently never
      // arrives — no error, no notifications.
      final entitlements = read('ios/Runner/Runner.entitlements');
      expect(entitlements, contains('aps-environment'));
      expect(entitlements, contains('production'));
      expect(
        entitlements,
        isNot(contains('<string>development</string>')),
      );
    });

    test('a data payload can wake the app', () {
      final plist = read('ios/Runner/Info.plist');
      expect(plist, contains('UIBackgroundModes'));
      expect(plist, contains('remote-notification'));
    });

    test('every Runner configuration is signed with it', () {
      // Attaching it to only Release is the classic version of this mistake:
      // it works in TestFlight and the button does nothing in a debug build,
      // or the reverse, and either way it looks like the plugin is broken.
      final project = read('ios/Runner.xcodeproj/project.pbxproj');
      final attached = RegExp(
        r'CODE_SIGN_ENTITLEMENTS = Runner/Runner\.entitlements;',
      ).allMatches(project).length;
      expect(attached, 3, reason: 'Debug, Release and Profile all need it');
    });

    test('the backend pins the audience to this bundle id', () {
      // A token minted for a different app passes every other check.
      final settings = read('backend/src/Giftbox.Api/appsettings.json');
      expect(settings, contains('AppleAuth'));
      expect(settings, contains('com.dropgiftbox'));
    });
  });

  group('the app icon', () {
    test('the App Store icon is 1024 and carries no alpha', () {
      // Apple refuses a transparent icon, and refuses it at upload time —
      // after the whole build has already run.
      final bytes = File(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
      ).readAsBytesSync();

      final width = ByteData.sublistView(bytes, 16, 20).getUint32(0);
      final height = ByteData.sublistView(bytes, 20, 24).getUint32(0);
      final colourType = bytes[25];

      expect(width, 1024);
      expect(height, 1024);
      // 2 is RGB. 4 and 6 carry alpha; 3 is a palette, which can carry tRNS.
      expect(colourType, 2, reason: 'the icon must be opaque RGB');
    });

    test('every size the platforms ask for was generated', () {
      final ios = Directory(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset',
      ).listSync().where((f) => f.path.endsWith('.png'));
      expect(ios.length, greaterThanOrEqualTo(15));

      for (final density in const [
        'mdpi',
        'hdpi',
        'xhdpi',
        'xxhdpi',
        'xxxhdpi',
      ]) {
        expect(
          File('android/app/src/main/res/mipmap-$density/ic_launcher.png').existsSync(),
          isTrue,
          reason: '$density is missing',
        );
      }
    });

    test('android has an adaptive icon, not just a square', () {
      // Without this the launcher draws a plain square on every modern
      // Android and the icon looks a decade old.
      final xml = File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      ).readAsStringSync();

      expect(xml, contains('adaptive-icon'));
      expect(xml, contains('ic_launcher_background'));
      expect(xml, contains('ic_launcher_foreground'));
    });

    test('the two adaptive layers agree on the colour they share', () {
      // The foreground carries a block of the artwork's own background, and
      // the plate behind it is meant to be that same colour so the block's
      // edges cannot be seen. If one is changed and the other is not, a square
      // appears around the icon — on the phone, not here.
      final colours = File(
        'android/app/src/main/res/values/colors.xml',
      ).readAsStringSync();
      final plate = RegExp(
        r'name="ic_launcher_background">\s*(#[0-9A-Fa-f]{6})',
      ).firstMatch(colours)?.group(1)?.toUpperCase();

      final pubspec = read('pubspec.yaml');
      final configured = RegExp(
        r'adaptive_icon_background:\s*"(#[0-9A-Fa-f]{6})"',
      ).firstMatch(pubspec)?.group(1)?.toUpperCase();

      expect(plate, isNotNull);
      expect(plate, configured);
    });

    test('the foreground fades to the artwork, not to black', () {
      // Where the foreground layer is transparent, its colour channels still
      // matter: every scaler between the file and a launcher interpolates them
      // alongside the alpha. Transparent *black* around the artwork drags the
      // edge pixels dark and rings the icon with a fringe — one that appears
      // only after resizing, which is to say never on a desktop and always on
      // a phone.
      final bytes = File(
        'android/app/src/main/res/drawable-xxxhdpi/ic_launcher_foreground.png',
      ).readAsBytesSync();
      final pixels = _decodeRgba(bytes);

      final corner = pixels(0, 0);
      expect(corner.a, 0, reason: 'the corner should be transparent');
      expect(
        corner.r + corner.g + corner.b,
        greaterThan(0),
        reason: 'transparent black here becomes a dark halo once scaled; the '
            'invisible pixels must carry the artwork background colour',
      );
    });
  });

  group('secrets stay out of the repository', () {
    late String ignore;

    setUp(() => ignore = read('.gitignore'));

    test('the Maps key file is ignored', () {
      // android/local.properties holds the real key on a developer machine.
      expect(ignore, contains('android/local.properties'));
      expect(ignore, contains('ios/Flutter/Secrets.xcconfig'));
    });

    test('signing material is ignored', () {
      for (final pattern in const ['*.p8', '*.p12', '*.mobileprovision']) {
        expect(ignore, contains(pattern), reason: '$pattern is not ignored');
      }
    });

    test('any signing material lying about is covered by a rule', () {
      // Keeping the App Store Connect key in the project folder is reasonable
      // — Apple lets you download it exactly once, and a file you can see is a
      // file you have not lost. The danger was never that it exists; it is
      // that it gets committed. So this checks the rule that stops that, for
      // every kind of key that could land here.
      final found = Directory('.')
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .map((f) => f.path.replaceAll(r'', '/'))
          .where((p) => !p.contains('/build/') && !p.contains('/.dart_tool/'))
          .where(
            (p) =>
                p.endsWith('.p8') ||
                p.endsWith('.p12') ||
                p.endsWith('.mobileprovision'),
          );

      for (final path in found) {
        final extension = path.substring(path.lastIndexOf('.'));
        expect(
          ignore,
          contains('*$extension'),
          reason: '$path is in the tree and nothing stops it being committed',
        );
      }
    });
  });

  group('codemagic', () {
    late String config;

    setUp(() => config = read('codemagic.yaml'));

    test('has a signed path and an unsigned one', () {
      // The unsigned workflow is what separates "does it build" from "does it
      // sign" — two problems that produce the same red build without it.
      expect(config, contains('ios-release:'));
      expect(config, contains('ios-unsigned:'));
    });

    test('creates the profile rather than expecting one to exist', () {
      // A first release has no provisioning profile yet, and automatic
      // signing does not make one.
      expect(config, contains('fetch-signing-files'));
      expect(config, contains('--create'));
    });

    test('runs the tests before it publishes anything', () {
      // The shared step is where the command lives; the release workflow has
      // to actually reference it, or the tests are defined and never run.
      final verify = config.substring(
        config.indexOf('- &verify'),
        config.indexOf('- &ios_maps_key'),
      );
      expect(verify, contains('flutter analyze'));
      expect(verify, contains('flutter test'));

      final release = config.substring(
        config.indexOf('ios-release:'),
        config.indexOf('ios-unsigned:'),
      );
      expect(release, contains('*verify'));
    });

    test('pins one Flutter version, and pins it everywhere', () {
      // This used to name the version twice — here and in codemagic.yaml —
      // and the pair drifted the first time Flutter was upgraded: the yaml
      // moved, the test did not, and CI failed on a build whose only sin was
      // being current. A test that has to be edited in lockstep with the
      // thing it guards is a test that will be edited wrongly.
      //
      // What is actually worth guarding is that the file agrees with itself:
      // the version appears in several workflows, and a partial edit pins iOS
      // to one Flutter and Android to another, which fails in the cloud and
      // nowhere else.
      final pins = RegExp(r'flutter:\s*([0-9]+\.[0-9]+\.[0-9]+)')
          .allMatches(config)
          .map((m) => m.group(1)!)
          .toSet();

      expect(pins, hasLength(1), reason: 'codemagic pins $pins — pick one');

      // And that the Dart constraint is a caret range, which is what lets a
      // Flutter upgrade land without editing the pubspec: the SDK it ships
      // moves forward inside the range rather than out of it.
      expect(read('pubspec.yaml'), matches(RegExp(r'sdk: \^3\.[0-9]+\.[0-9]+')));
    });

    test('carries no key of its own', () {
      expect(config, isNot(contains('AIza')));
      expect(config, isNot(contains('BEGIN PRIVATE KEY')));
    });
  });
}

/// One pixel out of a PNG, without a package to do it.
///
/// Only what this file needs: the icons are written by flutter_launcher_icons
/// as non-interlaced 8-bit RGBA, and reading one corner is not worth a
/// dependency the app itself would then ship.
_Rgba Function(int x, int y) _decodeRgba(Uint8List bytes) {
  final width = ByteData.sublistView(bytes, 16, 20).getUint32(0);
  final colourType = bytes[25];
  if (colourType != 6) {
    throw StateError('expected RGBA, got colour type $colourType');
  }

  final data = <int>[];
  var offset = 8;
  while (offset + 8 <= bytes.length) {
    final length = ByteData.sublistView(bytes, offset, offset + 4).getUint32(0);
    final name = String.fromCharCodes(bytes.sublist(offset + 4, offset + 8));
    if (name == 'IDAT') {
      data.addAll(bytes.sublist(offset + 8, offset + 8 + length));
    }
    offset += 12 + length;
  }

  final raw = ZLibDecoder().convert(data);
  const channels = 4;
  final stride = width * channels + 1;

  // Undo the per-row filters. Only the rows up to the one asked for would be
  // needed, but the corner is row zero and unfiltering everything keeps this
  // short enough to read.
  final out = Uint8List(raw.length);
  out.setAll(0, raw);
  for (var row = 0; row * stride < raw.length; row++) {
    final start = row * stride;
    final filter = out[start];
    for (var i = 0; i < width * channels; i++) {
      final index = start + 1 + i;
      final left = i >= channels ? out[index - channels] : 0;
      final up = row > 0 ? out[index - stride] : 0;
      final upLeft = (row > 0 && i >= channels) ? out[index - stride - channels] : 0;
      out[index] = switch (filter) {
        1 => (out[index] + left) & 0xFF,
        2 => (out[index] + up) & 0xFF,
        3 => (out[index] + (left + up) ~/ 2) & 0xFF,
        4 => (out[index] + _paeth(left, up, upLeft)) & 0xFF,
        _ => out[index],
      };
    }
    out[start] = 0;
  }

  return (int x, int y) {
    final at = y * stride + 1 + x * channels;
    return _Rgba(out[at], out[at + 1], out[at + 2], out[at + 3]);
  };
}

int _paeth(int a, int b, int c) {
  final p = a + b - c;
  final pa = (p - a).abs(), pb = (p - b).abs(), pc = (p - c).abs();
  if (pa <= pb && pa <= pc) return a;
  return pb <= pc ? b : c;
}

class _Rgba {
  const _Rgba(this.r, this.g, this.b, this.a);
  final int r, g, b, a;
}
