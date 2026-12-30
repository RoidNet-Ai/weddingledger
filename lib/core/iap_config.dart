import 'package:flutter/foundation.dart';

/// What this app sells: one thing, the same lifetime unlock at two prices.
///
/// The app has no server and nothing recurring to pay for, and a wedding
/// ledger is the couple's own record, so a subscription would be rent on their
/// own data. Free stays what it was promised: a real ledger up to the free
/// limit, cost per guest, every report, no account, offline. The unlock takes
/// the ads away and lifts the free limit.
///
/// [launchOffer] is the same entitlement sold once at a lower price while the
/// app is new. It is not a trial and not a subscription: a buyer is Pro
/// forever, whichever of the two they paid.
///
/// The RevenueCat SDK key comes from the build (RC_ANDROID_KEY / RC_IOS_KEY,
/// the same defines the rest of the fleet uses). No key in this file: an
/// empty key leaves billing unconfigured, which fails closed.
class IapConfig {
  IapConfig._();

  static const String entitlementId = 'pro';
  static const String defaultOfferingId = 'default';

  /// Fleet naming: `pro_<period>` on Google Play, and the same id behind the
  /// bundle prefix on the App Store. Billing matches either shape.
  static const String lifetime = 'pro_lifetime';

  /// The launch price. Same entitlement, lower price, one-time.
  static const String launchOffer = 'pro_lifetime_intro';

  /// Order matters: the offer is looked up first so a store that has it shows
  /// it, and the standard price is always the anchor it is measured against.
  static const List<String> productIds = [launchOffer, lifetime];

  /// What the two products are meant to cost. The store is the only source of
  /// a real price; these exist so a proof build can show the paywall it will
  /// ship with before the products exist. Compiled out of a release build, so
  /// a store build can never print a price the store does not charge.
  static const String standardPriceLabel = '6.99 USD';
  static const String launchPriceLabel = '4.99 USD';

  static const bool proofBuild =
      bool.fromEnvironment('PROOF_BUILD') && !kReleaseMode;

  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY');

  static String get revenueCatApiKeyAndroid => _androidDefine.trim();
  static String get revenueCatApiKeyIos => _iosDefine.trim();

  static String get revenueCatApiKey => defaultTargetPlatform == TargetPlatform.iOS
      ? revenueCatApiKeyIos
      : revenueCatApiKeyAndroid;
}
