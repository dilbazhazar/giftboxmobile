# App Privacy — the answer sheet

App Store Connect asks the same four questions about every data type: is it
collected, what for, is it linked to the person, and is it used for tracking.
This is every answer for GiftBox, in the order the form asks them.

It must match `ios/Runner/PrivacyInfo.xcprivacy` exactly — Apple generates a
privacy report from the manifest and shows the label from these answers, and
two different stories about the same app is the kind of thing that gets asked
about. Change one, change the other.

## Contact Info

| Data type | Collected | Purpose | Linked | Tracking |
|---|---|---|---|---|
| Email Address | Yes | App Functionality | Yes | No |
| Name | Yes | App Functionality | Yes | No |
| Phone Number | Yes | App Functionality | Yes | No |
| Physical Address | No | | | |
| Other User Contact Info | No | | | |

The name is the display name. The phone number is optional in the app and can
be left empty, but "collected" means *can be* collected, so it is a yes.

## Location

| Data type | Collected | Purpose | Linked | Tracking |
|---|---|---|---|---|
| Precise Location | Yes | App Functionality | Yes | **No** |
| Coarse Location | Yes | Third-Party Advertising | Yes | **Yes** |

Two different things, and the difference matters. The precise location places
a Giftbox and finds nearby ones; it never leaves our own servers and is never
sold or shared. The coarse one is country or city level, read by the ad SDK to
choose an advert, and that is tracking by Apple's definition.

## User Content

| Data type | Collected | Purpose | Linked | Tracking |
|---|---|---|---|---|
| Photos or Videos | Yes | App Functionality | Yes | No |
| Emails or Text Messages | Yes | App Functionality | Yes | No |
| Customer Support | Yes | App Functionality | Yes | No |
| Audio Data | No | | | |
| Gameplay Content | No | | | |
| Other User Content | No | | | |

"Emails or Text Messages" is the direct messages between people, stored so a
conversation survives closing the app.

## Identifiers

| Data type | Collected | Purpose | Linked | Tracking |
|---|---|---|---|---|
| User ID | Yes | App Functionality | Yes | No |
| Device ID | Yes | **Third-Party Advertising** | Yes | **Yes** |

The Device ID is the advertising identifier, and it is the reason the app asks
for App Tracking Transparency at all. Refusing leaves it as zeroes and the
advert is requested non-personalised.

## Purchases

| Data type | Collected | Purpose | Linked | Tracking |
|---|---|---|---|---|
| Purchase History | Yes | App Functionality | Yes | No |

## Usage Data

| Data type | Collected | Purpose | Linked | Tracking |
|---|---|---|---|---|
| Product Interaction | Yes | App Functionality | Yes | No |
| Advertising Data | No | | | |
| Other Usage Data | No | | | |

Product Interaction is which Giftboxes were opened and whose profile was
looked at. Not analytics: both are shown back to the person inside the app,
which is the entire reason they are recorded.

## Other Data

| Data type | Collected | Purpose | Linked | Tracking |
|---|---|---|---|---|
| Other Data Types | Yes | App Functionality | Yes | No |

Date of birth and the one-time gender answer. Neither is one of Apple's named
types. The birth date exists only to keep the app to the audience it is rated
for; the gender only to run the map and Discover filters.

## Everything answered No

Health & Fitness · Financial Info (other than purchases) · Contacts ·
Browsing History · Search History · Sensitive Info · Diagnostics ·
Surroundings · Body Data.

**Diagnostics is a real no**: there is no crash reporter and no analytics SDK
in this app. Firebase is present for push notifications only.

**Sensitive Info is also a no.** Apple's definition covers racial or ethnic
data, sexual orientation, pregnancy, disability, religious or philosophical
beliefs, trade union membership, political opinion, genetic and biometric
data. A gender answer used for a filter is none of those.

## The tracking question at the end

The form asks separately whether the app uses data for tracking. **Yes** — the
advertising identifier and coarse location, for the rewarded advert, and only
after App Tracking Transparency has been granted.

Answering no here while the manifest declares `NSPrivacyTracking` true would
be the two halves disagreeing.
