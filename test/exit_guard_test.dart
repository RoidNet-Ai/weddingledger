import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:weddingledger/app.dart';
import 'package:weddingledger/core/exit_guard.dart';
import 'package:weddingledger/data/store.dart';

/// The double-press exit, at three levels: the rule, the app, and the source.
///
/// The third one is the guard the brief asks for. A widget test proves the
/// behaviour of the tree it is given; it says nothing about a commit that
/// deletes the PopScope and leaves the handler behind, because the handler is
/// then unreachable and every test that calls it still passes. So the source is
/// read and the wiring asserted: remove the guard and the build goes red.
void main() {
  group('ExitGuard', () {
    test('the first press asks, the second inside the window exits', () {
      var at = DateTime(2026, 12, 30, 20, 0, 0);
      final guard = ExitGuard(now: () => at);

      expect(guard.pressOnHome(), ExitPress.askedAgain);
      expect(guard.armed, isTrue);
      at = at.add(const Duration(milliseconds: 900));
      expect(guard.pressOnHome(), ExitPress.exit);
      expect(guard.armed, isFalse);
    });

    test('a second press after the window is a first press again', () {
      var at = DateTime(2026, 12, 30, 20, 0, 0);
      final guard = ExitGuard(now: () => at);

      expect(guard.pressOnHome(), ExitPress.askedAgain);
      at = at.add(const Duration(seconds: 3));
      expect(guard.pressOnHome(), ExitPress.askedAgain);
      at = at.add(const Duration(milliseconds: 500));
      expect(guard.pressOnHome(), ExitPress.exit);
    });

    test('a press that navigated is not half an exit', () {
      var at = DateTime(2026, 12, 30, 20, 0, 0);
      final guard = ExitGuard(now: () => at);

      expect(guard.pressOnHome(), ExitPress.askedAgain);
      guard.reset();
      at = at.add(const Duration(milliseconds: 300));
      expect(guard.pressOnHome(), ExitPress.askedAgain);
    });
  });

  group('the app', () {
    late AppController controller;

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({'intro_seen': true});
      controller = await AppController.load();
    });

    testWidgets('back on the home tab warns once, then leaves', (tester) async {
      var exits = 0;
      await tester.pumpWidget(RoidApp(
        controller: controller,
        onExit: () => exits += 1,
      ));
      await tester.pump(const Duration(milliseconds: 400));

      final guard = tester.widget<PopScope>(
        find.byKey(const ValueKey('root-back-guard')),
      );
      expect(guard.canPop, isFalse, reason: 'the shell must own the back press');

      guard.onPopInvokedWithResult!(false, null);
      await tester.pump();
      expect(exits, 0, reason: 'the first press stays in the app');
      expect(
        find.text(controller.strings.t('exitHint')),
        findsOneWidget,
        reason: 'the first press has to say what the second one does',
      );

      guard.onPopInvokedWithResult!(false, null);
      await tester.pump();
      expect(exits, 1);
    });

    testWidgets('back from another tab goes home and does not leave', (tester) async {
      var exits = 0;
      await tester.pumpWidget(RoidApp(
        controller: controller,
        onExit: () => exits += 1,
      ));
      await tester.pump(const Duration(milliseconds: 400));

      final nav = controller.spec.nav;
      expect(nav.length, greaterThan(1));
      await tester.tap(find.byType(NavigationDestination).at(1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);

      final guard = tester.widget<PopScope>(
        find.byKey(const ValueKey('root-back-guard')),
      );
      guard.onPopInvokedWithResult!(false, null);
      await tester.pump();
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 0);
      expect(exits, 0);
      expect(find.text(controller.strings.t('exitHint')), findsNothing);
    });
  });

  test('the shell still wires the guard', () {
    final source = File('lib/app.dart').readAsStringSync();
    expect(source.contains("ValueKey('root-back-guard')"), isTrue,
        reason: 'the guard is one identifiable object');
    expect(source.contains('canPop: false'), isTrue,
        reason: 'without it the platform leaves the app on the first press');
    expect(source.contains('onPopInvokedWithResult'), isTrue);
    expect(source.contains('_exitGuard.pressOnHome()'), isTrue,
        reason: 'the two-second rule has to be the app\'s, not a screen\'s');
    expect(source.contains("s.t('exitHint')"), isTrue,
        reason: 'a guard that leaves silently is a crash to the user');
    expect(source.contains('ExitPress.exit'), isTrue);
  });
}
