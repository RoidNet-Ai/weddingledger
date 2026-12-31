import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'iap_config.dart';

/// The Pro state, fail-closed.
///
/// The gate is always `!isPro`: it is never conditioned on RevenueCat being
/// configured, so a missing key leaves free content open and paid content
/// locked, and a cached entitlement still unlocks a paid user who is offline.
class Billing {
  Billing._();

  static const String _cacheKey = 'pro_entitlement';

  static final ValueNotifier<bool> isPro = ValueNotifier<bool>(false);
  static bool configured = false;
  static String? lastError;

  /// What Pro lifts: the free record limit and the ads. Everything else, the
  /// per-guest cost and every report included, is free.

  static bool get gating => !isPro.value;

  static Future<void> start() async {
    final prefs = await SharedPreferences.getInstance();
    isPro.value = prefs.getBool(_cacheKey) ?? false;
    configured = !kIsWeb && IapConfig.revenueCatApiKey.isNotEmpty;
    if (!configured) {
      debugPrint('Billing: unconfigured (no SDK key), gate stays closed');
      return;
    }
    try {
      await Purchases.configure(PurchasesConfiguration(IapConfig.revenueCatApiKey));
      final info = await Purchases.getCustomerInfo();
      await _apply(info, prefs);
      debugPrint('Billing: ready pro=${isPro.value}');
    } catch (e) {
      lastError = '$e';
      debugPrint('Billing: init failed, cached pro=${isPro.value}');
    }
  }

  static Future<void> _apply(CustomerInfo info, SharedPreferences prefs) async {
    final active = info.entitlements.all[IapConfig.entitlementId]?.isActive ?? false;
    isPro.value = active;
    await prefs.setBool(_cacheKey, active);
  }

  /// The packages the paywall shows, in order. Empty when billing is
  /// unconfigured or the store has nothing yet; the paywall then says so
  /// instead of inventing a price.
  /// Test hook: lets a widget test render the paywall without a store.
  @visibleForTesting
  static List<Package>? debugPackages;

  static Future<List<Package>> packages() async {
    if (debugPackages != null) return debugPackages!;
    if (!configured) return const [];
    try {
      final offerings = await Purchases.getOfferings();
      final offering = offerings.getOffering(IapConfig.defaultOfferingId) ??
          offerings.current;
      // The launch price sits in the welcome offering, so the wall and the
      // discount sheet read the same list: without this the discount product is
      // in the store and in RevenueCat and still invisible to the app.
      final welcome = offerings.getOffering(IapConfig.welcomeOfferingId);
      final available = <Package>[
        ...?offering?.availablePackages,
        ...?welcome?.availablePackages,
      ];
      Package? match(String id) {
        for (final p in available) {
          final storeId = p.storeProduct.identifier;
          if (storeId == id ||
              storeId.startsWith('$id:') ||
              storeId.endsWith('.$id')) {
            return p;
          }
        }
        return null;
      }

      return [
        for (final id in IapConfig.productIds)
          if (match(id) != null) match(id)!,
      ];
    } catch (e) {
      lastError = '$e';
      return const [];
    }
  }

  /// A proof build with no store products shows the intended prices instead of
  /// an empty wall, and says so. A release build never takes this path.
  /// Test hook, like [debugPackages].
  @visibleForTesting
  static bool? debugProofPrices;

  static bool get proofPricesVisible =>
      (debugProofPrices ?? IapConfig.proofBuild) && !isPro.value;

  /// True when this package is the launch price rather than the standard one.
  /// The store may prefix or suffix the id (a bundle prefix on Apple, a base
  /// plan on Play), so the match is the same shape [packages] accepts.
  static bool isLaunchOffer(Package package) {
    final id = package.storeProduct.identifier;
    const offer = IapConfig.launchOffer;
    return id == offer || id.startsWith('$offer:') || id.endsWith('.$offer');
  }

  static Future<bool> purchase(Package package) async {
    if (!configured) return false;
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      final prefs = await SharedPreferences.getInstance();
      await _apply(result.customerInfo, prefs);
      return isPro.value;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  static Future<bool> restore() async {
    if (!configured) return isPro.value;
    try {
      final info = await Purchases.restorePurchases();
      final prefs = await SharedPreferences.getInstance();
      await _apply(info, prefs);
      return isPro.value;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }
}
