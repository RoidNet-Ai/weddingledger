import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/ads/ad_breaks.dart';
import '../core/billing.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../report/export.dart';
import 'paywall.dart';
import 'guests_page.dart';
import 'native_ad_card.dart';
import 'reports_page.dart';
import 'record_editor.dart';
import 'record_view.dart';
import 'widgets.dart';

class RecordsPage extends StatefulWidget {
  const RecordsPage({super.key});

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  String _query = '';
  String _filter = 'all';
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);

    final choiceField = c.spec.fields.where((f) => f.isChoice).firstOrNull;
    final all = c.sortedRecords;
    final filtered = all.where((record) {
      if (_filter != 'all' && choiceField != null) {
        if ('${record[choiceField.id] ?? ''}' != _filter) return false;
      }
      if (_query.trim().isEmpty) return true;
      final needle = _query.trim().toLowerCase();
      for (final field in c.spec.fields) {
        final value = '${record[field.id] ?? ''}'.toLowerCase();
        if (value.contains(needle)) return true;
      }
      return false;
    }).toList();

    final total = filtered.fold<num>(0, (sum, r) => sum + c.amountOf(r));
    // Committed money is what counts; pending money is real but not yet part of
    // the total, which is the promise a ledger makes. With no commit field the
    // two are the same and nothing changes.
    final commitField = c.spec.record.commitField;
    final committed = commitField.isEmpty
        ? total
        : filtered
            .where((r) => r[commitField] == true)
            .fold<num>(0, (sum, r) => sum + c.amountOf(r));
    final pending = total - committed;
    final hasMoney = c.spec.record.amountField.isNotEmpty;

    Future<void> export({required bool pdf}) async {
      setState(() => _busy = true);
      try {
        final file = pdf ? await buildPdfReport(c, filtered) : await buildCsvReport(c, filtered);
        if (file == null) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.t('exportFailed'))),
          );
          return;
        }
        await shareFile(file, subject: c.spec.name(c.arabic));
        // The report has left the app: the next thing the user sees is a
        // break, not a dialog on top of the sheet they just used.
        unawaited(AdBreaks.showInterstitial());
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () async {
          final navigator = Navigator.of(context);
          if (c.atFreeLimit) {
            await showPaywall(context);
            return;
          }
          final saved = await navigator.push<bool>(
            MaterialPageRoute<bool>(builder: (_) => const RecordEditorPage()),
          );
          // A finished record is a natural break: the user has closed a task,
          // not been interrupted in the middle of one.
          if (saved == true) unawaited(AdBreaks.showInterstitial());
        },
        icon: const Icon(Icons.add),
        label: Text(s.t('addRecord')),
      ),
      body: fabSafeBody(Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                PageHeader(
                  kicker: s.t('yourRecords'),
                  title: s.t('tabRecords'),
                  // The count is the list's count, so it counts what the
                  // list shows. It used to count every record and then sit
                  // beside a filter that showed fewer, and the total card
                  // carried a second pill with the filtered number: two
                  // counts on one screen, one of them wrong.
                  trailing: Pill(
                    text: s.tn('recordsCount', filtered.length),
                    tone: PillTone.quiet,
                  ),
                ),
                const SizedBox(height: 12),
                // The guest list is the denominator of the cost per guest, so
                // it is one tap from the money rather than buried in settings.
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const GuestsPage()),
                      ),
                      icon: const Icon(Icons.groups_outlined, size: 20),
                      label: Text(s.t('guestsTotal', {'count': '${c.guestCount}'})),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const ReportsPage()),
                      ),
                      icon: const Icon(Icons.insights_outlined, size: 20),
                      label: Text(s.t('reportsTitle')),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: s.t('searchHint'),
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                if (choiceField != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(
                        label: s.t('filterAll'),
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      for (final option in choiceField.options)
                        _FilterChip(
                          label: option.label(c.arabic),
                          selected: _filter == option.id,
                          onTap: () => setState(() => _filter = option.id),
                        ),
                    ],
                  ),
                const SizedBox(height: 14),
                if (hasMoney && filtered.isNotEmpty)
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // No count pill here. The header already carries the
                        // number of records on the screen, and this card is
                        // the money: the same count twice, one screen apart,
                        // read as two different figures because they sat in
                        // two different shapes.
                        Figure(
                          value: formatAmount(committed, c.currency,
                              arabic: c.arabic),
                          label: s.t('total'),
                        ),
                        if (pending != 0) ...[
                          const SizedBox(height: 8),
                          Text(
                            s.t('pendingMoney', {
                              'amount': formatAmount(pending, c.currency,
                                  arabic: c.arabic),
                            }),
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: p.accent),
                          ),
                        ],
                      ],
                    ),
                  ),
                // No summary card when the app keeps no money: the header
                // pill is already the count, and a card whose whole content is
                // that count printed it a second time.
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  SectionCard(
                    child: EmptyState(
                      title: all.isEmpty ? s.t('noRecordsTitle') : s.t('searchEmpty'),
                      body: all.isEmpty
                          ? s.t('noRecordsBody')
                          : s.t('searchEmptyBody'),
                      icon: all.isEmpty ? Icons.inbox_outlined : Icons.search_off,
                    ),
                  )
                else
                  SectionCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Column(
                      children: [
                        for (final record in filtered)
                          RecordTile(
                            record: record,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => RecordEditorPage(record: record),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                const NativeAdCard(),
                const _RewardedOfferCard(),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => export(pdf: false),
                        icon: const Icon(Icons.table_chart_outlined, size: 20),
                        label: Text(s.t('exportCsv')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => export(pdf: true),
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                        label: Text(s.t('exportPdf')),
                      ),
                    ),
                  ],
                ),
                if (hasMoney && c.records.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  SectionCard(
                    title: s.t('byGroup'),
                    child: Column(
                      children: [
                        for (final entry in c.groupTotals().entries)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _groupLabel(c, entry.key),
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // The group's total shrinks inside its own
                                // share instead of squeezing the group's name
                                // out of the row.
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 120),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Text(
                                      formatAmount(entry.value, c.currency,
                                          arabic: c.arabic),
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        color: p.primary,
                                      ),
                                    ),
                                  ),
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
          ),
        ],
      ),
    ));
  }
}

/// The words for a group total's key. The totals are keyed by what is stored -
/// an option id when the group is a choice - so this is the one place a key
/// becomes something to read, and an id with no option falls back to "None"
/// rather than printing itself.
String _groupLabel(AppController c, String key) {
  if (key.isEmpty) return c.strings.t('none');
  final label = c.spec.choiceText(c.spec.record.groupField, key, c.arabic);
  return label.isEmpty ? c.strings.t('none') : label;
}

/// The rewarded placement, offered before the free tier runs out rather than
/// after it blocks something: a user who is about to hit the limit can trade
/// one short ad for more room, and a user who is not near it is not asked.
class _RewardedOfferCard extends StatefulWidget {
  const _RewardedOfferCard();

  @override
  State<_RewardedOfferCard> createState() => _RewardedOfferCardState();
}

class _RewardedOfferCardState extends State<_RewardedOfferCard> {
  static const int _grant = 10;
  bool _busy = false;

  Future<void> _watch(AppController c) async {
    setState(() => _busy = true);
    final earned = await AdBreaks.showRewarded();
    if (!mounted) return;
    setState(() => _busy = false);
    final s = c.strings;
    if (earned) {
      c.grantBonusRecords(_grant);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('rewardedEarned', {'count': '$_grant'}))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('rewardedNone'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: Billing.isPro,
      builder: (context, pro, _) {
        // Visible well before the free limit runs out (owner rule), from
        // half the limit, while there is something left to buy with it.
        final near = c.records.length >= c.spec.freeLimit ~/ 2;
        if (pro || !near || c.records.length < c.bonusRecords) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('rewardedTitle', {'count': '$_grant'}),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(s.t('rewardedBody', {'count': '$_grant'}),
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: _busy ? null : () => _watch(c),
                  child: Text(s.t('rewardedCta')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? p.primary : p.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? p.primary : p.line),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: selected ? Colors.white : p.ink,
            ),
          ),
        ),
      ),
    );
  }
}
