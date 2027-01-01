# Competitor study — weddingledger (Wedding Budget Ledger)

Date: 2027-01-01. Method: API/CI only, no browser and no web fetch in this
audit, so live competitor prices, ratings and review text could not be
re-read and none are quoted or invented here. Themes below are design
guidance from the known shape of the category, marked unverified, to be
rechecked through an approved route before a pricing change.

## Competitors considered (unverified live data)

The Knot, WeddingWire and Zola (full wedding planners with a budget tool
inside), plus generic budget/spreadsheet apps. Their budget is one tab in
a marketplace: vendor steering, account first, and the couple's money
data on a server. That is the gap this app is built on (see scope.md):
money only, no marketplace, no account, offline, Arabic and English.

## Repeated complaint themes to beat (unverified quotes)

1. Vendor steering and ads for suppliers inside the budget.
   Ours: no marketplace and no vendor steering, stated in the listing.
2. Account required before the first cost can be entered.
   Ours: no sign-up; the first cost is one short form, data on the phone.
3. Deposit dates and what is still owed are buried under totals.
   Ours: every cost carries its deposit date, paid state and refundable
   flag; the next payment due and the unpaid total are on the overview.
4. Cost per guest does not move when the guest list changes.
   Ours: cost per guest is computed from catering and venue money divided
   by the current guest count, so dropping a guest raises it honestly.
5. Arabic/RTL treated as an afterthought.
   Ours: simple Fusha Arabic, RTL, Latin digits, offline.
6. Subscription rent on the couple's own record.
   Ours: one-time lifetime Pro (6.99 USD) with a real launch offer
   (4.99 USD) shown when the first paywall is closed; free keeps 30
   costs, every report and cost per guest, rewarded video adds 10 more.

## Pricing decision

Unchanged in this audit: `pro_lifetime` 6.99 USD and
`pro_lifetime_intro` 4.99 USD, regional prices by each store's standard
conversion from the USD base. Live read-back 2027-01-01 (products bulk
audit run 53109627714): Play 0 subscriptions + 2 one-time, Apple
0 + 2 at PREPARE_FOR_SUBMISSION, RevenueCat 4 products — counts match
across Play, Apple and RevenueCat. The price probe does not return
one-time USD prices, so the 6.99/4.99 figures are the recorded decision,
not a fresh live read.
