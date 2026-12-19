# What he needs in his console: Wedding Budget Ledger

Everything here is his to create; nothing in this list has been done for him
except where it says done. Paste values exactly: the package name and the product
id are matched character for character by the app, RevenueCat and the store.

## 1. AdMob

- Create an app: platform Android, name `Wedding Budget Ledger`, package `com.roidnet.weddingledger`.
- Copy its App ID (`ca-app-pub-...~...`) into the repo secret `ADMOB_APP_ID_ANDROID`.
- Create one Banner unit named `weddingledger_home_banner`.
- Copy its unit ID (`ca-app-pub-.../...`) into the repo secret `ADMOB_BANNER_ANDROID`.
- Nothing else is needed: the app builds one banner. The interstitial, app-open,
  native and rewarded secrets can stay empty, and an empty id means no request.
- The ads are non-personalised by construction (one request constant in the
  engine, guarded by a check that fails the build), so no consent form is needed
  for personalised advertising.

## 2. RevenueCat - done

- Project exists, named after the repo, with a Play app and an App Store app.
- Entitlement `pro`, offering `default`, package `lifetime`, product
  `pro_lifetime` (one-time, non-consumable), all attached and read back.
- The public SDK keys are already in the repo secrets `RC_ANDROID_KEY` and
  `RC_IOS_KEY`.
- Nothing to do here unless he wants the project renamed.

## 3. Play Console

- Create the app: name `Wedding Budget Ledger`, package `com.roidnet.weddingledger`, default language English (US),
  add Arabic as an additional language, app is free, contains in-app purchases.
- One-time product: id `pro_lifetime`, name "Pro, one payment", price 6.99 USD,
  let Play generate the local prices. Non-consumable, no subscription.
- Category: Lifestyle. Purpose, for the review notes: A wedding budget the couple keeps: every cost with its deposit, what is paid, what is owed, cost per guest.

## 4. Forms, in the order Play asks

- App access: all functionality is available without an account. No credentials.
- Ads: yes, the app contains ads.
- Content rating questionnaire: no violence, sexuality, language, drugs, gambling
  or user interaction; expect Everyone / 3+.
- Target audience: 18 and over, not designed for children. This keeps the app out
  of the Families policy, which the ad SDK would otherwise have to satisfy.
- News app: no. COVID-19 apps: no. Government app: no.
- Financial features: no. The app records the user's own spending; it does not
  move money, lend, or trade.
- Health: not a human health app. Answer no to the Health apps declaration.
- Data safety, and this one must be answered truthfully rather than quickly:
  the app itself sends nothing, but two SDKs do. Declare, at minimum:
  - Device or other IDs: collected, shared with third parties, for advertising.
  - Purchase history: collected, not shared, for app functionality.
  - No location, no contacts, no photos, no personal text. Records stay on the
    device unless the user exports a file.
  Confirm each line against the current AdMob and RevenueCat disclosures before
  submitting; the SDKs' behaviour, not this file, is the source of truth.
- Privacy policy URL: https://roidnet.com/links/app-privacy.html (checked today,
  answers 200 with the real policy). Terms, where a field asks for one:
  https://roidnet.com/links/app-terms.html. Both pages are written in Arabic;
  the listing is bilingual, so an English reader lands on Arabic text. Worth a
  word in his ear, not a blocker.

## 5. Store listing

- Title: `Wedding Budget Ledger` (already inside the 30 character limit; the build refuses more).
- Short description and full description, both languages: docs/store-copy.md in
  the repo, which is generated from the app's own spec.
- Icon, feature graphic, screenshots: his, untouched by me.
- Contact email and website: his.
