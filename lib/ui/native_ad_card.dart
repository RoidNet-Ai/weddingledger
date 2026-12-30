import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/ad_config.dart';
import '../core/ads/ads_init.dart';
import '../core/billing.dart';
import '../core/state/capture.dart';
import '../core/theme.dart';
import 'widgets.dart';

/// The native placement: an ad that sits inside a list, in the app's own
/// layout, labelled as an ad.
///
/// It is a card in the flow rather than an overlay, so the label is the whole
/// contract: a reader must be able to tell it is paid placement without
/// tapping it. Nothing renders when ads are off, the user is Pro, this is a
/// capture, or the load failed, so the list closes the gap instead of leaving
/// a hole.
class NativeAdCard extends StatefulWidget {
  const NativeAdCard({super.key});

  @override
  State<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends State<NativeAdCard> {
  NativeAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (captureMode) return;
    Billing.isPro.addListener(_onChange);
    AdsInit.adsReady.addListener(_onReady);
    // After the first frame: the load needs the theme and the spec, and both
    // come from an inherited widget this state cannot read yet.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onReady());
  }

  @override
  void dispose() {
    Billing.isPro.removeListener(_onChange);
    AdsInit.adsReady.removeListener(_onReady);
    _ad?.dispose();
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  void _onReady() {
    if (!mounted || _ad != null) return;
    if (!AdsInit.adsReady.value || Billing.isPro.value) return;
    if (!AdConfig.placementOn(AdConfig.nativeUnitId)) return;
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    final ad = NativeAd(
      adUnitId: AdConfig.nativeUnitId,
      request: AdConfig.nonPersonalized,
      listener: NativeAdListener(
        onAdLoaded: (_) {
          debugPrint('Ads: native loaded');
          if (!mounted) return;
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted) return;
          setState(() {
            _ad = null;
            _loaded = false;
          });
        },
      ),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: p.paper,
        cornerRadius: 16,
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  Widget build(BuildContext context) {
    if (captureMode) return const SizedBox.shrink();
    final ad = _ad;
    if (ad == null || !_loaded || Billing.isPro.value) return const SizedBox.shrink();
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: p.paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Pill(text: s.t('adLabel'), tone: PillTone.quiet),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t('adSponsored'),
                    style: theme.textTheme.labelMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 112,
              width: double.infinity,
              child: AdWidget(ad: ad),
            ),
          ],
        ),
      ),
    );
  }
}
