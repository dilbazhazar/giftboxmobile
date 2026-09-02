// English — the default for everyone the browser does not identify as a
// Turkish reader. The legal documents here are translations of the Turkish
// originals and say the same things; where the two could ever diverge, the
// governing-law clause says which court reads which.

export const en = {
  code: 'en',
  name: 'English',

  meta: {
    title: 'GiftBox — Drop Your Photos',
    description:
      'Drop photos where you stand, open GiftBoxes from other cities. A location-based social discovery app.',
  },

  nav: {
    features: 'Features',
    how: 'How It Works',
    privacy: 'Privacy',
    terms: 'Terms of Use',
    kvkk: 'KVKK',
    support: 'Support',
  },

  hero: {
    badge: 'Location-based social discovery',
    title: 'Leave your city a gift',
    sub: 'Drop your photos as a GiftBox right where you stand. People passing nearby open it — and you discover boxes from cities far away.',
    soon: 'Coming soon',
    appStore: 'Download on the App Store',
    playStore: 'Get it on Google Play',
  },

  features: {
    title: 'What is inside',
    items: [
      {
        icon: 'map',
        title: 'Drop it on the map',
        body: 'Leave a photo at the spot you are standing on. A GiftBox lives for 24 hours and only people nearby can open it.',
      },
      {
        icon: 'discover',
        title: 'Discover far away',
        body: 'Open random GiftBoxes from cities the map cannot reach — each opening costs a few GiftCoins.',
      },
      {
        icon: 'chat',
        title: 'Meet and message',
        body: 'Send a friend request to whoever left the box you opened; if they accept, start chatting.',
      },
      {
        icon: 'coin',
        title: 'GiftCoins every day',
        body: 'Collect GiftCoins on a 7-day streak. Miss a day and the run resets — day seven pays the most.',
      },
      {
        icon: 'premium',
        title: 'Premium',
        body: 'A 30 km opening radius, double daily rewards, a profile badge and who viewed your profile.',
      },
      {
        icon: 'shield',
        title: 'You stay in control',
        body: 'Every piece of content can be reported, every user can be blocked. Delete your account any time, in the app.',
      },
    ],
  },

  how: {
    title: 'How it works',
    steps: [
      {
        title: 'Shoot and drop',
        body: 'Take a photo or pick one, and drop it where you stand.',
      },
      {
        title: 'Someone finds it',
        body: 'A passer-by sees your box on the map and opens it.',
      },
      {
        title: 'Connect',
        body: 'Liked what you found? Send a friend request and start talking.',
      },
    ],
  },

  footer: {
    tagline: 'Drop your photos.',
    legal: 'Legal',
    contact: 'Contact',
    rights: 'All rights reserved.',
  },

  legal: {
    updated: 'Last updated',
    tocTitle: 'On this page',
  },

  notFound: {
    title: 'Page not found',
    body: 'The page you are looking for may have moved, or never existed.',
    home: 'Back to home',
  },

  support: {
    title: 'Support',
    intro:
      'Something broken, something to report, or help needed with your account? This is the right place.',
    contactTitle: 'Write to us',
    contactBody:
      'For everything, the first address is the email below. We usually reply within 48 hours.',
    faqTitle: 'Frequently asked',
    faq: [
      {
        q: 'How do I delete my account?',
        a: 'In the app: Settings → Account → Delete Account. Deletion permanently removes your profile, content and sessions. If you cannot access the app, email support from the address on your account.',
      },
      {
        q: 'How do I cancel my subscription?',
        a: 'Subscriptions are tied to your Apple account and managed in the App Store: Settings → Apple ID → Subscriptions on your iPhone. The Manage My Subscription page in the app takes you straight there. Access continues until the end of the paid period.',
      },
      {
        q: 'My purchased GiftCoins are not showing.',
        a: 'Close and reopen the app first. If they are still missing, use "Restore purchases" on the GiftCoin screen. If that does not help, write to us with the purchase date — we can find it from the Apple transaction record.',
      },
      {
        q: 'How do I report content or a user?',
        a: 'Every GiftBox, post, message and profile has a report button. Reports are reviewed by our team, and content that crosses the reporting threshold is taken down automatically.',
      },
      {
        q: 'I picked the wrong gender at sign-up.',
        a: 'The gender choice is made once per account and cannot be changed in the app. If you picked wrongly by mistake, write to support; we correct it after verification.',
      },
    ],
    copyrightTitle: 'Copyright notices',
    copyrightBody:
      'If you believe a work of yours is being shared on GiftBox without permission — you do not need to be a user — send a notice to the address below containing: (1) a description of the work and a statement that it is yours, (2) where the infringing content appears in the app, or a screenshot, (3) your contact details, (4) a good-faith statement that the notice is accurate. We will review it, tell you the outcome, take down content on valid notices, and close the accounts of repeat infringers.',
  },

  invite: {
    title: 'Someone is inviting you to GiftBox',
    body: 'This code opens one person\'s profile. If the app is on your phone it opens there; if not, you will need it first.',
    codeLabel: 'Friend code',
    open: 'Open in the app',
    getIt: 'If the app is not installed:',
    notInstalled: 'If nothing happened, the app is not installed:',
  },

  kvkk: {
    title: 'Personal Data Protection Notice',
    intro:
      'This notice is given under article 10 of the Turkish Personal Data Protection Law (KVKK) and explains how your personal data is processed when you use GiftBox. It informs you; the agreement you accept in order to use the service is the Terms of Use, separately.',
    sections: [
      {
        h: '1. Who the controller is',
        ps: [
          'The data controller is {company} ({location}), which operates the GiftBox mobile app. For anything in this notice: {legalEmail}',
        ],
      },
      {
        h: '2. What is processed',
        ps: [
          'Identity — your display name, username, date of birth and gender.',
          'Contact — your email address and, if you choose to give one, a phone number. The phone number is optional.',
          'Location — your device location while the app is open, and the coordinates and city a GiftBox was dropped at.',
          'Images — the photos you share and your profile picture.',
          'Security — IP address, device language, push notification token and session records.',
          'Transactions — in-app purchase records, GiftCoin balance movements, and which GiftBoxes you opened.',
        ],
      },
      {
        h: '3. Why',
        ps: [
          'To provide the service and perform the contract: showing nearby GiftBoxes, dealing distant ones in Discover, delivering messages and keeping your balance.',
          'To enforce the age limit: GiftBox is for people aged 18 and over, and the date of birth is collected only to check that.',
          'Safety and moderation: reviewing reported content, restricting accounts that break the rules and preventing abuse.',
          'To meet legal obligations and to answer lawful requests from authorities.',
        ],
      },
      {
        h: '4. Legal bases',
        ps: [
          'Performance of the contract — KVKK art. 5/2-c. Everything required for your account to work rests on this.',
          'Legal obligation — KVKK art. 5/2-ç. Purchase records and statutory retention periods.',
          'Legitimate interest — KVKK art. 5/2-f. Security, moderation and abuse prevention.',
          'Explicit consent — KVKK art. 5/1. Only for what is not necessary; personalised advertising is asked for separately in the app and can be withdrawn at any time.',
        ],
      },
      {
        h: '5. Who it is shared with',
        ps: [
          'Our hosting provider, Cloudflare (traffic and image delivery), Google Firebase (push notifications only), Apple (in-app purchases), and Google AdMob where you have consented to advertising.',
          'These transfers are necessary to provide the service and are made under KVKK articles 8 and 9. Nothing is shared beyond them, and your data is never sold.',
        ],
      },
      {
        h: '6. How it is collected',
        ps: [
          'Electronically, while you use the app, directly from you and from your device, by automated and partly automated means.',
        ],
      },
      {
        h: '7. How long it is kept',
        ps: [
          'For as long as your account exists. When you delete your account your profile, content and sessions are permanently removed and your identity and contact data are anonymised.',
          'Server access logs are kept for at most 90 days; purchase records for as long as financial regulations require.',
        ],
      },
      {
        h: '8. Your rights under KVKK article 11',
        ps: [
          'To learn whether your data is processed and to ask for information about it; to learn the purpose and whether it is used accordingly; to know the third parties it has been transferred to at home or abroad; to have it corrected if incomplete or wrong; to have it erased or destroyed; to have those actions notified to the third parties it was transferred to; to object to a result produced solely by automated analysis; and to claim compensation for damage caused by unlawful processing.',
          'Write to {legalEmail}. Requests are answered within 30 days. If you are not satisfied you may complain to the Turkish Data Protection Authority.',
        ],
      },
      {
        h: '9. Changes',
        ps: [
          'Material changes are announced in the app or on this page before they take effect. The date at the top is the date of the last change.',
        ],
      },
    ],
  },

  privacy: {
    title: 'Privacy Policy',
    intro:
      'This policy explains what data is collected when you use GiftBox, why, and the rights you hold over it. The short version: we collect what the app needs to work, we do not sell data for advertising, and when you delete your account your data goes with it.',
    sections: [
      {
        h: '1. Data controller',
        ps: [
          'GiftBox is operated by {company} ({location}), the data controller under the Turkish Personal Data Protection Law (KVKK) and, where it applies, the EU General Data Protection Regulation (GDPR).',
          'For anything privacy-related: {legalEmail}',
        ],
      },
      {
        h: '2. What we collect',
        ps: [
          'Account details — the name and email address your provider shares when you sign in with Google or Apple; the username and gender you set at registration (asked once, not editable afterwards); a phone number if you choose to give one, which is optional; a profile photo and short bio if you choose to add them.',
          'Content — the photos and captions in the GiftBoxes and posts you share, and the messages and attachments you send.',
          'Location — your device’s precise location while the app is open. When you drop a GiftBox, the coordinates it was dropped at and the city name your device resolved are stored with the box. Your location is never tracked in the background; nothing is collected while the app is closed.',
          'Usage data — which GiftBoxes you opened, who viewed your profile (for the Premium feature), your daily reward streak and GiftCoin balance movements.',
          'Purchase data — Apple-signed transaction records of your in-app purchases (product, date, transaction id). Your card details never reach us; Apple processes the payment entirely.',
          'Technical data — your push notification token, device language, and IP addresses in server logs.',
        ],
      },
      {
        h: '3. Why we use it',
        ps: [
          'To provide the service: showing nearby GiftBoxes on the map, dealing distant ones in Discover, delivering messages, keeping your balance. Legal basis: performance of the contract (KVKK art. 5/2-c, GDPR art. 6/1-b).',
          'Safety and moderation: reviewing reported content, restricting accounts that break the rules, preventing abuse. Legal basis: legitimate interest (KVKK art. 5/2-f, GDPR art. 6/1-f).',
          'Notifications: delivering events such as messages and friend requests as push notifications. You can turn these off in your device settings at any time.',
          'We do not sell, rent or share your data for advertising. There are currently no third-party ads in the app; if that changes, this policy will be updated and the change announced before it takes effect.',
        ],
      },
      {
        h: '4. Who we share it with',
        ps: [
          'Hosting: the data-centre provider our servers run on. Photos and data are stored on our own servers.',
          'Cloudflare: for accelerating and protecting web traffic and image delivery.',
          'Google Firebase: solely for delivering push notifications (the notification token).',
          'Apple: for processing in-app purchases.',
          'Google AdMob: only to show the rewarded ads you start yourself. There is no advertising anywhere else in the app; an ad is loaded only when you press "Watch an ad". To choose one, AdMob may process your device advertising identifier and your approximate location (country or city level).',
          'Consent for personalised advertising is asked separately: Google\'s consent screen in the EU and the UK, and on iOS Apple\'s tracking permission prompt as well. If you refuse, ads still work — they are simply not personalised, and your reward is unchanged. You can change this at any time in your device settings.',
          'Beyond these, your data is not shared with any third party, except with authorities where the applicable law requires it.',
        ],
      },
      {
        h: '5. Visibility — who sees what',
        ps: [
          'GiftBoxes are public: users near the drop point see them on the map and can open them; users in Discover are shown only the city name and a distance rounded to 10 kilometres — never coordinates. Your exact location is never shared in Discover.',
          'Your profile (username, photo, bio) is visible to other users. Your email address and phone number are never shown to anyone.',
          'Your gender choice is not displayed on your profile; it exists only to power the map and Discover filters.',
        ],
      },
      {
        h: '6. Retention',
        ps: [
          'Account data is kept for as long as your account exists. A GiftBox leaves the map 24 hours after it is dropped; its content remains tied to your account until you delete it or the account.',
          'Server access logs (including IPs) are kept for at most 90 days. Purchase records are kept for as long as financial regulations require.',
        ],
      },
      {
        h: '7. Deleting your account',
        ps: [
          'You can delete your account any time in the app: Settings → Account → Delete Account. Deletion permanently removes your profile, GiftBoxes, posts and sessions.',
          'If you cannot access the app, email {supportEmail} from the address on your account to request deletion.',
        ],
      },
      {
        h: '8. Your rights',
        ps: [
          'Under KVKK art. 11 and the GDPR you may access your data, have it corrected or erased, object to processing, learn which third parties it has been transferred to, and claim compensation for damage.',
          'To exercise these rights, write to {legalEmail}. Requests are answered within 30 days. You may also complain to the Turkish Data Protection Authority, or to your local supervisory authority in the EU.',
        ],
      },
      {
        h: '9. Age limit',
        ps: [
          'GiftBox is for people aged 17 and over. We do not knowingly collect data from anyone younger; such accounts are deleted when found.',
        ],
      },
      {
        h: '10. Security',
        ps: [
          'All traffic is encrypted with TLS. Server access is key-based and logged. Purchases are verified through Apple’s cryptographic signature; no payment instrument data exists on our servers.',
        ],
      },
      {
        h: '11. International transfers',
        ps: [
          'To provide the service, your data may be hosted on servers located outside Türkiye and transferred abroad through the providers listed above, subject to the safeguards required by KVKK and the GDPR.',
        ],
      },
      {
        h: '12. Changes',
        ps: [
          'Material changes to this policy are announced in the app or on this page before they take effect. The date at the top of the page is the date of the last change.',
        ],
      },
    ],
  },

  terms: {
    title: 'Terms of Use',
    intro:
      'These terms are the agreement (EULA) governing your use of GiftBox. By using the app you accept them. The short version: what you share stays yours but follows the rules, subscriptions run through Apple, and GiftCoins are not real money.',
    sections: [
      {
        h: '1. Parties and acceptance',
        ps: [
          'This agreement is between {company} ({location}) and you. By downloading or using GiftBox you accept these terms and the Privacy Policy.',
          'You must be at least 17 years old to use GiftBox.',
        ],
      },
      {
        h: '2. Your account',
        ps: [
          'Accounts are created with your Google or Apple identity. One phone number can be tied to one account. You are responsible for your account’s security and for what is done with it.',
          'The gender choice made at registration powers the map and Discover filters; it is made once per account and cannot be changed in the app. Deliberately choosing misleadingly is a breach of these terms.',
        ],
      },
      {
        h: '3. Your content and your licence',
        ps: [
          'The photos and text you share remain yours. You grant us a worldwide, non-exclusive, royalty-free licence, solely to operate the service — to host your content, show it to other users and distribute it. The licence ends when you delete the content or your account.',
          'You confirm that you own the rights to everything you share, or have the permissions needed to share it.',
          'A GiftBox leaves the map 24 hours after it is dropped.',
        ],
      },
      {
        h: '4. Acceptable use',
        ps: [
          'You may not share or do any of the following: spam or misleading content; nudity or sexual content; harassment, bullying or threats; hate speech; violence or its glorification; encouragement of self-harm; anything unlawful; deliberately misleading gender presentation; sharing others’ work without permission.',
          'This list matches the in-app reporting reasons exactly: everything users can report is prohibited here.',
          'You may also not reverse-engineer the service, crawl it with automated tools, harvest other users’ data, or attempt to bypass its security measures.',
        ],
      },
      {
        h: '5. Moderation and enforcement',
        ps: [
          'Every piece of content and every user can be reported in the app. We review reported content and act on it within 24 hours; content that receives three independent reports is taken down automatically, without waiting for review.',
          'Users who breach these rules have their accounts closed. Separately, any user can block any other from inside the app, which removes that person’s content and messages from view entirely.',
          'For breaches we may remove content, restrict, suspend or permanently close accounts. For severe breaches this may happen without prior warning.',
        ],
      },
      {
        h: '6. Location features',
        ps: [
          'GiftBox is location-based: the box you drop is tied to the spot it was dropped at and shown to nearby users. In Discover, distant users see only a city and a rounded distance — never your exact location.',
          'You are responsible for your own safety in any physical meeting. Be careful when meeting people you do not know.',
        ],
      },
      {
        h: '7. Premium subscription',
        ps: [
          'GiftBox Premium is offered as a weekly, monthly or yearly auto-renewing subscription. Payment is charged to your Apple account at confirmation of purchase.',
          'The subscription renews automatically unless cancelled at least 24 hours before the end of the current period, and the renewal is charged within the 24 hours before the period ends. Cancellation is done in your App Store account settings; the Manage My Subscription page in the app takes you straight there.',
          'Plan changes (upgrades and downgrades) are applied under Apple’s rules. Refunds are decided by Apple under Apple’s refund policy.',
          'Prices may change; a change does not apply to the period already paid for and is announced before it takes effect.',
        ],
      },
      {
        h: '8. GiftCoins',
        ps: [
          'GiftCoins are a virtual currency for using certain features in the app (such as opening distant GiftBoxes in Discover). They are not real money: they have no monetary value, are non-transferable, cannot be sent to other users and cannot be converted to real money.',
          'Purchased GiftCoins are one-time purchases that never expire and stay on your account. Spent GiftCoins are not refunded. Unused balances are not refunded except where required by applicable law, and lapse when the account is closed.',
          'GiftCoin prices and earning rates (including daily rewards) may change with prior notice.',
        ],
      },
      {
        h: '9. Intellectual property and copyright notices',
        ps: [
          'The app, its design, brand and software belong to {company}; you receive only a personal, non-transferable, non-exclusive licence to use it.',
          'If you believe a work of yours is used on GiftBox without permission — you need not be a user — notify {legalEmail}. What the notice must contain is described on the Support page. Content is removed on valid notices; repeat infringers’ accounts are closed.',
        ],
      },
      {
        h: '10. Termination',
        ps: [
          'You may delete your account in the app at any time. We may suspend or close your account if you breach these terms.',
          'When the account closes, this agreement ends; provisions that by nature survive (intellectual property, liability limits, dispute resolution) remain in force.',
        ],
      },
      {
        h: '11. Limitation of liability',
        ps: [
          'GiftBox is provided "as is". We do not promise uninterrupted or error-free operation. Users are responsible for the content they share.',
          'To the maximum extent the applicable law allows, we are not liable for indirect, incidental or consequential damages. Your mandatory consumer rights are unaffected.',
        ],
      },
      {
        h: '12. Changes',
        ps: [
          'Material changes to these terms are announced in the app or on this page before they take effect. Continuing to use the app after a change means you accept the current terms.',
        ],
      },
      {
        h: '13. Governing law',
        ps: [
          'This agreement is governed by the law of the Republic of Türkiye. The courts and enforcement offices of Konya have jurisdiction over disputes. Your rights under mandatory consumer law are unaffected.',
        ],
      },
      {
        h: '14. Contact',
        ps: [
          'Questions about these terms: {legalEmail} — general support: {supportEmail}',
        ],
      },
    ],
  },
};
