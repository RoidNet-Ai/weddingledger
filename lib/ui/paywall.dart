import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import '../core/billing.dart';
import '../core/theme.dart';
import 'artwork.dart';
import 'widgets.dart';

/// How the paywall was left. The caller needs to tell "paid" from "closed",
/// because a close is what opens the launch offer.
enum PaywallOutcome { bought, closed }

/// The paywall, then the launch offer if this is the first time it is closed.
///
/// The order is the promise: the wall first, at the real standard price; the
/// discount only for someone who has already said no once, and only once. A
/// discount shown before the price is a price, not an offer.
Future<void> showPaywall(BuildContext context) async {
  final outcome = await showModalBottomSheet<PaywallOutcome>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const PaywallSheet(),
  );
  if (outcome != PaywallOutcome.closed) return;

  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_offerSeenKey) ?? false) return;
  await prefs.setBool(_offerSeenKey, true);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const LaunchOfferSheet(),
  );
}

const String _offerSeenKey = 'launch_offer_seen';

class PaywallSheet extends StatefulWidget {
  const PaywallSheet({super.key});

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  List<Package> _packages = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final packages = await Billing.packages();
    if (!mounted) return;
    setState(() {
      // The wall sells the standard price. The launch price has its own sheet,
      // reached by closing this one, so showing it here would spend it on
      // someone who has not decided anything yet.
      _packages = packages.where((p) => !Billing.isLaunchOffer(p)).toList();
      _loading = false;
    });
  }

  Future<void> _buy(Package package) async {
    setState(() => _busy = true);
    final ok = await Billing.purchase(package);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop(PaywallOutcome.bought);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppScope.of(context).strings.t('proThanks'))),
      );
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final ok = await Billing.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop(PaywallOutcome.bought);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);

    return Container(
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            HeroArt(motif: c.spec.motif, height: 120),
            const SizedBox(height: 18),
            Text(s.t('proTitle'), style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(s.t('proBody'), style: theme.textTheme.bodyLarge),
            const SizedBox(height: 14),
            _Benefit(text: s.t('proBenefit1')),
            _Benefit(text: s.t('proBenefit2')),
            _Benefit(text: s.t('proBenefit3')),
            const SizedBox(height: 18),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_packages.isEmpty)
              if (Billing.proofPricesVisible)
                _ProofState(
                  label: s.t('proofPricesTitle'),
                  note: s.t('proofPricesBody'),
                )
              else
                Text(
                  s.t('proUnavailable'),
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                )
            else
              for (final package in _packages)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FilledButton(
                    onPressed: _busy ? null : () => _buy(package),
                    child: Text(
                      '${package.storeProduct.title} · ${package.storeProduct.priceString}',
                    ),
                  ),
                ),
            TextButton(
              onPressed: _busy ? null : _restore,
              child: Text(s.t('proRestore')),
            ),
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(PaywallOutcome.closed),
              child: Text(s.t('notNow')),
            ),
          ],
        ),
      ),
    );
  }
}

/// The launch price, shown once, to someone who has already closed the wall.
///
/// Every number on this sheet comes from the store: the offer price from the
/// offer product's own price, and no crossed-out number beside it: the order
/// forbids a struck-through price, and a second figure that nobody pays is a
/// decoration, not an offer. With no offer product there is nothing to show, so
/// the sheet closes itself rather than inventing a discount the store cannot
/// honour.
class LaunchOfferSheet extends StatefulWidget {
  const LaunchOfferSheet({super.key});

  @override
  State<LaunchOfferSheet> createState() => _LaunchOfferSheetState();
}

class _LaunchOfferSheetState extends State<LaunchOfferSheet> {
  Package? _offer;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final packages = await Billing.packages();
    if (!mounted) return;
    setState(() {
      for (final package in packages) {
        if (Billing.isLaunchOffer(package)) _offer ??= package;
      }
      _loading = false;
    });
    if (_offer == null && !Billing.proofPricesVisible && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _buy() async {
    final offer = _offer;
    if (offer == null) return;
    setState(() => _busy = true);
    final ok = await Billing.purchase(offer);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppScope.of(context).strings.t('proThanks'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final offer = _offer;

    return Container(
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Pill(text: s.t('offerKicker'), tone: PillTone.accent),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (offer == null && Billing.proofPricesVisible)
              _ProofState(
                label: s.t('proofPricesTitle'),
                note: s.t('proofPricesBody'),
              )
            else if (offer == null)
              const SizedBox.shrink()
            else ...[
              // The offer price, alone. No crossed-out number beside it: the
              // order forbids a struck-through price, and the standard price is
              // its own product on the wall behind this sheet, not a decoration
              // here.
              Text(
                offer.storeProduct.priceString,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: p.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                s.t('offerBody', {'price': offer.storeProduct.priceString}),
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _busy ? null : _buy,
                child: Text(s.t('proCta')),
              ),
            ],
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: Text(s.t('offerDecline')),
            ),
          ],
        ),
      ),
    );
  }
}

/// A proof build with no products yet: the wall keeps its shape, carries no
/// figure, and says why. A price here would be a price nobody can pay.
class _ProofState extends StatelessWidget {
  const _ProofState({required this.label, required this.note});

  final String label;
  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Pill(text: label, tone: PillTone.quiet),
        ),
        const SizedBox(height: 10),
        Text(note, style: theme.textTheme.bodyMedium?.copyWith(color: p.inkSoft)),
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, size: 20, color: p.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
