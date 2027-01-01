// Store-art captures, not regression goldens.
//
// These frames feed store/screenshots/tools/render.py. Every frame is the app's
// own widget tree drawn at phone size and written straight to PNG: no painted
// screens, nothing compared by the suite.
//
//   flutter test test/store_shots_test.dart
//
// Records are seeded through the same prefs key the app reads, so the screens
// show filled, believable entries.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:weddingledger/app.dart';
import 'package:weddingledger/core/theme.dart';
import 'package:weddingledger/data/store.dart';
import 'package:weddingledger/ui/guests_page.dart';
import 'package:weddingledger/ui/reports_page.dart';
import 'package:weddingledger/ui/record_editor.dart';
import 'package:weddingledger/ui/intro.dart';
import 'package:weddingledger/ui/library_page.dart';
import 'package:weddingledger/ui/signature_page.dart';
import 'package:weddingledger/ui/tools_page.dart';

/// The instant every frame is drawn at: the day the set was shot. These screens
/// print dates and countdowns, so a capture taken on the wall clock asserts that
/// day - a countdown moves a day per day and the frame goes red with no commit
/// to blame. The harness pins the clock here; lib/ reads it through clock.now().
final DateTime kShotAt = DateTime.utc(2026, 12, 21, 9, 30);

/// A capture test with the clock frozen at [kShotAt] for the whole body, so
/// every date on every frame comes from the pin and not from the runner.
void shotTest(String description, Future<void> Function(WidgetTester tester) body,
    {Timeout? timeout}) {
  testWidgets(description,
      (tester) => withClock(Clock.fixed(kShotAt), () => body(tester)),
      timeout: timeout);
}

const _records = [
  {'item': "Hall deposit", 'category': 'venue', 'amount': 45000, 'due': '2027-03-01', 'paid': true, 'refundable': true, 'note': "Deposit paid; the balance is due on the night."},
  {'item': "Catering, 120 guests", 'category': 'catering', 'amount': 108000, 'due': '2027-05-15', 'paid': false, 'refundable': false, 'note': "Two tastings done, menu signed."},
  {'item': "Photographer, full day", 'category': 'photos', 'amount': 28000, 'due': '2027-04-10', 'paid': true, 'refundable': false, 'note': "Includes the album."},
  {'item': "Bride's dress", 'category': 'attire', 'amount': 18000, 'due': '2027-02-20', 'paid': true, 'refundable': false, 'note': "Two fittings left."},
  {'item': "Groom's suit", 'category': 'attire', 'amount': 6500, 'due': '2027-03-05', 'paid': true, 'refundable': false, 'note': "Alterations included."},
  {'item': "Florist and table decor", 'category': 'decor', 'amount': 14000, 'due': '2027-05-01', 'paid': false, 'refundable': false, 'note': "Sample centrepiece approved."},
  {'item': "Band and DJ", 'category': 'music', 'amount': 22000, 'due': '2027-05-20', 'paid': false, 'refundable': true, 'note': "Deposit refundable until April."},
  {'item': "Invitations and printing", 'category': 'invites', 'amount': 4200, 'due': '2027-01-15', 'paid': true, 'refundable': false, 'note': "120 cards, both languages."},
  {'item': "Wedding cake", 'category': 'catering', 'amount': 5500, 'due': '2027-05-10', 'paid': false, 'refundable': false, 'note': "Three tiers, pistachio."},
  {'item': "The rings", 'category': 'rings', 'amount': 12000, 'due': '2027-02-01', 'paid': true, 'refundable': false, 'note': "Engraved, collected."},
  {'item': "Hair and makeup", 'category': 'other', 'amount': 6000, 'due': '2027-05-25', 'paid': false, 'refundable': false, 'note': "Trial booked for March."},
  {'item': "Guest transport", 'category': 'other', 'amount': 3500, 'due': '2027-05-30', 'paid': false, 'refundable': true, 'note': "Two coaches, refundable until May."},
];

// The same wedding, entered in Arabic.
const _recordsAr = [
  {'item': "عربون القاعة", 'category': 'venue', 'amount': 45000, 'due': '2027-03-01', 'paid': true, 'refundable': true, 'note': "العربون مدفوع، والباقي ليلة الحفل."},
  {'item': "الضيافة، 120 ضيفا", 'category': 'catering', 'amount': 108000, 'due': '2027-05-15', 'paid': false, 'refundable': false, 'note': "تذوقان، والقائمة موقعة."},
  {'item': "مصور يوم كامل", 'category': 'photos', 'amount': 28000, 'due': '2027-04-10', 'paid': true, 'refundable': false, 'note': "يشمل الألبوم."},
  {'item': "فستان العروس", 'category': 'attire', 'amount': 18000, 'due': '2027-02-20', 'paid': true, 'refundable': false, 'note': "بقي قياسان."},
  {'item': "بدلة العريس", 'category': 'attire', 'amount': 6500, 'due': '2027-03-05', 'paid': true, 'refundable': false, 'note': "التعديلات مشمولة."},
  {'item': "الزهور وتنسيق الطاولات", 'category': 'decor', 'amount': 14000, 'due': '2027-05-01', 'paid': false, 'refundable': false, 'note': "تم اعتماد نموذج الطاولة."},
  {'item': "الفرقة والدي جي", 'category': 'music', 'amount': 22000, 'due': '2027-05-20', 'paid': false, 'refundable': true, 'note': "العربون مسترد حتى أبريل."},
  {'item': "الدعوات والطباعة", 'category': 'invites', 'amount': 4200, 'due': '2027-01-15', 'paid': true, 'refundable': false, 'note': "120 بطاقة بلغتين."},
  {'item': "كعكة الزفاف", 'category': 'catering', 'amount': 5500, 'due': '2027-05-10', 'paid': false, 'refundable': false, 'note': "ثلاث طبقات بالفستق."},
  {'item': "الخواتم", 'category': 'rings', 'amount': 12000, 'due': '2027-02-01', 'paid': true, 'refundable': false, 'note': "منقوشة، تم الاستلام."},
  {'item': "الشعر والمكياج", 'category': 'other', 'amount': 6000, 'due': '2027-05-25', 'paid': false, 'refundable': false, 'note': "تجربة في مارس."},
  {'item': "نقل الضيوف", 'category': 'other', 'amount': 3500, 'due': '2027-05-30', 'paid': false, 'refundable': true, 'note': "حافلتان، مسترد حتى مايو."},
];

const _tasks = <String, bool>{
  'a1t1': true,
  'a1t2': true,
  'a2t1': true,
  'a3t1': true,
  'b1t1': true,
  'b1t2': true,
  'b2t1': true,
  'b2t2': true,
  'b3t1': true,
  'c1t1': true,
  'c1t2': true,
  'c1t3': true,
  'c2t1': true,
  'c2t2': true,
  'c3t1': true,
  'c3t2': true,
  'd1t1': true,
  'd2t1': true,
  'd3t1': true,
  'd3t2': true,
  'e1t1': true,
  'e1t2': true,
  'e2t1': true,
  'e2t2': true,
  'e3t1': true,
  'tl1-1': true,
  'tl1-2': true,
  'tl1-3': true,
  'tl2-1': true,
  'tl2-2': true,
  'tl2-3': true,
  'tl3-1': true,
  'tl3-2': true,
  'tl3-3': true,
  'tl4-1': true,
  'tl4-2': true,
  'sc1-1': true,
  'sc2-1': true,
  'sc3-1': true,
  'gl1-1': true,
  'gl2-1': true,
  'af1-1': true,
  'af2-1': true,
  'af3-1': true,
};

/// Where the frames go, found from wherever the test runner starts: the first
/// ancestor that holds a store/ directory. Keeps the captures out of test/.
String captureDir() {
  var d = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (Directory('${d.path}/store').existsSync()) return '${d.path}/store/captures';
    d = d.parent;
  }
  return 'store/captures';
}

Future<void> _loadFonts() async {
  final noto = FontLoader('Noto Sans')
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Bold.ttf'));
  await noto.load();
  final almarai = FontLoader('Almarai')
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Bold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-ExtraBold.ttf'));
  await almarai.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

/// The guest list the frames are drawn with. Thirteen rows, 120 heads, the same
/// 120 the envelope page divides the committed money by: two screens in one set
/// that disagree about how many people are coming is a set that cannot be
/// trusted about anything else.
/// The guest list the frames are drawn with: thirteen households, 120 heads.
/// 120 is not a decoration - the envelope page divides the committed money by
/// this number, so a fixture with a different count would put two different
/// per-guest figures in one set.
const _guestList = [
  {'id': 'g1', 'name': 'Al-Rashid family', 'party': 6},
  {'id': 'g2', 'name': 'Hala and Sami', 'party': 4},
  {'id': 'g3', 'name': 'The Qasim family', 'party': 8},
  {'id': 'g4', 'name': 'Nadia and Omar', 'party': 2},
  {'id': 'g5', 'name': 'The Haddad family', 'party': 7},
  {'id': 'g6', 'name': 'Yusuf and Layla', 'party': 3},
  {'id': 'g7', 'name': 'The Nasser family', 'party': 9},
  {'id': 'g8', 'name': 'Rania and Karim', 'party': 11},
  {'id': 'g9', 'name': 'The Aziz family', 'party': 12},
  {'id': 'g10', 'name': 'Friends from work', 'party': 14},
  {'id': 'g11', 'name': 'The bride cousins', 'party': 16},
  {'id': 'g12', 'name': 'The groom cousins', 'party': 18},
  {'id': 'g13', 'name': 'Neighbours', 'party': 10},
];

const _guestListAr = [
  {'id': 'g1', 'name': 'عائلة الراشد', 'party': 6},
  {'id': 'g2', 'name': 'هالة وسامي', 'party': 4},
  {'id': 'g3', 'name': 'عائلة قاسم', 'party': 8},
  {'id': 'g4', 'name': 'نادية وعمر', 'party': 2},
  {'id': 'g5', 'name': 'عائلة الحداد', 'party': 7},
  {'id': 'g6', 'name': 'يوسف وليلى', 'party': 3},
  {'id': 'g7', 'name': 'عائلة ناصر', 'party': 9},
  {'id': 'g8', 'name': 'رانيا وكريم', 'party': 11},
  {'id': 'g9', 'name': 'عائلة عزيز', 'party': 12},
  {'id': 'g10', 'name': 'أصدقاء العمل', 'party': 14},
  {'id': 'g11', 'name': 'أبناء عمومة العروس', 'party': 16},
  {'id': 'g12', 'name': 'أبناء عمومة العريس', 'party': 18},
  {'id': 'g13', 'name': 'الجيران', 'party': 10},
];

Future<AppController> _boot({required bool arabic}) async {
  SharedPreferences.setMockInitialValues({
    'records': jsonEncode(arabic ? _recordsAr : _records),
    'guest_list': jsonEncode(arabic ? _guestListAr : _guestList),
    // The list carries the 120: a set count here would be added on top of it.
    'guest_count': 0,
    'example_active': false,
    'tasks': jsonEncode(_tasks),
    'intro_seen': true,
    if (arabic) 'language': 'ar',
  });
  return AppController.load();
}

Future<void> _shoot(WidgetTester tester, GlobalKey key, String name) async {
  final path = '${captureDir()}/$name.png';
  // Always write: a helper that returns early when the PNG exists makes a
  // capture run a no-op, and a no-op is indistinguishable from success in the
  // log. The set cannot go stale if it cannot be refreshed.
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}


/// One page on its own, wrapped in the app's scope and theme, the way the home
/// capture does it: a page only reachable by tapping through the shell still has
/// to be photographed as the app draws it.
Future<void> _pumpPage(
  WidgetTester tester,
  AppController controller,
  GlobalKey key,
  Widget page, {
  required bool arabic,
}) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: AppScope(
        controller: controller,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(controller.spec, Brightness.light, arabic: arabic),
          locale: arabic ? const Locale('ar') : const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: page,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  // The test renderer draws shadows as solid shapes by default, which turns a
  // soft button shadow into a black ring. Draw the real shadow.
  debugDisableShadows = false;

  setUpAll(() async {
    Directory(captureDir()).createSync(recursive: true);
    await _loadFonts();
  });

  for (final arabic in [false, true]) {
    final suffix = arabic ? '_ar' : '';

    shotTest('capture ${arabic ? 'ar' : 'en'} tabs', (tester) async {
      debugDisableShadows = false; // real soft shadows, not solid shapes
      addTearDown(() => debugDisableShadows = true);
      // ignore: avoid_print
      debugPrint('BOOT start arabic=\$arabic');
      final controller = await _boot(arabic: arabic);
      debugPrint('BOOT done');
      // Taller than a phone: the lists have room to end above the floating
      // button, and the card bleeds off the bottom of the frame anyway.
      tester.view.physicalSize = const Size(1170, 2900);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: RoidApp(controller: controller)));
      await tester.pump(const Duration(milliseconds: 600));
      debugPrint('PUMPED shell');

      final nav = controller.spec.nav.isEmpty
          ? const ['home', 'records', 'library', 'tools', 'settings']
          : controller.spec.nav;
      for (var i = 0; i < nav.length; i++) {
        if (i > 0) {
          await tester.tap(find.byType(NavigationDestination).at(i));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
        }
        await _shoot(tester, key, 'tab_${nav[i]}$suffix');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }, timeout: const Timeout(Duration(seconds: 60)));

    shotTest('capture ${arabic ? 'ar' : 'en'} home', (tester) async {
      debugDisableShadows = false; // real soft shadows, not solid shapes
      addTearDown(() => debugDisableShadows = true);
      // ignore: avoid_print
      debugPrint('BOOT start arabic=\$arabic');
      final controller = await _boot(arabic: arabic);
      debugPrint('BOOT done');
      // Taller than a phone: the lists have room to end above the floating
      // button, and the card bleeds off the bottom of the frame anyway.
      tester.view.physicalSize = const Size(1170, 2900);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: AppScope(
            controller: controller,
            child: Builder(
              builder: (context) => MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.build(controller.spec, Brightness.light, arabic: arabic),
                locale: arabic ? const Locale('ar') : const Locale('en'),
                supportedLocales: const [Locale('en'), Locale('ar')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: const SignaturePage(),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await _shoot(tester, key, 'home$suffix');
      await tester.pumpWidget(const SizedBox.shrink());
    }, timeout: const Timeout(Duration(seconds: 60)));

    shotTest('capture ${arabic ? 'ar' : 'en'} inner screens', (tester) async {
      // Four pages behind the tab bar: the guest list, the reports, a record open
      // a record open in the editor, and the intro. The set needs ten distinct
      // screens and the tab bar carries five, so these are the rest - real pages
      // with their own content, not one page under five headings.
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      final controller = await _boot(arabic: arabic);
      tester.view.physicalSize = const Size(1170, 2900);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<void> shoot(String name, Widget page) async {
        final key = GlobalKey();
        await _pumpPage(tester, controller, key, page, arabic: arabic);
        await _shoot(tester, key, '$name$suffix');
        await tester.pumpWidget(const SizedBox.shrink());
      }

      // No profile pump: lib/ui/profile_page.dart is the kit's child-profile
      // page, and this app's spec has no profile groups, so it draws an app
      // bar over an empty body. A blank frame is not a screen.
      await shoot('guests', const GuestsPage());
      await shoot('reports', const ReportsPage());
      await shoot('editor',
          RecordEditorPage(
              record: Map<String, dynamic>.from(arabic ? _recordsAr[0] : _records[0])));
      await shoot('intro', IntroPages(onDone: () {}));

      // The tenth tablet screen: a chapter opened, with its questions and two
      // of their answers showing. The library tab is the list of chapters and a
      // chapter open is a different screen - the tablet set needs a tenth that
      // is not the intro. The longest chapter is used, with the first two
      // answers open, so the frame carries the answers and not just five titles.
      final chapter = controller.content.chapters.reduce(
          (a, b) => a.items.length >= b.items.length ? a : b);
      final chapterKey = GlobalKey();
      await _pumpPage(tester, controller, chapterKey, ChapterPage(chapter: chapter),
          arabic: arabic);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byType(ExpansionTile).at(i));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      await _shoot(tester, chapterKey, 'chapter$suffix');
      await tester.pumpWidget(const SizedBox.shrink());

      // The tenth screen: one of the three calculators, with its own inputs and
      // its own result. The Budget tab is a list of three, so a capture of the
      // tab is not a capture of any of them.
      final leftTool = controller.spec.tools.firstWhere((t) => t.id == 'left');
      final calcKey = GlobalKey();
      await _pumpPage(tester, controller, calcKey, ToolPage(tool: leftTool), arabic: arabic);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '300000');
      await tester.pump();
      await tester.enterText(fields.at(1), '272700');
      await tester.pump(const Duration(milliseconds: 600));
      // A store frame shows a page, not a text cursor: the field is typed into
      // to reach a realistic state, then let go before the shot.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 200));
      await _shoot(tester, calcKey, 'calculator$suffix');
      await tester.pumpWidget(const SizedBox.shrink());
    }, timeout: const Timeout(Duration(seconds: 120)));
  }
}
