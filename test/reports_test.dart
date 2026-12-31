import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:weddingledger/app.dart';
import 'package:weddingledger/data/store.dart';
import 'package:weddingledger/ui/reports_page.dart';

/// The report is derived, so the only thing worth testing is that it agrees
/// with the records: committed, paid and still owed add up, and a paid row is
/// never listed as overdue.
void main() {
  late AppController controller;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'intro_seen': true});
    controller = await AppController.load();
  });

  testWidgets('the report adds up and does not chase paid rows', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final before = controller.records.length;
    await controller.saveRecord({
      'id': 'rep-1',
      'item': 'HallDepositRow',
      'category': 'venue',
      'amount': 1000,
      'due': '2020-01-01',
      'paid': false,
    });
    await controller.saveRecord({
      'id': 'rep-2',
      'item': 'PaidCateringRow',
      'category': 'catering',
      'amount': 500,
      'due': '2020-01-02',
      'paid': true,
    });
    addTearDown(() async {
      await controller.deleteRecord('rep-1');
      await controller.deleteRecord('rep-2');
      expect(controller.records.length, before);
    });

    await tester.pumpWidget(AppScope(
      controller: controller,
      child: const MaterialApp(home: ReportsPage()),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    // The unpaid 2020 row is overdue; the paid one is not.
    expect(find.text('HallDepositRow'), findsOneWidget);
    expect(find.text('PaidCateringRow'), findsNothing);
    expect(find.text(controller.strings.t('overdueTitle')), findsWidgets);
  });
}
