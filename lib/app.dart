import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/ads/ad_breaks.dart';
import 'core/ads/banner_ad_bar.dart';
import 'core/exit_guard.dart';
import 'core/l10n.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'ui/extra_page.dart';
import 'ui/intro.dart';
import 'ui/library_page.dart';
import 'ui/paywall.dart';
import 'ui/records_page.dart';
import 'ui/settings_page.dart';
import 'ui/signature_page.dart';
import 'ui/tools_page.dart';
import 'ui/widgets.dart';

/// The controller is reachable from every screen and rebuilds its subtree
/// when a record, a setting or a checklist answer changes.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}

class RoidApp extends StatefulWidget {
  const RoidApp({
    super.key,
    required this.controller,
    this.showIntro = false,
    this.onExit,
  });
  final AppController controller;
  final bool showIntro;

  /// Where the double press ends. The app leaves through the platform; a test
  /// passes its own so it can watch the exit instead of ending the runner.
  final VoidCallback? onExit;

  @override
  State<RoidApp> createState() => _RoidAppState();
}

class _RoidAppState extends State<RoidApp> with WidgetsBindingObserver {
  bool _resumed = true;
  late bool _intro = widget.showIntro;
  bool _paywallAfterIntro = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed != _resumed) setState(() => _resumed = resumed);
    // The app-open placement: only a real return earns an ad, and the policy
    // decides what counts as one. Nothing here waits for the ad.
    if (resumed) {
      unawaited(AdBreaks.onResumed());
    } else {
      AdBreaks.policy.noteBackgrounded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return AppScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final language = controller.language;
          final chosen = language == 'system' ? null : Locale(language);
          final arabic = language == 'ar';
          return TickerMode(
            enabled: _resumed,
            child: MaterialApp(
              title: controller.spec.nameEn,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(controller.spec, Brightness.light, arabic: arabic),
              darkTheme: AppTheme.build(controller.spec, Brightness.dark, arabic: arabic),
              locale: chosen,
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              // Above the Navigator, so no screen that can show example
              // figures can be reached without the marker on it.
              builder: (context, child) {
                final c = AppScope.of(context);
                return ColoredBox(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: Column(
                    children: [
                      if (c.exampleActive)
                        SafeArea(bottom: false, child: const ExampleNotice()),
                      Expanded(child: child ?? const SizedBox.shrink()),
                    ],
                  ),
                );
              },
              home: _intro
                  ? IntroPages(
                      onDone: () {
                        setState(() {
                          _intro = false;
                          _paywallAfterIntro = true;
                        });
                        unawaited(_rememberIntroSeen());
                      },
                    )
                  : RootShell(
                      onExit: widget.onExit,
                      showPaywallOnStart: _paywallAfterIntro,
                    ),
            ),
          );
        },
      ),
    );
  }
}

Future<void> _rememberIntroSeen() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('intro_seen', true);
}

class RootShell extends StatefulWidget {
  const RootShell({super.key, this.onExit, this.showPaywallOnStart = false});

  /// See [RoidApp.onExit].
  final VoidCallback? onExit;

  /// True only on the first run, straight after onboarding: the paywall is
  /// shown once there (owner rule), and closing it shows the discount.
  final bool showPaywallOnStart;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (widget.showPaywallOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(showPaywall(context));
      });
    }
  }

  /// The two-second window belongs to the app, not to a screen: switching
  /// tabs and coming back must not count as the first press of a pair.
  final ExitGuard _exitGuard = ExitGuard(now: () => clock.now());

  static const Map<String, Widget> _pages = {
    'records': RecordsPage(),
    'library': LibraryPage(),
    'tools': ToolsPage(),
    'settings': SettingsPage(),
    'signature': SignaturePage(),
    'extra': ExtraPage(),
  };

  static IconData _icon(String id, String signatureIcon, bool selected) {
    switch (id) {
      case 'home':
        return selected ? Icons.space_dashboard : Icons.space_dashboard_outlined;
      case 'records':
        return selected ? Icons.list_alt : Icons.list_alt_outlined;
      case 'library':
        return selected ? Icons.menu_book : Icons.menu_book_outlined;
      case 'tools':
        return selected ? Icons.calculate : Icons.calculate_outlined;
      case 'settings':
        return selected ? Icons.tune : Icons.tune_outlined;
      case 'extra':
        return selected ? Icons.insights : Icons.insights_outlined;
      default:
        switch (signatureIcon) {
          case 'grid':
            return selected ? Icons.grid_on : Icons.grid_on_outlined;
          case 'timeline':
            return selected ? Icons.timeline : Icons.timeline_outlined;
          case 'chart':
            return selected ? Icons.show_chart : Icons.show_chart_outlined;
          case 'calendar':
            return selected ? Icons.calendar_month : Icons.calendar_month_outlined;
          case 'map':
            return selected ? Icons.map : Icons.map_outlined;
          case 'sheet':
            return selected ? Icons.description : Icons.description_outlined;
          case 'envelope':
            return selected ? Icons.account_balance_wallet : Icons.account_balance_wallet_outlined;
          case 'wall':
            return selected ? Icons.view_module : Icons.view_module_outlined;
          case 'pipeline':
            return selected ? Icons.account_tree : Icons.account_tree_outlined;
          default:
            return selected ? Icons.star : Icons.star_outline;
        }
    }
  }

  static String _label(String id, dynamic s) {
    switch (id) {
      case 'home':
        return s.t('tabHome');
      case 'records':
        return s.t('tabRecords');
      case 'library':
        return s.t('tabLibrary');
      case 'tools':
        return s.t('tabTools');
      case 'settings':
        return s.t('tabSettings');
      case 'extra':
        return s.t('tabExtra');
      default:
        return s.t('tabSignature');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final nav = c.spec.nav.isEmpty
        ? const ['signature', 'records', 'library', 'tools', 'settings']
        : c.spec.nav;
    if (_index >= nav.length) _index = 0;
    return PopScope(
      // A key so the guard can be found by a test and by a reader looking for
      // it: the back rule is one object, not a behaviour smeared over screens.
      key: const ValueKey('root-back-guard'),
      // The app owns the back press, so no press can leave by accident and no
      // inner page can be the thing that quits. Inner pages pop one step on
      // their own route; this only ever sees the shell.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _onBack(s);
      },
      child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _index,
                children: [
                  for (final id in nav) _pages[id] ?? _pages[nav.first] ?? const SizedBox.shrink(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The banner sits above the bar, and takes no room at all until an ad
          // fills it: a failed load collapses instead of leaving a grey strip.
          const BannerAdBar(),
          NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              for (final id in nav)
                NavigationDestination(
                  icon: Icon(_icon(id, c.spec.signatureIcon, false)),
                  selectedIcon: Icon(_icon(id, c.spec.signatureIcon, true)),
                  label: _label(id, s),
                ),
            ],
          ),
        ],
      ),
      ),
    );
  }

  /// One back press, decided.
  ///
  /// A press on any other tab goes home and stops there: leaving the app from a
  /// tab the user was reading is the behaviour this replaces. On home the first
  /// press warns and the second within two seconds exits; anything else would
  /// either trap the user or quit on a single stray press.
  void _onBack(L s) {
    if (_index != 0) {
      setState(() => _index = 0);
      _exitGuard.reset();
      return;
    }
    switch (_exitGuard.pressOnHome()) {
      case ExitPress.askedAgain:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(s.t('exitHint')),
            duration: const Duration(seconds: 2),
          ));
      case ExitPress.exit:
        final exit = widget.onExit;
        if (exit != null) {
          exit();
        } else {
          SystemNavigator.pop();
        }
    }
  }
}
