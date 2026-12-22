import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/guest_summary.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../ui/record_editor.dart';
import '../ui/widgets.dart';

/// The envelopes: each category as a bar of committed money with the paid
/// part filled in, which is how a wedding budget actually runs out.
class SignaturePage extends StatelessWidget {
  const SignaturePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;
    final categoryField = c.spec.field(c.spec.record.groupField);

    final committed = <String, num>{};
    final paid = <String, num>{};
    for (final r in c.records) {
      final raw = '${r[c.spec.record.groupField] ?? ''}'.trim();
      final key = raw.isEmpty ? s.t('none') : raw;
      committed[key] = (committed[key] ?? 0) + c.amountOf(r);
      if (c.isDone(r)) {
        paid[key] = (paid[key] ?? 0) + c.amountOf(r);
      }
    }
    String label(String id) {
      if (categoryField == null) return id;
      for (final option in categoryField.options) {
        if (option.id == id) return option.label(arabic);
      }
      return id;
    }

    final rows = committed.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final totalCommitted = committed.values.fold<num>(0, (a, b) => a + b);
    final totalPaid = paid.values.fold<num>(0, (a, b) => a + b);
    // The money the marketplace will not tell you: what is owed next, and when.
    final unpaid = c.records.where((r) {
      final d = parseDate(r['due']);
      return d != null && r['paid'] != true;
    }).toList()
      ..sort((a, b) => parseDate(a['due'])!.compareTo(parseDate(b['due'])!));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RecordEditorPage()),
        ),
        icon: const Icon(Icons.add),
        label: Text(s.t('addRecord')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 160),
        children: [
          PageHeader(kicker: c.spec.name(arabic), title: s.t('envelopes')),
          const SizedBox(height: 6),
          Text(s.t('envelopesBody'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Figure(
                        value: formatAmount(totalCommitted, c.currency),
                        label: s.t('committed'),
                        size: 24,
                      ),
                    ),
                    Expanded(
                      child: Figure(
                        value: formatAmount(totalCommitted - totalPaid, c.currency),
                        label: s.t('stillOwed'),
                        color: p.accent,
                        size: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // The sum on the screen, so the reader can check the total
                // against the envelopes below instead of believing it.
                Text(
                  rows.length > 5
                      ? s.t('reconcileMany', {
                          'count': '${rows.length}',
                          'total': formatAmount(totalCommitted, c.currency),
                        })
                      : s.t('reconcile', {
                          'parts': rows
                              .map((r) => formatAmount(r.value, c.currency))
                              .join(' + '),
                          'total': formatAmount(totalCommitted, c.currency),
                        }),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _GuestCard(
            records: c.records,
            currency: c.currency,
            arabic: arabic,
            accent: p.accent,
            primary: p.primary,
          ),
          if (unpaid.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('nextPayment'), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text('${unpaid.first['item'] ?? ''}',
                            style: theme.textTheme.titleMedium),
                      ),
                      Text(
                        formatAmount(c.amountOf(unpaid.first), c.currency),
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatDate(parseDate(unpaid.first['due'])!, arabic)} · '
                    '${dueStateLabel(s, parseDate(unpaid.first['due'])!, clock.now())}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (rows.isEmpty)
            SectionCard(
              child: EmptyState(
                title: s.t('homeEmptyTitle'),
                body: s.t('envelopesBody'),
                icon: Icons.account_balance_wallet_outlined,
              ),
            )
          else
            for (final row in rows) ...[
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(label(row.key),
                              style: theme.textTheme.titleMedium),
                        ),
                        Text(
                          formatAmount(row.value, c.currency),
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        // One meaning per bar: the track is the whole width, and
                        // the fill is the fraction of this category that is paid,
                        // which is what the line under it says. The track used to
                        // be the category's share of the largest one, so a fully
                        // paid small category and a partly paid large one drew the
                        // same shape while the label under both named a fraction.
                        // How big a category is, is already printed as its amount.
                        final total = width;
                        final done = row.value == 0
                            ? 0.0
                            : ((paid[row.key] ?? 0) / row.value) * width;
                        return Stack(
                          children: [
                            Container(
                              height: 12,
                              width: total,
                              decoration: BoxDecoration(
                                color: p.cardDeep,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            Container(
                              height: 12,
                              width: done,
                              decoration: BoxDecoration(
                                color: p.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.t('paidOfShort', {
                        'paid': formatAmount(paid[row.key] ?? 0, c.currency),
                        'total': formatAmount(row.value, c.currency),
                      }),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

/// What one guest costs, and the sentence that makes it honest. The count is a
/// real field the user sets, the money is the catering and venue records they
/// already logged, and the figure is the one divided by the other. Dropping a
/// guest does not drop the deposits, so the line says so instead of quietly
/// showing a smaller number.
class _GuestCard extends StatefulWidget {
  const _GuestCard({
    required this.records,
    required this.currency,
    required this.arabic,
    required this.accent,
    required this.primary,
  });

  final List<Map<String, dynamic>> records;
  final String currency;
  final bool arabic;
  final Color accent;
  final Color primary;

  @override
  State<_GuestCard> createState() => _GuestCardState();
}

class _GuestCardState extends State<_GuestCard> {
  static const _key = 'guests';
  int _guests = 120;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() {
        _guests = prefs.getInt(_key) ?? 120;
        _loaded = true;
      });
    });
  }

  Future<void> _setGuests(int value) async {
    final next = value < 0 ? 0 : value;
    setState(() => _guests = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, next);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final venue = guestSummary(
      widget.records,
      guests: _guests,
      categories: {'catering', 'venue'},
    );
    final everything = guestSummary(
      widget.records,
      guests: _guests,
      categories: widget.records
          .map((r) => '${r['category'] ?? ''}')
          .where((k) => k.isNotEmpty)
          .toSet(),
    );
    final parts = widget.records
        .where((r) => {'catering', 'venue'}.contains('${r['category'] ?? ''}'))
        .map((r) => r['amount'])
        .whereType<num>()
        .where((a) => a > 0)
        .toList();

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.t('costPerGuest'), style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Figure(
                  value: venue.guests <= 0 || venue.committed <= 0
                      ? '—'
                      : formatAmount(venue.perGuest.round(), widget.currency),
                  label: s.t('perGuestVenue'),
                  size: 24,
                  color: widget.accent,
                ),
              ),
              Expanded(
                child: Figure(
                  value: everything.guests <= 0 || everything.committed <= 0
                      ? '—'
                      : formatAmount(everything.perGuest.round(), widget.currency),
                  label: s.t('perGuestAll'),
                  size: 24,
                  color: widget.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(s.t('guestsLabel'), style: theme.textTheme.labelSmall),
              IconButton(
                onPressed: _loaded ? () => _setGuests(_guests - 1) : null,
                icon: const Icon(Icons.remove_circle_outline),
                tooltip: s.t('guestsLabel'),
              ),
              Text('${venue.guests}', style: theme.textTheme.titleMedium),
              IconButton(
                onPressed: _loaded ? () => _setGuests(_guests + 1) : null,
                icon: const Icon(Icons.add_circle_outline),
                tooltip: s.t('guestsLabel'),
              ),
            ],
          ),
          const SizedBox(height: 2),
          if (venue.committed <= 0)
            Text(s.t('guestNoneYet'), style: theme.textTheme.bodySmall)
          else ...[
            Text(
              s.t('guestReconcileVenue', {
                'parts': parts
                    .map((a) => formatAmount(a, widget.currency))
                    .join(' + '),
                'total': formatAmount(venue.committed, widget.currency),
                'guests': '${venue.guests}',
              }),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 2),
            Text(
              s.t('guestReconcileAll', {
                'total': formatAmount(everything.committed, widget.currency),
                'guests': '${everything.guests}',
              }),
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            s.t('perGuestSentence'),
            style: theme.textTheme.bodySmall?.copyWith(color: widget.accent),
          ),
        ],
      ),
    );
  }
}
