import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:weddingledger/data/store.dart';
import 'package:weddingledger/ui/record_editor.dart';
import 'package:weddingledger/ui/widgets.dart';

// The guard for two defects the store set found:
//
//   1. the guest list and the guest count shared one prefs key, so the first
//      guest added made the envelope page read a JSON list as an int and throw,
//      while the reports page divided by zero;
//   2. an amount was printed two ways: "$45,000" on the pages and "$45000" in
//      the field a person types it into.
//
// Both are cheap to reintroduce and invisible until someone looks at a screen,
// which is why they get a test rather than a note.

void main() {
  // AppController.load reads the spec and the content pack from the asset
  // bundle, which needs the binding before the first test touches it.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the first guest does not take the envelope count with it', () async {
    SharedPreferences.setMockInitialValues({});
    final c = await AppController.load();

    expect(c.guestCount, 120, reason: 'the app opens on its worked example');

    await c.saveGuest({'id': 'g1', 'name': 'Al-Rashid family', 'party': 6});

    expect(c.guestCount, 6, reason: 'the list is the count once there is a list');
  });

  test('the list and the count are stored under separate keys', () async {
    SharedPreferences.setMockInitialValues({'guest_count': 0});
    final c = await AppController.load();
    await c.saveGuest({'id': 'g1', 'name': 'Hala and Sami', 'party': 4});

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('guest_list'), isNotNull);
    expect(prefs.getInt('guests'), isNull, reason: 'nothing writes an int to the list key any more');

    final reloaded = await AppController.load();
    expect(reloaded.guestCount, 4, reason: 'the count comes back from the list after a restart');
  });

  test('the count set by hand survives while there is no list', () async {
    SharedPreferences.setMockInitialValues({});
    final c = await AppController.load();
    await c.setGuestCount(80);

    final reloaded = await AppController.load();
    expect(reloaded.guestCount, 80);
  });

  test('an amount is printed one way everywhere', () {
    expect(formatAmount(45000, 'USD'), r'$45,000');
    expect(formatAmount(272700, 'USD'), r'$272,700');
    expect(formatAmount(45000, 'USD', arabic: true), contains('45,000'));
    expect(formatAmount(45000, 'USD'), isNot(contains('45000')));
  });

  test('the caret stays where the person is typing', () {
    const formatter = GroupedNumberFormatter();

    // Typing a digit at the end of a grouped value: the caret ends up after the
    // digit just typed, not back at the start of the field.
    var out = formatter.formatEditUpdate(
      const TextEditingValue(text: '45,00', selection: TextSelection.collapsed(offset: 5)),
      const TextEditingValue(text: '45,000', selection: TextSelection.collapsed(offset: 6)),
    );
    expect(out.text, '45,000');
    expect(out.selection.baseOffset, 6);

    // Typing in the middle: one digit added after the 1, and the caret stays
    // after that digit even though a comma was inserted ahead of it.
    out = formatter.formatEditUpdate(
      const TextEditingValue(text: '1,234', selection: TextSelection.collapsed(offset: 1)),
      const TextEditingValue(text: '19,234', selection: TextSelection.collapsed(offset: 2)),
    );
    expect(out.text, '19,234');
    expect(out.selection.baseOffset, 2);
  });

  test('deleting a digit does not put it back', () {
    const formatter = GroupedNumberFormatter();
    // Backspace on the last digit of 45,000: the field must show 4,500, not
    // 45,000 again with the caret in the wrong place.
    final out = formatter.formatEditUpdate(
      const TextEditingValue(text: '45,000', selection: TextSelection.collapsed(offset: 6)),
      const TextEditingValue(text: '45,00', selection: TextSelection.collapsed(offset: 5)),
    );
    expect(out.text, '4,500');
    expect(out.selection.baseOffset, 5);
  });

  test('a typed amount is grouped as it is typed', () {
    const formatter = GroupedNumberFormatter();
    final out = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '45000'),
    );
    expect(out.text, '45,000');
    expect(
      formatter.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '1,234,567')).text,
      '1,234,567',
      reason: 're-formatting what is already grouped must not double the commas',
    );
  });

  test('a list stored under the old shared key moves to its own key', () async {
    SharedPreferences.setMockInitialValues({
      'guests': jsonEncode([
        {'id': 'old1', 'name': 'Family from the old build', 'party': 5},
        {'id': 'old2', 'name': 'Cousin from the old build', 'party': 2},
      ]),
    });
    final c = await AppController.load();
    final prefs = await SharedPreferences.getInstance();

    expect(c.guestCount, 7, reason: 'the old list still counts after the update');
    expect(prefs.getString('guest_list'), isNotNull);
    expect(prefs.get('guests'), isNull, reason: 'the shared key is gone once it has been read');
  });

  test('a number stored under the old shared key moves to the count key', () async {
    SharedPreferences.setMockInitialValues({'guests': 140});
    final c = await AppController.load();
    final prefs = await SharedPreferences.getInstance();

    expect(c.guestCount, 140, reason: 'the number a person set survives the update');
    expect(prefs.getInt('guest_count'), 140);
    expect(prefs.get('guests'), isNull);
  });

  test('a value the app never wrote is treated as absent, not as a crash', () async {
    SharedPreferences.setMockInitialValues({'guests': 'half a write'});
    final c = await AppController.load();

    expect(c.guestCount, 120, reason: 'an unreadable old value leaves the app on its default');
    expect(c.guests, isEmpty);
  });

  test('a stale old key never overwrites a key that already exists', () async {
    SharedPreferences.setMockInitialValues({
      'guests': 999,
      'guest_count': 90,
      'guest_list': jsonEncode([
        {'id': 'new1', 'name': 'Already migrated', 'party': 8},
      ]),
    });
    final c = await AppController.load();
    final prefs = await SharedPreferences.getInstance();

    expect(c.guestCount, 8, reason: 'the list that is already there is the truth');
    expect(prefs.get('guests'), isNull, reason: 'the stale key goes');
  });
}
