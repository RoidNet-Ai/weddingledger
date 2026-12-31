import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:weddingledger/app.dart';
import 'package:weddingledger/data/store.dart';
import 'package:weddingledger/ui/guests_page.dart';

/// The guest list is the denominator of the app's headline number, so it is
/// stored as people, not as a total typed somewhere else.
void main() {
  late AppController controller;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'intro_seen': true});
    controller = await AppController.load();
  });

  test('a row counts its whole party, and deleting it takes the party with it', () async {
    await controller.saveGuest({'id': 'g1', 'name': 'Family', 'party': 4});
    await controller.saveGuest({'id': 'g2', 'name': 'Friend', 'party': 2});
    // The list is the count while there is a list. It used to be added to a
    // separate number the envelope page kept for itself, which is how one phone
    // came to show 120 guests on one screen and the list's sum on another.
    expect(controller.guestCount, 6);

    await controller.deleteGuest('g1');
    expect(controller.guestCount, 2);
    await controller.deleteGuest('g2');
    expect(controller.guestCount, 120, reason: 'with no list the set number is the count');
  });

  test('editing a row keeps one row', () async {
    await controller.saveGuest({'id': 'g3', 'name': 'Aunt', 'party': 1});
    await controller.saveGuest({'id': 'g3', 'name': 'Aunt', 'party': 3});
    expect(controller.guests.where((g) => g['id'] == 'g3').length, 1);
    expect(controller.guestCount, 3);
    await controller.deleteGuest('g3');
  });

  testWidgets('the screen lists the party size on every row', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await controller.saveGuest({'id': 'g4', 'name': 'Cousin', 'party': 2});
    addTearDown(() => controller.deleteGuest('g4'));

    await tester.pumpWidget(AppScope(
      controller: controller,
      child: const MaterialApp(home: GuestsPage()),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Cousin'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}
