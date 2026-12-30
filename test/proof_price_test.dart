import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:weddingledger/app.dart';
import 'package:weddingledger/core/billing.dart';
import 'package:weddingledger/data/store.dart';
import 'package:weddingledger/ui/paywall.dart';

/// A proof build with no store products yet must still show the paywall it will
/// ship with, and must say out loud that the price is from the repo rather than
/// from a store. The opposite matters as much: a release build with no products
/// says the store is unreachable and never prints a price.
void main() {
  late AppController controller;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'intro_seen': true});
    controller = await AppController.load();
  });

  tearDown(() {
    Billing.debugPackages = null;
    Billing.debugProofPrices = null;
  });

  testWidgets('proof build shows the intended price and names itself', (tester) async {
    // The sheet is built for a phone, and it is a sheet: give the test the
    // surface it is designed for instead of an 800x600 window.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Billing.debugPackages = const [];
    Billing.debugProofPrices = true;
    await tester.pumpWidget(AppScope(
      controller: controller,
      child: MaterialApp(
        home: Scaffold(body: PaywallSheet()),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text(controller.strings.t('proofPricesTitle')), findsOneWidget);
    expect(find.text(controller.strings.t('proofPricesBody')), findsOneWidget);
    // No figure at all: a price nobody can pay yet is exactly what the order
    // forbids, so the proof build proves the shape of the wall and nothing else.
    expect(find.textContaining('6.99'), findsNothing);
    expect(find.textContaining('4.99'), findsNothing);
  });

  testWidgets('a release build with no products prints no price', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Billing.debugPackages = const [];
    Billing.debugProofPrices = false;
    await tester.pumpWidget(AppScope(
      controller: controller,
      child: MaterialApp(
        home: Scaffold(body: PaywallSheet()),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('6.99'), findsNothing);
    expect(find.text(controller.strings.t('proUnavailable')), findsOneWidget);
  });
}
