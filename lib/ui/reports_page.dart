import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'widgets.dart';

/// The money, in one place, read-only.
///
/// The list tab answers "what did I enter"; this answers "where do we stand".
/// Four numbers and two lists, all of them derived from the same records the
/// rest of the app writes, so nothing here can disagree with the list.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;

    final amountField = c.spec.record.amountField;
    final commitField = c.spec.record.commitField;
    final doneField = c.spec.record.doneField;
    final dateField = c.spec.record.dateField;

    num total = 0;
    num paid = 0;
    for (final r in c.records) {
      final amount = c.amountOf(r);
      if (amount <= 0) continue;
      final committed = commitField.isEmpty || r[commitField] == true;
      if (committed) total += amount;
      if (r[doneField] == true) paid += amount;
    }
    final remaining = total - paid;

    final today = DateTime(clock.now().year, clock.now().month, clock.now().day);
    final upcoming = <Map<String, dynamic>>[];
    final overdue = <Map<String, dynamic>>[];
    for (final r in c.records) {
      if (r[doneField] == true) continue;
      final raw = '${r[dateField] ?? ''}';
      final due = DateTime.tryParse(raw);
      if (due == null) continue;
      final day = DateTime(due.year, due.month, due.day);
      if (day.isBefore(today)) {
        overdue.add(r);
      } else {
        upcoming.add(r);
      }
    }
    DateTime? dueOf(Map<String, dynamic> r) => DateTime.tryParse('${r[dateField] ?? ''}');
    upcoming.sort((a, b) => (dueOf(a) ?? today).compareTo(dueOf(b) ?? today));
    overdue.sort((a, b) => (dueOf(a) ?? today).compareTo(dueOf(b) ?? today));

    String money(num v) => formatAmount(v, c.currency, arabic: arabic);
    String dueLabel(DateTime due) {
      final day = DateTime(due.year, due.month, due.day);
      final diff = day.difference(today).inDays;
      if (diff == 0) return s.t('dueToday');
      if (diff > 0) return s.tn('dueInDays', diff, {'n': '$diff'});
      return s.t('overdue');
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.t('reportsTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Figure(
                        value: money(total),
                        label: s.find('committed') ?? s.t('total'),
                      ),
                    ),
                    Expanded(
                      child: Figure(
                        value: money(paid),
                        label: s.t('paidLabel'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Figure(
                        value: money(remaining),
                        label: s.find('stillOwed') ?? s.t('total'),
                      ),
                    ),
                    Expanded(
                      child: Figure(
                        value: money(c.guestCount == 0 ? 0 : total / c.guestCount),
                        label: s.find('perGuestLabel') ?? s.t('costPerGuest'),
                      ),
                    ),
                  ],
                ),
                if (c.guestCount == 0) ...[
                  const SizedBox(height: 10),
                  Text(
                    s.find('guestNoneYet') ?? s.t('guestsEmptyBody'),
                    style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (overdue.isNotEmpty) ...[
            SectionCard(
              title: s.t('overdueTitle'),
              child: Column(
                children: [
                  for (final r in overdue.take(5))
                    _DueRow(
                      title: '${r[c.spec.record.titleField] ?? ''}',
                      amount: money(c.amountOf(r)),
                      when: dueLabel(dueOf(r) ?? today),
                      tone: p.accent,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          SectionCard(
            title: s.find('nextPayment') ?? s.t('upcomingTitle'),
            child: upcoming.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(s.t('nothingDue'), style: theme.textTheme.bodyMedium),
                  )
                : Column(
                    children: [
                      for (final r in upcoming.take(6))
                        _DueRow(
                          title: '${r[c.spec.record.titleField] ?? ''}',
                          amount: money(c.amountOf(r)),
                          when: dueLabel(dueOf(r) ?? today),
                          tone: p.primary,
                        ),
                    ],
                  ),
          ),
          if (amountField.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionCard(
              title: s.find('byGroup') ?? s.t('byGroup'),
              child: Column(
                children: [
                  for (final entry in c.groupTotals().entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.spec.choiceText(c.spec.record.groupField, entry.key, arabic).isEmpty
                                  ? s.t('none')
                                  : c.spec.choiceText(
                                      c.spec.record.groupField, entry.key, arabic),
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            money(entry.value),
                            style: theme.textTheme.titleMedium?.copyWith(color: p.primary),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DueRow extends StatelessWidget {
  const _DueRow({
    required this.title,
    required this.amount,
    required this.when,
    required this.tone,
  });

  final String title;
  final String amount;
  final String when;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyLarge),
                Text(when, style: theme.textTheme.bodySmall?.copyWith(color: tone)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(amount, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}
