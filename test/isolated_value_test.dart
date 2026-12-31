// The settings page prints values that are not Arabic prose - a version, a
// package name, a currency code - inside an Arabic paragraph. The bidi algorithm
// reorders a Latin run whose separators are neutral, so "1.0.1" printed as
// "10.1" in the Arabic settings frame Musa reviewed on 2027-01-01.
//
// The fix is one isolate around the value, applied in FactRow so every value on
// that page is covered rather than the one that was reported. This test pins the
// mechanism: the isolate is there for Latin values, absent for Arabic prose, and
// the characters it uses are the ones the bidi algorithm reads as an isolate.
import 'package:flutter_test/flutter_test.dart';
import 'package:weddingledger/ui/widgets.dart';

void main() {
  test('a Latin value is wrapped in an LTR isolate', () {
    final out = isolatedValue('1.0.1');
    expect(out.startsWith('\u2066'), isTrue, reason: 'left-to-right isolate');
    expect(out.endsWith('\u2069'), isTrue, reason: 'pop directional isolate');
    expect(out.contains('1.0.1'), isTrue, reason: 'the value itself is unchanged');
  });

  test('a package name is isolated the same way', () {
    expect(isolatedValue('com.roidnet.weddingledger'), '\u2066com.roidnet.weddingledger\u2069');
  });

  test('Arabic prose is left alone', () {
    expect(isolatedValue('الإصدار'), 'الإصدار');
  });

  test('an empty value stays empty rather than becoming a pair of isolates', () {
    expect(isolatedValue(''), '');
  });

  test('a mixed value keeps its Arabic and is not isolated as a whole', () {
    // A sentence with a number in it is prose: the isolate would force the whole
    // line left-to-right and break the Arabic around it.
    expect(isolatedValue('النسخة 1.0.1 متاحة'), 'النسخة 1.0.1 متاحة');
  });
}
