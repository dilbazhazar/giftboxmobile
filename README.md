# Giftbox — Flutter client

Map-first social app: leave a Giftbox at your **current** real-world location, it
lives for 24 hours, and people nearby can open it. The full product specification
is in [mvp.md](mvp.md) and it wins over anything written here.

## Status

The client is built and runnable. Every repository currently serves in-memory
fixtures (`AppConfig.useMockData == true`) because the backend hosts are still
being provisioned — the DTO shapes already match the planned API, so switching
over is a one-flag change plus the `Api*Repository` implementations that are
already stubbed in.

| Area | State |
| --- | --- |
| Onboarding (4 pages) | done |
| Google / Apple / email sign-in | **mocked** — no provider SDK wired yet |
| Light & dark theme, follows the OS | done |
| Map, markers, access-radius circle | done (needs a Maps API key) |
| Create Giftbox (immutable location) | done, media picked from camera/gallery |
| Discover, Giftbox detail, Profile, Messages, Chat, Friends | done |
| Settings (theme, language, sign out) | done |
| REST / SignalR wiring | pending backend |
| Push notifications (FCM) | not started |

## Running it

```bash
flutter pub get
flutter run
```

### Google Maps key (required for the map to render)

The key is a build input and is never committed.

**Android** — add to `android/local.properties`:

```properties
GOOGLE_MAPS_API_KEY=AIza...
```

**iOS** — copy the example and fill it in:

```bash
cp ios/Flutter/Secrets.xcconfig.example ios/Flutter/Secrets.xcconfig
```

Both files are gitignored. On CI the values come from the Codemagic environment
group `giftbox_common`.

Restrict each key in Google Cloud Console: the Android key to the package name
`com.dropgiftbox` + signing SHA-1, the iOS key to the bundle id
`com.dropgiftbox`.

## Environments

Hosts are compile-time constants so one codebase builds every environment:

```bash
flutter run \
  --dart-define=APP_ENV=production \
  --dart-define=API_BASE_URL=https://backend-cti.dropgiftbox.com \
  --dart-define=REALTIME_BASE_URL=https://backend-ws.dropgiftbox.com \
  --dart-define=USE_MOCK_DATA=false
```

| Define | Default | Meaning |
| --- | --- | --- |
| `API_BASE_URL` | `https://backend-cti.dropgiftbox.com` | REST API host, `/api/v1` is appended |
| `REALTIME_BASE_URL` | `https://backend-ws.dropgiftbox.com` | SignalR host, hub at `/hubs/chat` |
| `USE_MOCK_DATA` | `true` | Serve fixtures instead of calling the API |
| `APP_ENV` | `development` | `development` \| `staging` \| `production` |

The active values are shown at the bottom of the Settings screen.

## Project layout

```text
lib/
  core/
    config/      compile-time environment
    errors/      AppException + stable backend error codes
    location/    geolocator wrapper, permission states
    mock/        fixtures used until the API is live
    networking/  Dio client, bearer injection, Problem Details mapping
    routing/     GoRouter, redirect guards, bottom-nav shell
    settings/    theme mode + locale, persisted
    storage/     preferences (plain) and tokens (Keychain/Keystore)
    theme/       AppColors, AppPalette, AppTypography, AppTheme
    utils/       formatters
    widgets/     shared UI primitives
  features/
    <feature>/data | domain | presentation
```

Widgets never call the API directly: screens read Riverpod providers, providers
call repositories, repositories own the transport.

## Design system

Colours come from `AppPalette` via `context.palette` — no raw hex in widgets.

| | Light | Dark |
| --- | --- | --- |
| Primary action | `#8F2C2C` | `#FF5757` |
| Background | `#F8F8F6` | `#0D0D0F` |
| Surface | `#FFFFFF` | `#171719` |

No blue, no purple, no neon gradients. `ThemeMode.system` is the default, so the
app follows the device appearance until the user picks a side in Settings.

Type is bundled Inter (400–800), chosen for Turkish diacritics and legible
digits. It ships as an asset rather than being fetched at runtime so first
launch, offline use and tests all render identically.

The Giftbox mark is painted (`GiftGlyph`), not a raster asset, so map markers
stay crisp at any size. Product-owner premium artwork will be served from
`/api/v1/icons/giftbox` and must not be hard-coded into the app.

## Localisation

Turkish (template) and English, in `lib/l10n/*.arb`. Regenerate after editing:

```bash
flutter gen-l10n
```

No user-facing string belongs in a widget.

## Tests

```bash
flutter test
```

Covers the business rules that must not regress: the `#8F2C2C` / `#FF5757`
brand colours, no blue as a brand colour, the 1 km / 30 km entitlement split,
the 24-hour lifetime, location immutability, and out-of-range open refusal.

## CI

[`codemagic.yaml`](codemagic.yaml) defines four workflows:

| Workflow | Purpose |
| --- | --- |
| `verify` | analyzer + tests on pull requests |
| `ios-unsigned` | proves the iOS build compiles before certificates exist |
| `ios-release` | signed IPA, uploaded to TestFlight |
| `android-release` | signed AAB |

`ios-release` needs the App Store Connect integration and a `com.dropgiftbox`
bundle id in the Apple developer account; `android-release` needs a keystore
uploaded to Codemagic as `giftbox_keystore`. Start with `ios-unsigned` — it runs
with nothing but the Maps key.

## Notes

`android/settings.gradle.kts` pins the Kotlin Gradle plugin to **2.2.0**. The
2.1.x compiler that ships with the Flutter 3.35 template crashes on
`google_maps_flutter_android`'s generated Pigeon code, so do not lower it.

## Next

1. Point `Api*Repository` at the real hosts and set `USE_MOCK_DATA=false`.
2. Replace `MockAuthRepository` with `google_sign_in` + `sign_in_with_apple`,
   exchanging the provider id token for our own JWT pair.
3. SignalR client for chat, typing, presence and delivery receipts.
4. Firebase Cloud Messaging + device token registration.
5. Signed media upload URLs for Giftbox and post media.
