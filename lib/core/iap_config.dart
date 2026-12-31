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

  /// The launch price lives in its own offering, so the store shows the full
  /// price first and this one only after the paywall is closed. The id is here
  /// rather than in a dashboard because the app has to ask for it by name.
  static const String welcomeOfferingId = 'welcome';

  /// Fleet naming: `pro_<period>` on Google Play, and the same id behind the
  /// bundle prefix on the App Store. Billing matches either shape.
  static const String lifetime = 'pro_lifetime';

  /// The launch price. Same entitlement, lower price, one-time.
  static const String launchOffer = 'pro_lifetime_intro';

  /// Order matters: the offer is looked up first so a store that has it shows
  /// it. Both are real products at real prices; neither is a discount on the
  /// other's listing.
  static const List<String> productIds = [launchOffer, lifetime];

  /// True only in a build explicitly marked as a proof, and never in a release
  /// build. It does not carry a price: the order forbids any number the store
  /// does not charge, so a proof build shows the shape of the wall with no
  /// figure in it and says why. The real prices arrive with the real products.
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
