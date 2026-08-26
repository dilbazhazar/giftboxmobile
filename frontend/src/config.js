// The one file to edit when something ships.
//
// Empty string means "not live yet": the store badges render with a "coming
// soon" tag instead of a link, because a button that 404s at Apple is worse
// than a button that says it is early. Fill these in and rebuild — nothing
// else on the site knows or cares which stores exist.
export const APP_STORE_URL = '';
export const PLAY_STORE_URL = '';

// Where a person reaches an actual human. These addresses appear verbatim in
// the legal documents, so changing one here without creating the mailbox is
// publishing a dead letterbox.
export const SUPPORT_EMAIL = 'support@dropgiftbox.com';
export const LEGAL_EMAIL = 'legal@dropgiftbox.com';

// Named once so the documents and the footer can never disagree about who is
// behind the app.
export const COMPANY = 'Hazar Dilbaz';
export const COMPANY_LOCATION = 'Konya, Türkiye';

// Stamped on both legal documents. Update when either document materially
// changes — a policy whose date never moves reads as a policy nobody keeps.
export const LEGAL_UPDATED = '2026-08-27';
