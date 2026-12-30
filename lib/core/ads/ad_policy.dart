/// When a full-screen ad may interrupt the user.
///
/// Pure on purpose: the rules are the part that goes wrong (an ad on every
/// save, an app-open ad after a two-second glance at the notifications), and
/// they can be tested here without an ad SDK, a device or a real clock. The
/// widget layer asks; this answers; nothing in here draws anything.
class AdPolicy {
  AdPolicy({
    required this.now,
    this.minGap = const Duration(minutes: 3),
    this.maxPerSession = 4,
    this.appOpenGap = const Duration(minutes: 4),
    this.appOpenMinBackground = const Duration(seconds: 30),
  });

  /// The clock, injected so a test can move it without waiting.
  final DateTime Function() now;

  /// The shortest time between two full-screen ads of any kind.
  final Duration minGap;

  /// How many full-screen ads one run of the app may show. A cap is what
  /// keeps "at natural breaks" from becoming "constantly".
  final int maxPerSession;

  /// The shortest time between two app-open ads.
  final Duration appOpenGap;

  /// Coming back from a glance at a notification is not a new session, and an
  /// ad for it is the one users describe as a pop-up.
  final Duration appOpenMinBackground;

  int _shown = 0;
  DateTime? _lastShown;
  DateTime? _lastAppOpen;
  DateTime? _backgroundedAt;

  int get shownThisSession => _shown;

  /// A break ad may show: ads are on, the user is not Pro, and neither the
  /// per-session cap nor the gap says no.
  bool canShowBreak({required bool pro, required bool ready, bool capture = false}) {
    if (capture || pro || !ready) return false;
    if (_shown >= maxPerSession) return false;
    final last = _lastShown;
    if (last != null && now().difference(last) < minGap) return false;
    return true;
  }

  /// Called when a full-screen ad was actually shown, not when one was
  /// requested: a load that fails must not spend the user's patience.
  void noteShown() {
    _shown += 1;
    _lastShown = now();
  }

  void noteBackgrounded() {
    _backgroundedAt = now();
  }

  /// An app-open ad may show on return: long enough away to be a real return,
  /// and not twice in the same few minutes.
  bool canShowAppOpen({required bool pro, required bool ready, bool capture = false}) {
    if (capture || pro || !ready) return false;
    final left = _backgroundedAt;
    if (left == null) return false;
    if (now().difference(left) < appOpenMinBackground) return false;
    final last = _lastAppOpen;
    if (last != null && now().difference(last) < appOpenGap) return false;
    return true;
  }

  void noteAppOpen() {
    _lastAppOpen = now();
    _shown += 1;
    _lastShown = now();
    _backgroundedAt = null;
  }

  /// The app came back and no ad was shown: the next return is judged on its
  /// own background time, not on this one.
  void clearBackground() => _backgroundedAt = null;
}
