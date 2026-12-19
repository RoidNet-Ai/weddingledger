import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../ui/record_editor.dart';
import '../ui/widgets.dart';

/// The envelopes: each category as a bar of committed money with the paid
/// part filled in, which is how a wedding budget actually runs out.
/// A due date alone makes the reader do the arithmetic the screen exists to do:
/// whether the payment is late. Today is "today", a future date is "in N days",
/// a past one is "N days overdue", each in the form its count asks for.
String _dueLabel(L s, DateTime due, DateTime now) {
  final d0 = DateTime(due.year, due.month, due.day);
  final t0 = DateTime(now.year, now.month, now.day);
  final days = d0.difference(t0).inDays;
  if (days == 0) return s.t('dueToday');
  return days > 0 ? s.tn('dueInDays', days) : s.tn('dueOverdue', -days);
}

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
    final biggest = rows.isEmpty ? 0 : rows.first.value;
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
                    '${_dueLabel(s, parseDate(unpaid.first['due'])!, DateTime.now())}',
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
                        final total = biggest == 0
                            ? 0.0
                            : (row.value / biggest) * width;
                        final done = row.value == 0
                            ? 0.0
                            : ((paid[row.key] ?? 0) / row.value) * total;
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
