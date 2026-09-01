# Rewarded ads

The only advertising in Giftbox. There are no banners, no interstitials and
nothing that plays on its own: a person taps **Reklam İzle**, watches one
through, and is paid 15 GiftCoins. Five a day, resetting at midnight in
Turkey.

## The account

| | |
|---|---|
| AdMob app id | `ca-app-pub-7461002640544663~9290206193` |
| Rewarded unit | `ca-app-pub-7461002640544663/8238295624` |
| Debug unit | `ca-app-pub-3940256099942544/5224354917` (Google's, always fills) |

## Why the pubspec pins CocoaPods

`pubspec.yaml` carries `flutter: config: enable-swift-package-manager: false`,
and it has to stay.

Flutter picks an integration per plugin: one that ships a `Package.swift` is
handled by Swift Package Manager and left out of the Podfile entirely. That is
fine until a plugin which is **not** SPM-ready depends on one that **is**, by
pod name — then it asks CocoaPods for a pod nobody declared:

```
[!] Unable to find a specification for `webview_flutter_wkwebview`
    depended upon by `google_mobile_ads`
```

`google_mobile_ads` 5.x had no `Package.swift`; `webview_flutter_wkwebview`
has had one for a while, and the ad plugin's podspec names it as a pod
dependency. A Windows machine turns SPM off by itself, because it cannot
build for iOS at all — so this could only ever appear on the first macOS
runner that saw the plugin, which is exactly where it appeared.

Upgrading to `google_mobile_ads` 9.x removes the mismatch on its own (9.x
ships both a podspec and a `Package.swift`), but the pin stays anyway: the CI
pipeline runs `pod install` as its own step and then builds, and one
integration path on every machine is the only version of that pipeline whose
failures mean the same thing everywhere.

## Why the Podfile relaxes one compiler check

Two files in the plugin — `FLTAd_Internal.h` and `FLTAdPreloader.h` — import
`<GoogleMobileAds/GoogleMobileAds_Beta.h>`, which the Google Mobile Ads SDK
ships under `PrivateHeaders` and leaves out of its module map. This project
uses `use_frameworks!` (Google Maps and Sign in with Apple both need it), and
inside a framework module Clang refuses a non-modular include:

```
Include of non-modular header inside framework module
'google_mobile_ads.FLTAd_Internal'
```

`CLANG_ALLOW_NON_MODULAR_INCLUDES_IN_FRAMEWORK_MODULES = YES` is set in two
places, and both are needed:

- `ios/Podfile`, in `post_install`, for every target in the Pods project.
- `ios/Runner.xcodeproj/project.pbxproj`, on Runner's **Debug, Release and
  Profile** configurations.

The second is the one that actually fixed it. A module is built in the context
of whoever imports it, and what imports `google_mobile_ads` is
`GeneratedPluginRegistrant.m` in Runner — a target in a different project,
which a Podfile cannot reach. Setting it on the pods alone changed nothing,
and the build failed again with exactly the same two errors.

The flag says nothing about our own headers, which have no non-modular
includes to allow. It changes what the compiler is willing to read, not what
the app does, and it is invisible to App Store review.

The app id is written down three times — [ad_ids.dart](../lib/features/ads/data/ad_ids.dart),
`AndroidManifest.xml` and `Info.plist` — because the SDK reads it from the
platform files before any Dart runs. `test/features/rewarded_ads_test.dart`
holds the three copies equal.

A **release** build asks for the live unit; anything else asks for Google's
test unit. Requesting live ads from a development device is what gets an AdMob
account suspended for invalid traffic, and a suspension is not appealed
quickly.

The two test units are **not the same on both platforms**. Asking iOS for the
Android one is a request that goes out and never fills, which looks exactly
like an account with no demand.

### Seeing an ad on a real device before the app is published

This is the trap, and it costs a week if you do not know about it:

> A TestFlight build is a **release** build. A release build asks the **live**
> unit. A live unit belonging to an account whose app is not published yet —
> and is therefore not linked to a store listing — has almost nothing to
> serve. The advert never appears and **nothing in the app is wrong**.

So a release build can be told, explicitly, to ask Google's test units:

```
flutter build ipa --release --dart-define=ADMOB_ALLOW_TEST_ADS=true
```

In Codemagic, set `ADMOB_ALLOW_TEST_ADS=true` in the `giftbox_keys` variable
group and run the build; the log says loudly which units it used. **Unset it
for a store submission** — a store build carrying it earns nothing and nobody
would notice.

The diagnostics sheet (hold the ad button) names the unit that was actually
requested, so a build can always be asked what it is doing rather than
guessed at.

### Registering a device for live ads

Run a build once and read the device log. The SDK prints:

```
Use RequestConfiguration.Builder().setTestDeviceIds(Arrays.asList("33BE2250B43518CCDA7DE426D04EE231"))
```

Pass it at build time:

```
--dart-define=ADMOB_TEST_DEVICE_IDS=33BE2250B43518CCDA7DE426D04EE231
```

The phone then sees test adverts through the **real** unit, so the integration
is proven without the revenue being polluted. It identifies a handset, not a
person, and changes when the app is reinstalled.

Registering it matters in the other direction too: hand-testing a live-unit
build with no test device produces real impressions on our own inventory,
which is the most common reason AdMob closes an account. The diagnostics sheet
warns when that is the situation.

Registering a device **in the AdMob console** instead works by matching the
advertising identifier, so it only works while tracking is allowed — and stops
the moment it is refused, which is why granting the prompt made adverts appear
and refusing it made them vanish.

## The rule the whole thing rests on

**Nothing is deducted until Google says the ad was watched through.**

1. `POST /api/v1/rewards/ad` — the server hands out a view id. Costs nothing;
   the day's allowance is untouched.
2. The app loads and shows the rewarded ad. The format cannot be skipped.
3. `onUserEarnedReward` fires, or it does not.
4. Only if it fired: `POST /api/v1/rewards/ad/{viewId}/claim`. The server
   stamps the view, spends one of the day's five, and writes the ledger entry.

An ad that failed to fill, was closed early, or never reported a reward never
reaches step 4, so the right is still there. That is deliberate: a limit that
is spent by a phone call arriving at the wrong moment is a punishment, not a
limit.

### What the server refuses

| Code | When |
|---|---|
| `AD_LIMIT_REACHED` | The day's five are gone. Returned from both the start and the claim; the one at the claim is the rule and the one at the start is a courtesy. |
| `AD_NOT_FOUND` | Not this account's view, already claimed, or started more than 15 minutes ago. |
| `AD_TOO_FAST` | Claimed less than 5 seconds after it was handed out. A rewarded ad cannot be skipped before five seconds, so a reward arriving sooner did not come from watching one. The stamp is rolled back, so the view stays claimable. |

The day's count is spent with a single statement whose limit lives in the
`ON CONFLICT DO UPDATE ... WHERE` clause, so five views finishing at once
cannot each read four and each pay. Verified against the live server with
eight concurrent claims: exactly five paid.

## Server-side verification

The phone is not a witness. The SDK reports the reward on the device, which
means the app's own API can be asked to pay for an advert nobody watched.
Google will instead call us directly, signed:

```
GET https://backend-cti.dropgiftbox.com/api/v1/rewards/ad/ssv
      ?ad_network=…&ad_unit=…&custom_data=<view id>&reward_amount=15
      &reward_item=GiftCoin&timestamp=…&transaction_id=…&user_id=<user id>
      &signature=…&key_id=…
```

`custom_data` carries the view id, set on the ad before it is shown, so the
callback names the view it is about. The signature covers everything up to
`&signature=`, so neither the view nor the amount can be changed on the way.

The endpoint is anonymous — Google holds no session — and the proof is the
signature. It is verified with ECDSA over SHA-256 against the keys published
at `Ads:KeysUrl`, and the signed bytes are the raw query **exactly as it
arrived**: reading the parameters and putting them back together re-encodes a
character somewhere and nothing verifies again. Google's encoding is DER, not
the raw `r||s` pair, which is why the verification names
`DSASignatureFormat.Rfc3279DerSequence` — the obvious overload fails silently.

An unknown key id triggers one refetch, no more often than every five
minutes, so a flood of forged callbacks cannot become a flood of requests to
Google's key server.

### The flag

| Setting | Default | Meaning |
|---|---|---|
| `ADS_REQUIRE_VERIFICATION` | `false` | Whether the phone's word counts on its own. |
| `ADS_KEYS_URL` | Google's | Where the verifier keys come from. |

While it is **false**, the app's claim pays as before and a callback that
arrives is still recorded. While it is **true**, the claim returns
`AD_NOT_VERIFIED` until Google's call has landed; the app asks again every
800ms for about seven seconds, and if it never arrives it says the reward is
on its way — because it is. Google pays the server, not the phone, so a late
callback still credits and the next refresh of the screen shows it.

It starts off on purpose. Turning it on before the callback URL is live in
the AdMob console would mean no reward is ever paid, and the only symptom
would be a button that appears to do nothing.

**Turn it on** by setting `ADS_REQUIRE_VERIFICATION=true` in
`/opt/giftbox/.env` and restarting the API — but only after a real callback
has been seen arriving:

```sh
docker exec giftbox-postgres-1 psql -U giftbox -d giftbox -tAc \
  'select count(*) from rewarded_ad_views where "VerifiedAt" is not null'
```

### Paying once, however many callbacks arrive

Google retries a callback whose response it did not like, so every step is
idempotent and any one of three guards is enough on its own: the `EarnedAt`
stamp on the view, the day's counter that refuses past five, and the ledger's
unique index on `(UserId, Reason, SubjectId)`. `VerifiedAt` is written only
when it is still null, so a retry does not move a timestamp.

Anything already dealt with — a duplicate, a view we have no row for, a day
that filled up — is answered with 200, because none of those get better on a
second attempt. A bad signature is the one thing answered with a refusal.

### How this was verified

[`backend/ops/smoke_ssv.py`](../backend/ops/smoke_ssv.py) runs the whole path against the live server: it
generates a P-256 key, publishes it where the server is pointed, signs a real
callback, and follows the money. Tampered content is refused, a signature from
a different key is refused, the correct one pays exactly 15, a retry pays
nothing more, and a signed callback naming a view that does not exist creates
nothing. The `.env` is restored afterwards.

## SKAdNetworkItems

`ios/Runner/Info.plist` lists 50 SKAdNetwork identifiers. They are not a
permission and they collect nothing.

SKAdNetwork is Apple's attribution without identification: when an advert
shown in GiftBox leads to an install, **iOS itself** sends the ad network a
receipt saying so, with no person attached. It sends that receipt only to
networks named in the plist. A network that is missing never learns its advert
worked, so its advertisers cannot measure the spend and bid less for space
here — or stop bidding for it. Leaving the list out costs revenue, not
privacy.

The list is Google's published set of the networks that buy through AdMob:
[developers.google.com/admob/ios/3p-skadnetworks](https://developers.google.com/admob/ios/3p-skadnetworks),
dated 2026-01-30 when it was copied in. **It grows** — refetch it before a
release. A test holds the count at 50 or more, refuses duplicates, and insists
on `cstr6suwn9`, which is Google's own and the one this app actually sells
through.

## app-ads.txt

`https://dropgiftbox.com/app-ads.txt` names the AdMob account as an authorised
seller of GiftBox inventory. A programmatic buyer that finds no such file, or
one that does not name the seller offering the impression, treats the bid as
unauthorised — which is not an error anybody sees, only demand that quietly
does not arrive.

It is served from `frontend/public/app-ads.txt` and deploys with the site.
Google **verifies** it by reading the developer website on the store listing,
so it does nothing at all until the app is published with `dropgiftbox.com`
set as that website. Until then it is correct and inert.

## Consent

Two questions, in this order, once per launch, the first time an ad is about
to be requested:

1. **Google's User Messaging Platform** — whether ads may use personal data at
   all. This is the GDPR/KVKK record, and it is shown only where Google says a
   form is required (the EEA, the UK).
2. **Apple's App Tracking Transparency** — whether this app may read the
   device advertising identifier. iOS only.

UMP first, because a person who has just refused personalised ads should not
then be asked by iOS for the identifier that would deliver them. Google's own
guidance says the same.

Everything degrades to a non-personalised ad: a form that will not load, a
region with no form, a refused prompt. The one thing consent never does is
block the reward.

The three steps are independent, and that is the point. They were once in a
single `try`, and a consent update that failed — which is what a publisher
account with no published message does — skipped the tracking prompt and
skipped starting the SDK. The result was an app that never asked for
permission and never had an ad to show: two symptoms, one brace.

### Personalised ads, by region

- **EEA and UK** — a published **GDPR message** in AdMob is what permits them.
  Without one, `requestConsentInfoUpdate` has nothing to serve and those users
  get non-personalised ads at best.
- **iOS, everywhere** — personalisation needs the advertising identifier,
  which needs **App Tracking Transparency**. If the device's global *Settings →
  Privacy & Security → Tracking → Allow Apps to Request to Track* is off, no
  prompt ever appears, the status is already denied, and the identifier reads
  as all zeroes.
- **Android** — no separate prompt; the UMP answer governs.

An identifier of all zeroes also means a device registered in the AdMob
console as a test device **matches nobody**, because the console matches on
that identifier. That is why a phone that "was added as a test device" still
gets live requests and no fill.

### When tracking is refused

The advert still plays and still pays. What changes is that the request goes
out with `nonPersonalizedAds: true` — said out loud rather than left to the
SDK to infer — so it is chosen knowing nothing about the person watching,
which is the only kind we are allowed to ask for without the identifier.

Refusing does mean **less fill**, and on a device registered as a test device
in the AdMob console it means *no* fill: the console matches on the
advertising identifier, and a refused identifier reads as all zeroes and
matches nobody. That is why a phone with tracking on sees ads immediately and
the same phone with tracking off sees none — it stopped being a test device,
and a new account has almost nothing to serve a real request with.

### Diagnostics on the device

Hold the ad button. A sheet reports which unit was asked, what both consent
questions answered, whether the SDK started and with which adapters, the
advertising identifier, and the last load error verbatim. It exists because
"there is no ad right now" is four situations wearing one sentence — no fill,
no network, consent refused, SDK never started — and on a TestFlight build
from a Windows machine there is no other way to tell them apart.

## What has to be done in the consoles

Neither of these can be done from the repository.

### AdMob

- **Privacy & messaging → GDPR** — create the EU consent message, add
  `dropgiftbox.com/tr/privacy` and `/en/privacy` as the privacy policy URL,
  publish it. Without a published message the UMP form silently returns
  "nothing to show" in the EEA and ads there are served non-personalised.
- **Privacy & messaging → US states** — same, if the app is listed in the US.
- **App settings → App Store / Play listing** — link the AdMob app to the
  real store listing once the app is published, otherwise the account stays
  in "app not found" and fill rates stay near zero.
- **Ad unit → Server-side verification → Callback URL** — set it to
  `https://backend-cti.dropgiftbox.com/api/v1/rewards/ad/ssv`. This is the
  one that decides whether a reward can be trusted; everything else on this
  list affects revenue, and this one affects correctness.

### App Store Connect

The App Privacy questionnaire has to declare, under **Third-Party
Advertising**:

- *Identifiers → Device ID* — used for Third-Party Advertising, linked to the
  user, used for tracking.
- *Location → Coarse Location* — used for Third-Party Advertising.

And the app must answer **Yes** to "Does this app use the Advertising
Identifier (IDFA)?", with *Serve advertisements within the app* ticked.

### Google Play

Data safety form: Device or other IDs — collected, shared, for Advertising or
marketing. Plus the Ads declaration ("Does your app contain ads?" → Yes).

## The privacy documents

Both the [privacy policy](https://dropgiftbox.com/tr/privacy) and the
[KVKK notice](https://dropgiftbox.com/tr/kvkk) name AdMob, say that an ad is
loaded only when the button is pressed, and say that refusing consent leaves
the reward unchanged. The store reviewers compare the questionnaire against
these pages; they have to keep saying the same thing.
