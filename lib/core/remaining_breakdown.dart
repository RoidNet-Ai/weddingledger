/// What the money on the calculator is made of, from records the app holds.
///
/// Musa's ruling on #39: under the calculator's result, show the amount broken
/// into what is paid and what is not, and the categories it is spread across.
/// Display only - no new arithmetic that changes a number - and the parts have
/// to add up to the total above them. That last part is the test, because a
/// breakdown that drifts from the figure it explains is worse than no breakdown.
class BreakdownLine {
  const BreakdownLine({
    required this.key,
    required this.committed,
    required this.paid,
  });

  /// The category id, or the app's "none" label for a record with no category.
  final String key;
  final num committed;
  final num paid;

  num get unpaid => committed - paid;
}

class RemainingBreakdown {
  const RemainingBreakdown({
    required this.lines,
    required this.paid,
    required this.unpaid,
  });

  final List<BreakdownLine> lines;
  final num paid;
  final num unpaid;

  num get committed => paid + unpaid;

  bool get isEmpty => lines.isEmpty;

  /// The remainder the calculator shows for a given budget. Kept here so the
  /// walk can be asserted end to end: the parts explain the committed total,
  /// and the committed total plus this remainder accounts for the budget.
  num remainderFrom(num budget) => budget - committed;

  /// The committed total in the records, which is what the calculator's field is
  /// filled with when it opens. Kept here so the field and the card below it
  /// cannot compute the same total two ways - Musa's point on #39: a hand-typed
  /// figure over a breakdown read from the records is two numbers that can
  /// disagree on one page.
  static num totalOf(
    List<Map<String, dynamic>> records,
    num Function(Map<String, dynamic>) amountOf,
  ) =>
      records.fold<num>(0, (sum, record) => sum + amountOf(record));

  /// One pass over the records. Committed is every row that counts; paid is the
  /// rows the app already marks done, so the split is read, not recomputed.
  static RemainingBreakdown from({
    required List<Map<String, dynamic>> records,
    required num Function(Map<String, dynamic>) amountOf,
    required bool Function(Map<String, dynamic>) isDone,
    required String groupField,
    required String noneKey,
  }) {
    final committed = <String, num>{};
    final paidBy = <String, num>{};
    num paid = 0;
    num unpaid = 0;
    for (final record in records) {
      final raw = groupField.isEmpty ? '' : '${record[groupField] ?? ''}'.trim();
      final key = raw.isEmpty ? noneKey : raw;
      final amount = amountOf(record);
      committed[key] = (committed[key] ?? 0) + amount;
      if (isDone(record)) {
        paidBy[key] = (paidBy[key] ?? 0) + amount;
        paid += amount;
      } else {
        unpaid += amount;
      }
    }
    final lines = [
      for (final entry in committed.entries)
        BreakdownLine(
          key: entry.key,
          committed: entry.value,
          paid: paidBy[entry.key] ?? 0,
        ),
    ]..sort((a, b) => b.committed.compareTo(a.committed));
    return RemainingBreakdown(lines: lines, paid: paid, unpaid: unpaid);
  }
}
