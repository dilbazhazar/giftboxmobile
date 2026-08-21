import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';
import 'core/storage/app_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait only, everywhere. The map, the Giftbox media and the chat
  // composer are all designed around a tall viewport; landscape is locked at
  // the OS level too (AndroidManifest + Info.plist) so this is belt and braces.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Weekday and month names for every locale the app offers. The Material
  // delegates happen to load these for the active locale too, but the date
  // separators in a chat are not going to depend on which delegate ran first.
  await initializeDateFormatting();

  final preferences = await AppPreferences.create();

  runApp(
    ProviderScope(
      overrides: [appPreferencesProvider.overrideWithValue(preferences)],
      child: const GiftboxApp(),
    ),
  );
}
