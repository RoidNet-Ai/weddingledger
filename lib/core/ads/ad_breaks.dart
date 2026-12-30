import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../billing.dart';
import '../state/capture.dart';
import 'ad_config.dart';
import 'ad_policy.dart';
import 'ads_init.dart';

/// The four full-screen placements: interstitial at a break, app-open on a
/// real return, rewarded on demand, and the native card that lives in a list.
/// The banner is its own widget and sits above the navigation bar.
///
/// Nothing here throws and nothing here blocks a screen. An ad that fails to
/// load is a placement that showed nothing, which is the correct behaviour for
/// an app that has to work offline.
class AdBreaks {
  AdBreaks._();

  /// One policy for the run of the app: the caps are per session, so a shared
  /// instance is the point, not an accident.
  static AdPolicy policy = AdPolicy(now: () => clock.now());

  static InterstitialAd? _interstitial;
  static bool _loadingInterstitial = false;
  static AppOpenAd? _appOpen;
  static bool _loadingAppOpen = false;
  static RewardedAd? _rewarded;
  static bool _loadingRewarded = false;

  /// Ads are simply off in a capture (a store screenshot may not carry an ad),
  /// for a Pro user (the purchase's first promise), and before the SDK is up.
  static bool get _off =>
      captureMode || Billing.isPro.value || !AdsInit.adsReady.value;

  /// A break ad, at a moment the app itself chose: after a save, after an
  /// export, on leaving a long screen. Returns true when an ad was shown.
  static Future<bool> showInterstitial() async {
    if (_off || !AdConfig.placementOn(AdConfig.interstitialUnitId)) return false;
    if (!policy.canShowBreak(pro: Billing.isPro.value, ready: AdsInit.adsReady.value)) {
      return false;
    }
    final ready = _interstitial ?? await _loadInterstitial();
    if (ready == null) return false;
    if (_off) return false;
    _interstitial = null;
    policy.noteShown();
    final shown = Completer<bool>();
    ready.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!shown.isCompleted) shown.complete(true);
        _primeInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!shown.isCompleted) shown.complete(false);
      },
    );
    try {
      await ready.show();
    } catch (e) {
      debugPrint('Ads: interstitial show failed $e');
      if (!shown.isCompleted) shown.complete(false);
    }
    return shown.future.timeout(const Duration(seconds: 1), onTimeout: () => true);
  }

  static Future<InterstitialAd?> _loadInterstitial() async {
    if (_loadingInterstitial) return null;
    _loadingInterstitial = true;
    try {
      final completer = Completer<InterstitialAd?>();
      await InterstitialAd.load(
        adUnitId: AdConfig.interstitialUnitId,
        request: AdConfig.nonPersonalized,
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) => completer.complete(ad),
          onAdFailedToLoad: (error) {
            debugPrint('Ads: interstitial load failed ${error.code}');
            completer.complete(null);
          },
        ),
      );
      return await completer.future;
    } catch (e) {
      debugPrint('Ads: interstitial load threw $e');
      return null;
    } finally {
      _loadingInterstitial = false;
    }
  }

  /// Load the next interstitial in the background so the next break is not
  /// spent waiting. Safe to call when ads are off: it does nothing.
  static void _primeInterstitial() {
    if (_off || _interstitial != null || _loadingInterstitial) return;
    if (!AdConfig.placementOn(AdConfig.interstitialUnitId)) return;
    unawaited(_loadInterstitial().then((ad) => _interstitial = ad));
  }

  /// Called when the app comes back to the foreground. The app-open ad is the
  /// placement users call a pop-up, so it only runs for a real return.
  static Future<void> onResumed() async {
    if (_off || !AdConfig.placementOn(AdConfig.appOpenUnitId)) return;
    if (!policy.canShowAppOpen(pro: Billing.isPro.value, ready: AdsInit.adsReady.value)) {
      return;
    }
    final ready = _appOpen ?? await _loadAppOpen();
    if (ready == null) {
      policy.clearBackground();
      return;
    }
    if (_off) return;
    _appOpen = null;
    policy.noteAppOpen();
    final done = Completer<void>();
    ready.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!done.isCompleted) done.complete();
      },
    );
    try {
      await ready.show();
    } catch (e) {
      debugPrint('Ads: app-open show failed $e');
      if (!done.isCompleted) done.complete();
    }
    await done.future.timeout(const Duration(seconds: 1), onTimeout: () {});
  }

  static Future<AppOpenAd?> _loadAppOpen() async {
    if (_loadingAppOpen) return null;
    _loadingAppOpen = true;
    try {
      final completer = Completer<AppOpenAd?>();
      await AppOpenAd.load(
        adUnitId: AdConfig.appOpenUnitId,
        request: AdConfig.nonPersonalized,
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) => completer.complete(ad),
          onAdFailedToLoad: (error) {
            debugPrint('Ads: app-open load failed ${error.code}');
            completer.complete(null);
          },
        ),
      );
      return await completer.future;
    } catch (e) {
      debugPrint('Ads: app-open load threw $e');
      return null;
    } finally {
      _loadingAppOpen = false;
    }
  }

  /// The rewarded placement, offered in the app before the free tier runs out.
  /// Returns true only when the user watched far enough to earn the reward, so
  /// a skipped ad never grants anything.
  static Future<bool> showRewarded() async {
    if (_off || !AdConfig.placementOn(AdConfig.rewardedUnitId)) return false;
    final ready = _rewarded ?? await _loadRewarded();
    if (ready == null) return false;
    if (_off) return false;
    _rewarded = null;
    final earned = Completer<bool>();
    var earnedNow = false;
    ready.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!earned.isCompleted) earned.complete(earnedNow);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!earned.isCompleted) earned.complete(false);
      },
    );
    try {
      await ready.show(onUserEarnedReward: (ad, reward) {
        earnedNow = true;
      });
    } catch (e) {
      debugPrint('Ads: rewarded show failed $e');
      return false;
    }
    return earned.future.timeout(const Duration(seconds: 1), onTimeout: () => earnedNow);
  }

  static Future<RewardedAd?> _loadRewarded() async {
    if (_loadingRewarded) return null;
    _loadingRewarded = true;
    try {
      final completer = Completer<RewardedAd?>();
      await RewardedAd.load(
        adUnitId: AdConfig.rewardedUnitId,
        request: AdConfig.nonPersonalized,
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) => completer.complete(ad),
          onAdFailedToLoad: (error) {
            debugPrint('Ads: rewarded load failed ${error.code}');
            completer.complete(null);
          },
        ),
      );
      return await completer.future;
    } catch (e) {
      debugPrint('Ads: rewarded load threw $e');
      return null;
    } finally {
      _loadingRewarded = false;
    }
  }
}
