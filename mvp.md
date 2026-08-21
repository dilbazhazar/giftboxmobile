# Giftbox — Complete Product & Engineering Specification

> **Status:** Authoritative MVP specification  
> **Client:** Flutter  
> **Backend:** ASP.NET Core 10 LTS  
> **Realtime:** SignalR over WebSockets  
> **Database:** PostgreSQL + PostGIS  
> **Cache / transient realtime state:** Redis  
> **Storage:** S3-compatible object storage  
>
> This document is the source of truth for Claude Code. If an older instruction conflicts with this document, this document wins.

---

# 1. Product Vision

Giftbox is a location-based social application.

The application opens directly on a map. Users physically leave a digital Giftbox at their **current real-world location**. Other users can discover and open nearby Giftboxes according to their access radius.

A Giftbox:

- is created at the user's current location
- cannot have its location manually changed
- cannot be moved after publication
- exists for 24 hours
- contains user-selected media
- may contain an optional message/caption
- is represented on the map by an avatar/icon
- can be opened by eligible nearby users
- records who viewed/opened it
- can receive interactions
- can be reported
- can lead to a profile visit, friend request, or message

The core product loop is:

```text
Open app
   ↓
See map
   ↓
Discover nearby Giftbox
   ↓
Move toward it
   ↓
Open Giftbox
   ↓
See content
   ↓
Interact with creator
   ↓
Add friend / message
   ↓
Create your own Giftbox
   ↓
Another person discovers it
```

The product should feel like:

> "There might be something waiting for you nearby."

It should NOT feel like another generic social media feed.

---

# 2. Absolute Product Rules

These rules are non-negotiable.

## 2.1 Giftbox location cannot be changed

A Giftbox is always placed at the creator's **current location at the moment of publication**.

There must be:

- no location picker
- no draggable map pin
- no address search
- no manual latitude/longitude entry
- no "change location" button
- no post-publication location editing

Do not implement:

```text
PUT /giftboxes/{id}/location
PATCH /giftboxes/{id}/location
```

for normal users.

If the user wants to leave another Giftbox somewhere else, they physically go there and create a new Giftbox.

The backend is authoritative.

---

## 2.2 There is NO Giftbox type/category system

Do not implement "Giftbox Türü".

There are no:

- romantic
- funny
- memory
- celebration
- challenge
- secret
- message
- food
- music
- etc.

categories in MVP.

Do not create a `GiftboxType` enum.

Do not create a `GiftboxCategory` table.

Do not show category chips during creation.

A Giftbox is simply:

```text
media
+ optional caption/message
+ immutable location
+ access radius
+ expiration
+ icon/avatar
```

---

## 2.3 Giftbox icons are avatar-style visual identities

The map marker is an **avatar/icon**, not a content category.

There will be:

### Free basic icon

Every free user gets a standard basic Giftbox icon.

### Optional male/female variants

The product may offer:

- male avatar/icon
- female avatar/icon

These are visual profile choices.

Do NOT automatically infer gender.

If the user does not choose a gender-specific icon, use the basic icon.

### Premium icons

Premium users can access special Giftbox avatar/icon assets.

**The product owner will define these Premium icons.**

Claude must NOT invent the final Premium icon set.

The architecture must support server-configured icons.

Example conceptual entity:

```text
GiftboxIcon
----------------
id
name
assetUrl
genderScope
isPremium
isActive
sortOrder
```

Possible `genderScope`:

```text
None
Male
Female
```

The icon system must be configurable without requiring a Flutter release for every new Premium icon.

---

# 3. Technology Stack

## Mobile

Use:

- Flutter
- Dart
- Riverpod
- GoRouter
- Dio
- SignalR Flutter client
- Firebase Cloud Messaging
- secure storage
- maintained location package
- maintained map SDK

Do not introduce multiple competing state-management libraries.

Do not use:

- GetX
- BLoC
- Redux
- Provider

alongside Riverpod.

---

## Backend

Use:

- .NET 10 LTS
- ASP.NET Core Web API
- ASP.NET Core SignalR
- Entity Framework Core
- PostgreSQL
- PostGIS
- Redis
- FluentValidation
- JWT authentication
- refresh-token rotation
- Serilog
- OpenTelemetry
- Swagger/OpenAPI
- BackgroundService / hosted workers

---

## Realtime

Use:

```text
ASP.NET Core SignalR
+
WebSockets
```

Do not build a custom raw WebSocket protocol.

Do not use Socket.IO.

SignalR is the realtime transport/application layer.

---

# 4. High-Level Architecture

```text
                    Flutter App
                         |
             +-----------+-----------+
             |                       |
            REST                  SignalR
             |                       |
             +-----------+-----------+
                         |
                  ASP.NET Core 10
                         |
        +----------------+----------------+
        |                |                |
   PostgreSQL          Redis          Object Storage
    + PostGIS                         S3 / R2 / etc.
        |
     Business
      Data
```

The MVP must be a **modular monolith**.

Do not start with microservices.

---

# 5. Why Modular Monolith

Do NOT initially create:

```text
Auth Service
Chat Service
Giftbox Service
Profile Service
Media Service
Notification Service
```

Start with:

```text
One ASP.NET Core application
+
PostgreSQL/PostGIS
+
Redis
+
Object Storage
```

Separate functionality internally into modules.

Services can be split later if real traffic, team size, or operational requirements justify it.

---

# 6. Database

Use:

**PostgreSQL + PostGIS**

PostGIS is mandatory because location/radius discovery is core functionality.

Store Giftbox location as:

```text
geography(Point, 4326)
```

Use spatial indexes.

Nearby queries must be performed by the database.

Use:

```sql
ST_DWithin(...)
```

for radius checks.

Do NOT:

1. download thousands of Giftboxes
2. calculate distances in Flutter
3. trust the result

The backend/database determines whether a Giftbox is accessible.

---

# 7. Giftbox Model

Recommended:

```text
giftboxes
-------------------------
id
creator_user_id
icon_id
media_asset_id
caption
location
radius_meters
created_at
expires_at
status
```

Do NOT include:

```text
giftbox_type
giftbox_category
```

The location is immutable.

---

# 8. Giftbox Creation

Creation flow:

```text
Tap +
 ↓
Select/take image
 ↓
Optional caption/message
 ↓
Show current location
 ↓
Show access radius
 ↓
Publish
```

The screen must clearly communicate:

> "Giftbox bulunduğun mevcut konuma bırakılacak. Konum değiştirilemez."

There must be no map pin editing.

---

# 9. Current Location

The app may obtain location using the device location APIs.

The server receives the location context and creates the Giftbox.

The server must not blindly trust arbitrary coordinates.

For stronger anti-spoofing in later versions, consider:

- device integrity
- platform attestation
- location authenticity signals
- impossible movement detection

The MVP must at minimum ensure the user cannot edit a Giftbox location after creation.

---

# 10. Giftbox Lifetime

Every Giftbox lives for:

```text
24 hours
```

The backend calculates:

```text
expires_at = created_at + 24 hours
```

The client cannot choose an arbitrary expiration.

Expired Giftboxes:

- disappear from active map results
- cannot be opened
- cannot be newly interacted with
- remain available to the creator for permitted analytics/history

Use both:

1. query-time expiration checks
2. background expiration worker

Never rely only on a scheduled worker.

Active queries must include:

```text
expires_at > NOW()
```

---

# 11. Giftbox Radius

Free users:

```text
1 km
```

Premium users:

```text
30 km
```

The radius is an **access entitlement**, not a Giftbox type.

The server determines:

```text
effectiveRadius =
    Premium ? 30000 meters : 1000 meters
```

Do not trust:

```text
radius
isPremium
canOpen
```

sent by Flutter.

The server must enforce the actual entitlement.

---

# 12. Radius Visualization

The map should visually show the relevant radius.

Free:

```text
          Giftbox
             ●
        ╭─────────╮
      ╱             ╲
     │      1 KM     │
      ╲             ╱
        ╰─────────╯
```

Premium:

```text
             Giftbox
                ●
       ╭────────────────╮
     ╱                    ╲
    │        30 KM         │
     ╲                    ╱
       ╰────────────────╯
```

The radius must be visually elegant and subtle.

Do not use neon circles.

---

# 13. Giftbox Opening

Endpoint:

```http
POST /api/v1/giftboxes/{id}/open
```

Server validation order:

1. authenticate user
2. load Giftbox
3. check status
4. check expiration
5. check creator status
6. check blocks/restrictions
7. determine user's subscription
8. determine effective radius
9. validate current location context
10. perform PostGIS distance check
11. record view
12. return content
13. emit relevant events

The client must never decide whether opening is allowed.

---

# 14. Privacy and Location Security

Exact user locations are sensitive.

Never expose:

- another user's live location
- unnecessary exact Giftbox coordinates
- location history
- internal location metadata

The API should return only what the client actually needs.

If map rendering requires a public coordinate, consider controlled coordinate obfuscation while retaining the true coordinate internally for authorization.

The true Giftbox coordinate is server-side authoritative data.

---

# 15. Giftbox Views

When a user successfully opens a Giftbox:

```text
giftbox_views
----------------
id
giftbox_id
viewer_user_id
opened_at
```

Use:

```text
UNIQUE(giftbox_id, viewer_user_id)
```

to prevent refreshes from creating fake unique viewers.

Creator analytics should show:

```text
Views
Unique viewers
Interactions
Friend requests
Messages started
```

---

# 16. Giftbox Interactions

Track meaningful actions:

```text
Like
ProfileOpened
FriendRequest
MessageStarted
Report
```

Model:

```text
giftbox_interactions
----------------------
id
giftbox_id
user_id
type
created_at
metadata
```

Do not track every tiny UI tap.

---

# 17. Profiles

Profile includes:

- avatar
- username
- display name
- bio
- friend code
- posts
- friends count
- Giftbox count
- Premium status/badge if applicable
- selected Giftbox icon/avatar where appropriate

Never expose:

- email
- phone
- access tokens
- internal IDs
- exact location
- moderation information

---

# 18. Friend System

Support:

```text
send request
accept
reject
cancel
remove
block
```

States:

```text
None
PendingOutgoing
PendingIncoming
Friends
Blocked
```

Friendships must have proper uniqueness constraints.

Accepted friendship should be represented symmetrically at the domain level without allowing duplicate A↔B relationships.

---

# 19. Friend Code

Every user gets a public friend code.

Example:

```text
HAZAR-8K4P
```

Requirements:

- unique
- case-normalized
- easy to type
- not simply the database integer ID
- safe to expose publicly

Support:

```text
enter code
scan QR
```

---

# 20. Giftbox Interaction Buttons

When a Giftbox is opened, the creator identity and actions should be visible.

Possible actions:

```text
Avatar / Profile
Add Friend
Message
Like
Report
```

If already friends:

```text
Friends
Message
```

If blocked:

do not expose actions that violate the block relationship.

---

# 21. Posts

Users can publish persistent profile posts.

MVP:

- image
- caption
- like
- comment
- delete
- report

Posts are NOT Giftboxes.

Difference:

```text
Giftbox:
location-bound
24-hour
discovery-based

Post:
profile-bound
persistent
social-feed/profile content
```

Do not mix the two models.

---

# 22. Messages

Use SignalR.

Architecture:

```text
Flutter
  ↓
SignalR Hub
  ↓
Application Service
  ↓
PostgreSQL
```

Redis handles transient/distributed state where necessary.

PostgreSQL is the permanent source of truth.

---

# 23. Conversations

MVP supports:

```text
1-to-1 direct messaging
```

Future:

- group chat
- Giftbox-linked chat
- event chat

Do not implement group chat in MVP.

---

# 24. Message Model

Recommended:

```text
messages
-------------------------
id
conversation_id
sender_user_id
client_message_id
type
text
reply_to_message_id
created_at
edited_at
deleted_at
delivered_at
read_at
```

`client_message_id` is mandatory for idempotency.

---

# 25. Message Types

MVP:

```text
Text
Image
System
```

Future:

```text
Video
Audio
File
Location
Giftbox
```

---

# 26. Message States

Use timestamps:

```text
sent_at
delivered_at
read_at
```

rather than only booleans.

The UI can translate them into:

```text
Sent
Delivered
Read
```

---

# 27. Message Replies

Support reply-to-message.

Model:

```text
reply_to_message_id
```

Flutter UI should show:

```text
┌─────────────────────────┐
│ Replying to: ...        │
└─────────────────────────┘
```

Use a modern WhatsApp-like interaction pattern without copying WhatsApp branding or proprietary UI assets.

---

# 28. Typing Indicators

Typing is transient.

SignalR events:

```text
typing:start
typing:stop
```

Do not persist typing events in PostgreSQL.

Redis may hold short-lived typing state for multi-instance deployments.

---

# 29. Presence

Support:

```text
Online
Offline
Last seen
```

Presence should use Redis/transient state.

Do not write a database row for every connection/disconnection.

Persist only meaningful last-seen information.

---

# 30. SignalR Hub

Suggested:

```text
/hubs/chat
```

Client methods:

```text
SendMessage
StartTyping
StopTyping
MarkConversationRead
JoinConversation
LeaveConversation
```

Server events:

```text
message:created
message:delivered
message:read
typing:started
typing:stopped
presence:changed
friend:request
friend:accepted
notification:new
```

Keep event contracts stable and versionable.

---

# 31. Realtime Reconnection

The mobile app must support:

- automatic reconnect
- exponential backoff
- connection state
- failed-send retry
- duplicate prevention
- synchronization after reconnect

Flow:

```text
Disconnected
 ↓
Connecting
 ↓
Connected
```

After reconnect:

1. retrieve last known cursor
2. synchronize missed messages/events
3. reconcile local state
4. restore subscription to conversations

Never assume a mobile WebSocket stays connected permanently.

---

# 32. Push Notifications

Use:

```text
Firebase Cloud Messaging
```

for Android and iOS push delivery through the appropriate platform configuration.

Push events:

```text
new message
friend request
friend request accepted
Giftbox opened
Giftbox interaction
Giftbox expiration reminder
```

Do not send push notifications for typing.

Respect user notification settings.

---

# 33. Authentication

Support architecture for:

- email/password
- Google
- Apple
- phone OTP if required

JWT:

```text
short-lived access token
+
rotating refresh token
```

Store tokens securely on device.

Use:

- Android Keystore-backed secure storage
- iOS Keychain-backed secure storage

Never store tokens in plain SharedPreferences.

---

# 34. REST API Structure

Use:

```text
/api/v1/auth
/api/v1/users
/api/v1/profiles
/api/v1/friends
/api/v1/giftboxes
/api/v1/map
/api/v1/posts
/api/v1/conversations
/api/v1/messages
/api/v1/notifications
/api/v1/reports
/api/v1/media
/api/v1/subscriptions
/api/v1/icons
```

Do not create random endpoint structures.

---

# 35. Media Upload

Do not upload large media through the API server.

Use:

```text
Flutter
 ↓
Request signed upload URL
 ↓
ASP.NET Core
 ↓
Signed URL
 ↓
Object Storage
 ↓
Flutter direct upload
 ↓
Confirm media
 ↓
Create Giftbox/Post
```

Use:

- Cloudflare R2
- AWS S3
- or another S3-compatible provider

Media does not belong in PostgreSQL.

---

# 36. Icon API

Icons should be configurable.

Example:

```http
GET /api/v1/icons/giftbox
```

Response:

```json
[
  {
    "id": "basic",
    "name": "Basic",
    "assetUrl": "...",
    "isPremium": false,
    "genderScope": "None"
  },
  {
    "id": "female-basic",
    "name": "Female",
    "assetUrl": "...",
    "isPremium": false,
    "genderScope": "Female"
  }
]
```

Premium icons are controlled by the product owner.

Do not hard-code Premium icon names/assets into the Flutter app.

---

# 37. Premium

Premium changes entitlement, not Giftbox type.

Free:

```text
1 km access radius
basic icon
optional free gender-specific icon
basic analytics
```

Premium:

```text
30 km access radius
Premium Giftbox avatar/icon selection
advanced analytics
Premium badge
future premium features
```

The exact Premium icon set is controlled by the product owner.

---

# 38. Subscription Security

The server verifies subscription state.

Never accept:

```json
{
  "isPremium": true
}
```

from the mobile app as authority.

Use:

```text
ISubscriptionService
```

to centralize entitlement checks.

Support:

- App Store
- Google Play

architecture.

---

# 39. Moderation

MVP requires:

- report Giftbox
- report user
- block user
- hide/remove Giftbox
- suspend user
- ban user
- audit moderation actions

Giftbox states:

```text
Active
Expired
Hidden
Removed
```

User states:

```text
Active
Restricted
Suspended
Banned
```

---

# 40. Reporting

Report model:

```text
reports
----------------
id
reporter_user_id
target_type
target_id
reason
description
status
created_at
resolved_at
```

Rate-limit reporting.

Do not allow unlimited report spam.

---

# 41. Background Jobs

Required workers:

```text
ExpireGiftboxes
CleanupTemporaryMedia
ProcessNotifications
RetryFailedNotifications
CleanupPresence
AggregateAnalytics
```

Workers must be idempotent.

---

# 42. Rate Limiting

Rate-limit:

```text
login
register
refresh
friend requests
Giftbox creation
Giftbox opening
messages
reports
upload URL generation
```

Prevent:

- Giftbox spam
- friend-request spam
- report spam
- message spam
- API abuse

---

# 43. Flutter Architecture

Recommended:

```text
lib/
  core/
    auth/
    networking/
    realtime/
    routing/
    theme/
    storage/
    errors/
    localization/

  features/
    map/
    giftbox/
    discover/
    messages/
    profile/
    friends/
    notifications/
    posts/
    subscriptions/
```

Feature structure:

```text
data/
domain/
presentation/
```

Widgets must not directly perform API calls.

---

# 44. Flutter State Management

Use Riverpod.

Examples:

```text
authProvider
currentUserProvider
mapGiftboxesProvider
giftboxProvider
conversationProvider
messageListProvider
presenceProvider
notificationProvider
subscriptionProvider
giftboxIconsProvider
```

Keep providers focused.

Avoid one massive global provider.

---

# 45. Main Navigation

Five main areas:

```text
Map
Discover
Create Giftbox
Messages
Profile
```

The app launches directly into:

```text
MAP
```

The Create button should be visually prominent.

---

# 46. Map UX

The map is the core product.

It should show:

- current user location
- nearby Giftbox markers
- approximate distance
- accessibility state
- expiration state
- Premium indicator where relevant
- radius visualization where relevant

Do not overload the map with a conventional social feed.

---

# 47. Giftbox Marker UX

Markers should be avatar-like.

Free:

```text
Basic Giftbox Avatar
```

Optional:

```text
Male Giftbox Avatar
Female Giftbox Avatar
```

Premium:

```text
Product-owner-defined Premium Giftbox Avatar
```

Do not use category symbols.

Do not use emoji as the final production icon unless explicitly chosen by the product owner.

---

# 48. Giftbox Open Screen

Suggested structure:

```text
Creator avatar
Creator name

          Media

Caption / message

[ Add Friend ] [ Message ]

[ Like ] [ Report ]
```

The opening animation should be short.

Target:

```text
< 1 second
```

Do not force a long animation before revealing the content.

---

# 49. Giftbox Creation Screen

Required:

```text
← Giftbox Oluştur

Media
┌────────────────────┐
│                    │
│        +           │
│                    │
└────────────────────┘

Mesaj (Opsiyonel)
┌────────────────────┐
│ Bir şeyler yaz...  │
└────────────────────┘

📍 Mevcut konum

Giftbox bulunduğun mevcut
konuma bırakılacak.
Konum değiştirilemez.

Erişim alanı

1 KM — Free
30 KM — Premium

[ GIFTBOX BIRAK ]
```

There must be NO:

```text
Giftbox Türü
Kategori
Konum Seç
Haritada Pin Taşı
```

---

# 50. UI Design Direction

The old blue/purple/pink-heavy direction is discarded.

Do not use blue as a primary brand color.

Do not use:

- electric blue
- cyan
- purple neon
- pink-blue gradients
- cyberpunk gradients
- excessive glow

The new design language is:

```text
minimal
warm
premium
modern
social
mysterious
clean
```

Brand direction:

```text
charcoal
off-white
burgundy
warm red
neutral gray
```

---

# 51. Color Tokens

## Light Theme

Primary action/button:

```text
#8F2C2C
```

This is the required Light Theme button color.

Suggested tokens:

```text
Background:  #F8F8F6
Surface:     #FFFFFF
Surface2:    #F1F1EF
Primary:     #8F2C2C
PrimaryDark: #6F2020
Text:        #171717
MutedText:   #6F6F73
Border:      #E5E5E2
Success:     #3F7D58
Error:       #B42318
```

Do not use #8F2C2C for every element.

It is the primary action color.

---

## Dark Theme

Suggested:

```text
Background:  #0D0D0F
Surface:     #171719
Surface2:    #202023
Primary:     #FF5757
PrimaryDark: #8F2C2C
Text:        #FFFFFF
MutedText:   #A5A5AA
Border:      #2A2A2E
Success:     #6FAF83
Error:       #FF6B6B
```

The dark theme uses warm red/burgundy accents against neutral near-black surfaces.

---

# 52. Theme Architecture

Create centralized theme tokens.

Example:

```dart
class AppColors {
  static const lightPrimary = Color(0xFF8F2C2C);
  static const darkPrimary = Color(0xFFFF5757);
}
```

Do NOT scatter raw color codes across widgets.

Create:

```text
AppColors
AppTypography
AppTheme
```

Both themes must be designed from the beginning.

---

# 53. Typography

Use a clean modern sans-serif.

Priorities:

- excellent Turkish character support
- readable small text
- strong number readability on map
- clear chat timestamps
- modern headings

Avoid overly decorative fonts.

---

# 54. UI Principles

Use:

- generous whitespace
- rounded cards
- subtle borders
- restrained shadows
- high contrast
- minimal animation
- clear hierarchy
- consistent iconography

Avoid:

- overcrowding
- giant gradients
- excessive glassmorphism
- unnecessary cards
- too many badges
- excessive red

The red accent should guide attention, not dominate every screen.

---

# 55. Discover Screen

Discover is secondary to the map.

Possible sections:

```text
Nearby Giftboxes
Expiring Soon
Popular Nearby
```

Do not turn Discover into a generic infinite global feed in MVP.

Local discovery is the unique product differentiator.

---

# 56. Profile

Profile should contain:

```text
Avatar
Username
Display name
Bio
Friend code
Friends
Posts
Giftboxes
```

Actions:

```text
Add Friend
Message
Share Profile
Block
Report
```

The creator's Giftbox avatar can be visible consistently across the product.

---

# 57. Chat UI

Use familiar modern messaging interaction patterns:

- message bubbles
- timestamps
- sent/delivered/read indicators
- typing indicator
- reply preview
- swipe to reply
- long press
- unread divider
- image preview
- message composer
- attachment button

The user requested a WhatsApp-like experience.

Implement the interaction quality and expected functionality, but do NOT copy WhatsApp:

- branding
- logos
- proprietary assets
- exact visual identity
- pixel-for-pixel layout

Giftbox must have its own red/neutral visual identity.

---

# 58. Notifications

Examples:

```text
Yeni mesajın var
Birisi arkadaşlık isteği gönderdi
Giftbox'ın açıldı
Giftbox'ına etkileşim geldi
Giftbox'ın yakında kaybolacak
```

Respect notification preferences.

---

# 59. Localization

MVP languages:

```text
Turkish
English
```

Do not hard-code user-facing text inside widgets.

Use Flutter localization.

Backend errors should use stable error codes.

---

# 60. API Error Format

Use a consistent Problem Details structure.

Example:

```json
{
  "type": "https://api.giftbox.app/errors/giftbox-out-of-range",
  "title": "Giftbox out of range",
  "status": 403,
  "code": "GIFTBOX_OUT_OF_RANGE",
  "detail": "You are outside the allowed opening radius.",
  "traceId": "..."
}
```

Flutter maps error codes to localized messages.

---

# 61. Security

Mandatory:

- HTTPS
- JWT validation
- refresh-token rotation
- secure token storage
- CORS
- secure headers
- input validation
- file validation
- authorization
- rate limiting
- audit logging

Never trust from Flutter:

```text
userId
creatorId
role
isPremium
radius
canOpen
exact entitlement
Giftbox ownership
```

---

# 62. Observability

Use:

- Serilog
- OpenTelemetry
- metrics
- traces
- structured logs

Monitor:

```text
API latency
SignalR connections
SignalR errors
message latency
Giftbox open failures
PostGIS query latency
DB pool
Redis latency
push failures
media failures
```

Do not log:

- access tokens
- refresh tokens
- passwords
- unnecessary message bodies
- unnecessary precise locations

---

# 63. Project Structure — Backend

```text
src/
  Giftbox.Api/
  Giftbox.Application/
  Giftbox.Domain/
  Giftbox.Infrastructure/
  Giftbox.Contracts/

tests/
  Giftbox.UnitTests/
  Giftbox.IntegrationTests/
```

Domain:

- entities
- value objects
- domain rules

Application:

- commands
- queries
- use cases
- DTOs
- interfaces

Infrastructure:

- EF Core
- PostgreSQL
- PostGIS
- Redis
- storage
- notifications
- external services

API:

- controllers
- SignalR hubs
- auth
- middleware

Controllers must not contain business logic.

---

# 64. Database Tables

Core:

```text
users
profiles
refresh_tokens
friendships
blocks
giftboxes
giftbox_icons
giftbox_views
giftbox_interactions
posts
post_media
post_likes
post_comments
conversations
conversation_members
messages
message_reactions
notifications
device_tokens
reports
subscriptions
media_assets
audit_logs
```

Do NOT create:

```text
giftbox_types
giftbox_categories
```

for MVP.

---

# 65. Important Database Constraints

Examples:

```text
users.username UNIQUE
users.friend_code UNIQUE
giftbox_views(giftbox_id, viewer_user_id) UNIQUE
friendship relationship UNIQUE
message client_message idempotency constraint
```

Indexes:

```text
giftboxes.location GIST
giftboxes.expires_at
giftboxes.status
messages.conversation_id + created_at
conversation_members.user_id
notifications.user_id + created_at
```

---

# 66. Pagination

Use pagination everywhere lists can grow.

Prefer cursor pagination.

Default:

```text
20
```

Maximum:

```text
100
```

For messages, prefer cursor-based pagination.

Do not load entire conversations.

---

# 67. API Map Query

Example:

```http
GET /api/v1/map/giftboxes
```

Inputs:

```text
latitude
longitude
zoom
cursor
```

Backend:

1. authenticate
2. determine entitlement
3. determine radius
4. validate location
5. PostGIS query
6. exclude expired
7. exclude hidden/removed
8. apply block/privacy rules
9. return only necessary fields

Never return every Giftbox in a city.

---

# 68. Giftbox Open Authorization

The opening rule is:

```text
Giftbox active
AND
not expired
AND
viewer allowed
AND
creator allowed
AND
viewer within effective radius
```

The effective radius is server-derived.

Example:

```text
Free    → 1000m
Premium → 30000m
```

---

# 69. Subscription Architecture

Use:

```text
ISubscriptionService
```

The application layer should ask:

```text
HasEntitlement(userId, PremiumGiftboxIcons)
HasEntitlement(userId, Radius30Km)
```

Do not scatter:

```text
if (user.IsPremium)
```

throughout the application.

Centralize entitlements.

---

# 70. Analytics

Track:

```text
app_opened
map_loaded
giftbox_created
giftbox_seen
giftbox_opened
giftbox_liked
giftbox_profile_opened
friend_request_sent
friend_request_accepted
message_sent
conversation_opened
subscription_started
subscription_cancelled
report_created
```

Avoid collecting unnecessary personal data.

---

# 71. Testing

## Unit

Test:

- radius entitlement
- Giftbox expiration
- immutable location
- icon entitlement
- friendship state
- Premium state
- message validation

## Integration

Test:

- PostgreSQL
- PostGIS
- SignalR
- Redis
- authorization
- media upload
- Giftbox opening

## Flutter

Test:

- map
- Giftbox creation
- location immutability UX
- Giftbox open
- chat
- reconnect
- profile
- Premium state
- theme switching

---

# 72. Docker

Local Docker Compose:

```text
postgres
redis
```

Optionally:

```text
minio
```

for local object storage.

Backend should have a documented startup process.

---

# 73. Environment Separation

Support:

```text
Development
Staging
Production
```

Never use production resources locally.

Never commit:

- JWT signing keys
- database passwords
- storage secrets
- Firebase secrets

---

# 74. Background Jobs

Workers:

```text
ExpireGiftboxes
CleanupTemporaryMedia
ProcessNotifications
RetryFailedNotifications
CleanupPresence
AggregateAnalytics
```

Every worker must be safe to run more than once.

---

# 75. Performance Priorities

Optimize in this order:

1. PostGIS map query
2. Giftbox opening authorization
3. SignalR message latency
4. database indexes
5. media delivery
6. push notification reliability

Do not prematurely optimize ordinary CRUD endpoints.

---

# 76. Marketing Direction

Do not market Giftbox as:

> "Another social media app."

Primary positioning:

> **"Leave a surprise for someone nearby."**

Alternative:

> **"There might be a Giftbox waiting for you nearby."**

Best social-video format:

```text
Person opens map
 ↓
Sees Giftbox
 ↓
Walks toward it
 ↓
Giftbox animation
 ↓
Unexpected photo/message
 ↓
Reaction
 ↓
Friend/message
```

This is naturally suitable for:

- TikTok
- Instagram Reels
- YouTube Shorts

---

# 77. Launch Strategy

Do not launch everywhere immediately.

Start in one dense geographic market.

Seed the map with legitimate initial content so new users do not see an empty map.

The first-session goal:

```text
Open app
 ↓
See nearby Giftbox
 ↓
Understand the concept within seconds
 ↓
Open it
 ↓
Want to create one
```

---

# 78. Viral Loop

The intended growth loop:

```text
Discover
 ↓
Open
 ↓
React
 ↓
Profile
 ↓
Friend / Message
 ↓
Create Giftbox
 ↓
New user discovers
```

The map is the acquisition and retention mechanism.

---

# 79. Monetization

Primary:

1. Premium subscription
2. Sponsored Giftboxes
3. Brand campaigns
4. Promoted Giftboxes

Do not overload the first version with ads.

The map should remain clean.

---

# 80. Future Features — Architecture Ready, NOT MVP

Do not implement now, but do not block:

## Giftbox Chains

```text
A creates
 ↓
B opens
 ↓
B creates next
```

## Challenges

Location-based discovery challenges.

## Brand Campaigns

Sponsored Giftboxes with:

- coupon
- reward
- discount
- campaign analytics

## Events

Temporary areas for:

- concerts
- festivals
- universities
- malls
- city events

## Scheduled Giftboxes

Create now, reveal later.

## Group Chat

Later.

## Voice/Video

Later.

---

# 81. Explicitly Out of MVP

Do NOT build:

- manual Giftbox location selection
- Giftbox location editing
- Giftbox categories
- Giftbox types
- group chat
- live location sharing
- voice calls
- video calls
- livestreaming
- reels feed
- crypto/token system
- marketplace
- complex AI recommendations
- complex gamification
- microservices

---

# 82. Claude Code Rules

When modifying the project:

1. Read existing code before changing it.
2. Do not rewrite working architecture without reason.
3. Make small changes.
4. Add tests for critical business rules.
5. Do not add unnecessary packages.
6. Never commit secrets.
7. Never expose exact private locations unnecessarily.
8. Never bypass backend authorization.
9. Never trust Premium state from Flutter.
10. Never trust radius from Flutter.
11. Never trust `canOpen` from Flutter.
12. Never put business logic inside widgets.
13. Never implement chat polling when SignalR is available.
14. Never store permanent messages only in Redis.
15. Never store media blobs in PostgreSQL.
16. Use migrations for schema changes.
17. Use UTC in backend/database.
18. Convert to local time only at presentation.
19. Use CancellationToken.
20. Validate uploads.
21. Paginate growing lists.
22. Use idempotency for message sending.
23. Preserve API contracts.
24. Keep location immutable.
25. Do not add Giftbox type/category concepts.
26. Do not invent Premium icon artwork; use configurable placeholders/assets until product-owner assets are supplied.
27. Centralize theme colors.
28. Never reintroduce blue/purple as primary brand colors without explicit product-owner approval.

---

# 83. First Implementation Order

## Phase 1 — Foundation

```text
Repository
Solution
Flutter app
ASP.NET Core
PostgreSQL/PostGIS
Redis
Docker Compose
EF Core
Migrations
JWT
Swagger
Health checks
Logging
OpenTelemetry
```

## Phase 2 — Authentication

```text
Register
Login
Refresh
Secure storage
Current user
```

## Phase 3 — Map

```text
Location permission
Map
PostGIS
Giftbox query
Markers
Radius visualization
```

## Phase 4 — Giftbox

```text
Media upload
Current location capture
Immutable location
Optional caption
Icon selection
1 km entitlement
30 km Premium entitlement
Publish
24-hour expiration
Open
Views
Interactions
```

## Phase 5 — Social

```text
Profile
Posts
Friend code
QR
Friend requests
Block
Report
```

## Phase 6 — Realtime

```text
SignalR
Conversations
Messages
Delivery
Read
Typing
Presence
Reply
Reconnect
```

## Phase 7 — Push

```text
FCM
APNs
Device tokens
Message notifications
Friend notifications
Giftbox notifications
```

## Phase 8 — Premium

```text
Store verification
Subscription state
Entitlements
Premium icons
30 km
Advanced analytics
```

## Phase 9 — Hardening

```text
Rate limits
Abuse prevention
Moderation
Metrics
Tracing
Integration tests
Performance tests
Security review
```

---

# 84. First Vertical Slice

Before building every feature, implement this complete flow:

```text
User A
 ↓
opens app
 ↓
gets current location
 ↓
creates Giftbox
 ↓
server creates it at current location
 ↓
location is immutable
 ↓
User B
 ↓
opens map
 ↓
sees Giftbox
 ↓
moves into allowed radius
 ↓
opens Giftbox
 ↓
GiftboxView created
 ↓
User A receives realtime event
 ↓
User A sees viewer
 ↓
User B opens creator profile
 ↓
User B can add friend / message
```

This validates the central product concept.

---

# 85. UI Prototype Requirements

Create separate screens, never a collage unless explicitly requested.

Required screens:

1. Map — Light
2. Map — Dark
3. Create Giftbox — Light
4. Create Giftbox — Dark
5. Giftbox Open — Light
6. Giftbox Open — Dark
7. Messages/Chat — Light
8. Messages/Chat — Dark
9. Profile — Light
10. Profile — Dark

The design must use the final color direction:

```text
Light primary button: #8F2C2C
Dark primary accent: #FF5757
```

No blue.

No purple/pink neon.

No Giftbox category selector.

No location picker.

Use avatar/icon-style Giftbox markers.

---

# 86. Final Product Definition

Giftbox is:

```text
A map-first social network
+
real-world current location
+
temporary 24-hour Giftboxes
+
1 km Free / 30 km Premium
+
avatar-based Giftbox identity
+
profiles
+
friends
+
realtime messaging
+
push notifications
```

A Giftbox is:

```text
Current location
+
Media
+
Optional message
+
Icon/avatar
+
Radius
+
24-hour lifetime
```

A Giftbox is NOT:

```text
A manually positioned post
A category
A type
A permanent post
A generic map pin
```

The visual identity is:

```text
OFF-WHITE
CHARCOAL
BURGUNDY
WARM RED
NEUTRAL GRAY
```

The Light Theme primary button color is:

```text
#8F2C2C
```

Premium Giftbox icons are **product-owner-controlled assets**.

Free users get a basic icon, with optional male/female icon variants.

The map remains the center of the product.
