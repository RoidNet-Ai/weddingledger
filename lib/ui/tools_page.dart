import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/remaining_breakdown.dart';
import '../core/theme.dart';
import '../data/spec.dart';
import '../data/store.dart';
import 'widgets.dart';

class ToolsPage extends StatelessWidget {
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        PageHeader(
          kicker: s.t('toolsTitle'),
          title: s.t('tabTools'),
          subtitle: s.t('toolsIntro'),
        ),
        const SizedBox(height: 16),
        if (c.spec.tools.isEmpty)
          SectionCard(
            child: EmptyState(
              title: s.t('toolsTitle'),
              body: s.t('toolsIntro'),
              icon: Icons.calculate_outlined,
            ),
          )
        else
          for (final tool in c.spec.tools) ...[
            SectionCard(
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ToolPage(tool: tool)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.calculate_outlined, color: p.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tool.title(arabic), style: theme.textTheme.titleMedium),
                          if (tool.body(arabic).isNotEmpty) ...[
                            const SizedBox(height: 3),
                            // The whole sentence: a calculator that explains
                            // itself in a line the reader cannot finish is a
                            // calculator they have to guess at.
                            Text(
                              tool.body(arabic),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: p.inkSoft),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        // Musa's ruling on #39: a small card from the records themselves, not a
        // budget field - the app stores no budget and a wedding budget is not a
        // month. Nothing new is stored here.
        if (c.spec.tools.isNotEmpty) ...[
          const SizedBox(height: 4),
          RemainingCard(
            breakdown: RemainingBreakdown.from(
              records: c.records,
              amountOf: c.amountOf,
              isDone: c.isDone,
              groupField: c.spec.record.groupField,
              noneKey: s.t('none'),
            ),
            arabic: arabic,
            currency: c.currency,
            label: (key) => key,
            categories: false,
          ),
        ],
      ],
    );
  }
}

class ToolPage extends StatefulWidget {
  const ToolPage({super.key, required this.tool});
  final ToolSpec tool;

  @override
  State<ToolPage> createState() => _ToolPageState();
}

class _ToolPageState extends State<ToolPage> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, DateTime> _dates = {};
  final Map<String, String> _choices = {};

  @override
  void initState() {
    super.initState();
    for (final input in widget.tool.inputs) {
      if (input.type == 'number') {
        _controllers[input.id] = TextEditingController();
      } else if (input.type == 'choice') {
        _choices[input.id] =
            input.options.isNotEmpty ? input.options.first.id : '';
      } else if (input.type == 'date') {
        _dates[input.id] = clock.now();
      }
    }
  }

  bool _prefilled = false;
  bool _userEdited = false;
  AppController? _watching;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilled) return;
    _prefilled = true;
    if (widget.tool.id == 'left') {
      _watching = AppScope.of(context);
      _watching!.addListener(_onRecordsChanged);
    }
    // The committed field opens on the records' own total, and stays editable:
    // a figure typed by hand over a breakdown read from the records is two
    // numbers that can disagree on the same page. The card below says where the
    // breakdown comes from, so an edited figure is still readable.
    if (widget.tool.id != 'left') return;
    final c = AppScope.of(context);
    final total = RemainingBreakdown.totalOf(c.records, c.amountOf);
    for (final input in widget.tool.inputs) {
      final field = _controllers[input.id];
      if (field != null && input.id == 'committed' && field.text.isEmpty) {
        field.text = total == 0 ? '' : groupDigits(total.toStringAsFixed(0));
      }
    }
  }

  /// The records changed while this page was open. A figure the person typed is
  /// theirs and stays; a figure we filled is ours and follows the records. Fill
  /// once on open is not enough on its own - it leaves a stale total on screen
  /// if a record is added in another tab - and filling on every rebuild is
  /// worse, because it pulls the number out from under someone mid-edit.
  void _onRecordsChanged() {
    if (_userEdited || !mounted) return;
    final c = _watching;
    if (c == null) return;
    final total = RemainingBreakdown.totalOf(c.records, c.amountOf);
    final field = _controllers['committed'];
    if (field != null && total > 0) {
      final next = groupDigits(total.toStringAsFixed(0));
      if (field.text != next) {
        field.text = next;
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _watching?.removeListener(_onRecordsChanged);
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _number(String id) {
    // The field groups as it is typed, so the separators come out before the
    // number is parsed - the same rule the record editor saves by.
    final raw = (_controllers[id]?.text ?? '').replaceAll(RegExp(r'[^0-9.-]'), '');
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  double? _choiceValue(String id) {
    final value = _choices[id];
    if (value == null) return null;
    return double.tryParse(value);
  }

  ({double? value, String suffix}) _compute() {
    final tool = widget.tool;
    final numbers = [
      for (final input in tool.inputs)
        input.type == 'choice' ? _choiceValue(input.id) : _number(input.id),
    ];
    final allPresent = numbers.every((n) => n != null);
    if (!allPresent) return (value: null, suffix: '');
    final values = numbers.cast<double>();
    double value;
    switch (tool.formula) {
      case 'multiply':
        value = values.fold<double>(1, (a, b) => a * b) * tool.factor;
      case 'percent':
        value = values.length >= 2 ? values[0] * values[1] / 100 : values[0];
      case 'divide':
        value = values.length >= 2 && values[1] != 0
            ? values[0] / values[1]
            : 0;
      case 'subtract':
        value = values.length > 1
            ? values[0] - values.skip(1).fold<double>(0, (a, b) => a + b)
            : values[0];
      case 'yield':
        value = values.length >= 2 && values[1] != 0
            ? values[0] / values[1] * 100
            : 0;
      case 'daysBetween':
        final first = _dates[tool.inputs[0].id];
        final second = _dates[tool.inputs[1].id];
        value = (first != null && second != null)
            ? second.difference(first).inDays.toDouble()
            : 0;
      default:
        value = values.fold<double>(0, (a, b) => a + b) * tool.factor;
    }
    return (value: value, suffix: tool.unit);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;
    final tool = widget.tool;
    final computed = _compute();

    String formatted(double value) {
      if (tool.unit == 'money') return formatAmount(value, c.currency, arabic: arabic);
      if (tool.unit == 'days') return '${value.round()} ${s.t('days')}';
      return value == value.roundToDouble()
          ? value.toStringAsFixed(0)
          : value.toStringAsFixed(2);
    }

    return Scaffold(
      appBar: AppBar(title: Text(tool.title(arabic))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          if (tool.body(arabic).isNotEmpty)
            Text(tool.body(arabic), style: theme.textTheme.bodyLarge),
          const SizedBox(height: 16),
          for (final input in tool.inputs) ...[
            if (input.type == 'number')
              TextField(
                controller: _controllers[input.id],
                keyboardType: TextInputType.number,
                // The result goes through formatAmount, so the field a person
                // types into has to group too or the screen shows two formats.
                inputFormatters: const [GroupedNumberFormatter()],
                onChanged: (_) {
                  if (input.id == 'committed') _userEdited = true;
                  setState(() {});
                },
                decoration: InputDecoration(labelText: input.label(arabic)),
              )
            else if (input.type == 'choice')
              DropdownButtonFormField<String>(
                initialValue: _choices[input.id],
                decoration: InputDecoration(labelText: input.label(arabic)),
                items: [
                  for (final option in input.options)
                    DropdownMenuItem(
                      value: option.id,
                      child: Text(option.label(arabic)),
                    ),
                ],
                onChanged: (value) => setState(() => _choices[input.id] = value ?? ''),
              )
            else
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _dates[input.id] ?? clock.now(),
                    firstDate: DateTime(clock.now().year - 10),
                    lastDate: DateTime(clock.now().year + 10),
                  );
                  if (picked != null) setState(() => _dates[input.id] = picked);
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: input.label(arabic),
                    suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
                  ),
                  child: Text(
                    formatDate(_dates[input.id] ?? clock.now(), arabic),
                  ),
                ),
              ),
            const SizedBox(height: 14),
          ],
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tool.resultLabel(arabic), style: theme.textTheme.bodySmall),
                const SizedBox(height: 6),
                Text(
                  computed.value == null
                      ? s.t('inputsMissing')
                      : formatted(computed.value!),
                  style: theme.textTheme.headlineMedium?.copyWith(color: p.primary),
                ),
              ],
            ),
          ),
          if (tool.id == 'left') ...[
            const SizedBox(height: 14),
            RemainingCard(
              breakdown: RemainingBreakdown.from(
                records: c.records,
                amountOf: c.amountOf,
                isDone: c.isDone,
                groupField: c.spec.record.groupField,
                noneKey: s.t('none'),
              ),
              arabic: arabic,
              currency: c.currency,
              label: (key) {
                final field = c.spec.field(c.spec.record.groupField);
                if (field == null) return key;
                for (final option in field.options) {
                  if (option.id == key) return option.label(arabic);
                }
                return key;
              },
            ),
          ],
          if (tool.note(arabic).isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(tool.note(arabic), style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// The breakdown under the calculator's result: what the committed money is
/// made of, read from the records the app already holds.
///
/// Musa's ruling on #39 asked for this under the result rather than as a new
/// screen, because the reader of that calculator is asking one question and the
/// answer is only trustworthy if it shows its parts. Nothing here computes a
/// new figure: paid and unpaid are the app's own done flag, and the category
/// lines are the same amounts grouped.
class RemainingCard extends StatelessWidget {
  const RemainingCard({
    super.key,
    required this.breakdown,
    required this.arabic,
    required this.currency,
    required this.label,
    this.categories = true,
  });

  final RemainingBreakdown breakdown;
  final bool arabic;
  final String currency;
  final String Function(String) label;

  /// The tools page carries the three totals only: a category list there would
  /// repeat the reports tab and bury the point, which is what the calculators
  /// start from.
  final bool categories;

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty) {
      // A simple empty state rather than a row of zeros: a card of zeros reads
      // as a wedding with no costs, which is not what an empty list means.
      final strings = AppScope.of(context).strings;
      return SectionCard(
        child: Text(strings.t('recordsEmptyTotals'),
            style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    final s = AppScope.of(context).strings;
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    String money(num value) => formatAmount(value, currency, arabic: arabic);

    Widget line(String name, String amount, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: strong
                      ? theme.textTheme.titleSmall
                      : theme.textTheme.bodyMedium,
                ),
              ),
              Text(
                amount,
                style: (strong
                        ? theme.textTheme.titleSmall
                        : theme.textTheme.bodyMedium)
                    ?.copyWith(color: strong ? p.primary : null),
              ),
            ],
          ),
        );

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.t('breakdownTitle'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          line(s.t('recordsTotalLabel'), money(breakdown.committed)),
          const SizedBox(height: 4),
          line(s.t('paidLabel'), money(breakdown.paid), strong: true),
          line(s.t('unpaidLabel'), money(breakdown.unpaid), strong: true),
          if (categories) ...[
            const SizedBox(height: 6),
            const Divider(height: 1),
            const SizedBox(height: 6),
            for (final row in breakdown.lines)
              line(label(row.key), money(row.committed)),
          ],
        ],
      ),
    );
  }
}
