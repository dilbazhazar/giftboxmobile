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

The app id is written down three times — [ad_ids.dart](../lib/features/ads/data/ad_ids.dart),
`AndroidManifest.xml` and `Info.plist` — because the SDK reads it from the
platform files before any Dart runs. `test/features/rewarded_ads_test.dart`
holds the three copies equal.

A **release** build asks for the live unit; anything else asks for Google's
test unit. Requesting live ads from a development device is what gets an AdMob
account suspended for invalid traffic, and a suspension is not appealed
quickly.

### Seeing a real ad on your own phone

Run a release build once and read the device log. The SDK prints:

```
Use RequestConfiguration.Builder().setTestDeviceIds(Arrays.asList("33BE2250B43518CCDA7DE426D04EE231"))
```

Put that string into `AdIds.testDevices`. The phone then sees live ads without
its taps counting as real traffic. The value identifies a handset, not a
person, and it changes when the app is reinstalled.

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

### What this is not

It is not proof. Google can be asked to confirm a view server-side (**SSV**),
and until that is wired up somebody with the app's own API can claim a view
they did not watch. What bounds that is the cap: 75 GiftCoins a day, which is
less than the fourth day of the daily run pays for simply opening the app.
There is more to gain by showing up than by cheating.

Wiring SSV up later means adding a public callback endpoint, verifying the
ECDSA signature against `https://gstatic.com/admob/reward/verifier-keys.json`,
and putting our URL into the ad unit's settings in the AdMob console. The
`custom_data` field would carry the view id, which already exists for exactly
this shape.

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
