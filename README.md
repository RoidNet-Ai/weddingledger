# Wedding Ledger: Budget & Guests

The money side of a wedding, and only the money: every cost with its deposit date, what is paid, what is still owed, the next payment due, and a cost per guest that updates as the list changes. No marketplace, no vendor steering, nothing to sign up for. Works offline, in Arabic and English.

دفتر الزفاف: الميزانية والمدعوون

## What it is

Weddings overspend in deposits, not in flowers. This keeps every cost with its due date and its payment state, totals what is committed, shows what a guest actually costs, and exports the whole ledger when the last invoice arrives.

## Build

```
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Store identity

- Package: `com.roidnet.weddingledger`
- Repo: `weddingledger`
- Ads and purchases are wired but inert until their ids exist: an empty id means
  no ad is requested and billing stays unconfigured.
