# What he needs in his console: Wedding Budget Ledger

Everything here is his to create; nothing in this list has been done for him
except where it says done. Paste values exactly: the package name and the product
id are matched character for character by the app, RevenueCat and the store.

## 1. AdMob - done

All five placements exist on both platforms and are pinned in
`lib/core/ads/ad_config.dart`, so nothing here is left for him to create or to
paste. Recorded here so the console and the code can be compared:

| Placement | Android | iOS |
|---|---|---|
| App ID | `ca-app-pub-1953373847953177~2815218521` | `ca-app-pub-1953373847953177~5060383113` |
| Banner | `…/1502136852` | `…/8555318726` |
| Interstitial | `…/9815741144` | `…/1063153159` |
| App open | `…/7189577803` | `…/7494974769` |
| Native advanced | `…/6562891844` | `…/7436989811` |
| Rewarded | `…/8502659470` | `…/8808056435` |

The ads are non-personalised by construction (one request constant in the engine,
guarded by a check that fails the build), so no consent form is required for
personalised advertising.

## 2. RevenueCat and Apple - done

- Project exists, named after the repo, with a Play app and an App Store app.
- Entitlement `pro`, offering `default`, package `lifetime`.
- `pro_lifetime`: Google Play id `pro_lifetime`, App Store id
  `com.roidnet.weddingledger.pro_lifetime` (Apple needs the id behind the bundle
  prefix because an identifier is unique across the whole developer account).
- `pro_lifetime_intro`: the real discount offered when the first paywall is
  closed. Same entitlement, 4.99 against 6.99. App Store id
  `com.roidnet.weddingledger.pro_lifetime_intro`.
- The public SDK keys are already in the repo secrets `RC_ANDROID_KEY` and
  `RC_IOS_KEY`.
- Open: the intro product has no package in the `default` offering yet, and the
  Play side of both products has not been created.

## 3. Play Console

- Create the app: name `Wedding Budget Ledger`, package `com.roidnet.weddingledger`, default language English (US),
  add Arabic as an additional language, app is free, contains in-app purchases.
- One-time products, let Play generate the local prices, no subscription:
  `pro_lifetime` at 6.99 USD ("Pro, one payment") and `pro_lifetime_intro` at
  4.99 USD ("Pro, launch offer").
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
