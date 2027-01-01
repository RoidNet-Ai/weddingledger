import 'package:flutter_test/flutter_test.dart';

import 'package:weddingledger/core/remaining_breakdown.dart';

/// The invariant Musa asked for on #39: the breakdown under the calculator's
/// result has to add up to the total it explains. A test that the card renders
/// would pass while the numbers disagreed; this one fails on the drift.
void main() {
  Map<String, dynamic> row(String group, num amount, bool done) => {
        'group': group,
        'amount': amount,
        'done': done,
      };

  RemainingBreakdown build(List<Map<String, dynamic>> records) =>
      RemainingBreakdown.from(
        records: records,
        amountOf: (r) => r['amount'] as num,
        isDone: (r) => r['done'] == true,
        groupField: 'group',
        noneKey: 'none',
      );

  test('the parts add up to the total', () {
    final b = build([
      row('venue', 120000, true),
      row('catering', 90000, false),
      row('photo', 40000, false),
      row('dress', 22700, true),
    ]);
    expect(b.committed, 272700);
    expect(b.paid, 142700);
    expect(b.unpaid, 130000);
    expect(b.paid + b.unpaid, b.committed);
    final summed = b.lines.fold<num>(0, (sum, line) => sum + line.committed);
    expect(summed, b.committed, reason: 'the categories must sum to the total');
  });

  test('the walk from the budget to the remainder holds end to end', () {
    // Musa's sentence ties the breakdown to the remainder on screen. Rather
    // than choose which noun «المتبقي» means, the whole chain is asserted: the
    // categories explain the committed total, and the committed total plus the
    // remainder accounts for the budget the person typed in.
    const budget = 300000;
    final b = build([
      row('venue', 120000, true),
      row('catering', 90000, false),
      row('photo', 40000, false),
      row('dress', 22700, true),
    ]);
    final remainder = b.remainderFrom(budget);
    expect(remainder, 27300);
    final summed = b.lines.fold<num>(0, (sum, line) => sum + line.committed);
    expect(summed, b.committed);
    expect(b.committed + remainder, budget);
    expect(summed + remainder, budget);
  });

  test('the field the calculator opens with is the records total', () {
    // Musa's point on #39: a hand-typed committed figure over a breakdown read
    // from the records is two numbers that can disagree on one page, so the
    // field is prefilled with this and stays editable.
    final records = [
      row('venue', 120000, true),
      row('catering', 90000, false),
      row('photo', 40000, false),
      row('dress', 22700, true),
    ];
    final total = RemainingBreakdown.totalOf(records, (r) => r['amount'] as num);
    expect(total, 272700);
    expect(total, build(records).committed);
  });

  test('a line carries its own paid and unpaid parts', () {
    final b = build([
      row('venue', 120000, true),
      row('venue', 30000, false),
    ]);
    expect(b.lines.length, 1);
    expect(b.lines.single.committed, 150000);
    expect(b.lines.single.paid, 120000);
    expect(b.lines.single.unpaid, 30000);
  });

  test('a record with no category still lands on one line', () {
    final b = build([
      row('', 5000, false),
      row('  ', 2500, true),
    ]);
    expect(b.lines.length, 1);
    expect(b.lines.single.key, 'none');
    expect(b.lines.single.committed, 7500);
    expect(b.paid + b.unpaid, 7500);
  });
}
