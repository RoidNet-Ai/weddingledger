/// What a back press on the home tab should do.
enum ExitPress {
  /// The guard is now armed: say "press again to exit" and stay in the app.
  askedAgain,

  /// The second press inside the window: leave.
  exit,
}

/// The double-press exit rule, on its own so it can be tested without a
/// widget tree and without waiting two real seconds.
///
/// The rule the app promises: on the home tab the first press warns and stays,
/// the second press within [window] exits. Any other press (a tab, a page) is
/// not this object's business and must call [reset] instead, because a press
/// that navigated is not the first half of an exit.
class ExitGuard {
  ExitGuard({
    required this.now,
    this.window = const Duration(seconds: 2),
  });

  /// The clock, injected so a test can move it without waiting two seconds.
  final DateTime Function() now;
  final Duration window;

  DateTime? _armedAt;

  /// True between the first press and the second one.
  bool get armed => _armedAt != null;

  /// The first press arms the guard and asks again; the second inside the
  /// window exits. A second press after the window is a first press again:
  /// the user has read the message, forgotten it, and pressing back twice
  /// slowly must not quit the app by accident.
  ExitPress pressOnHome() {
    final at = now();
    final armedAt = _armedAt;
    if (armedAt != null && at.difference(armedAt) <= window) {
      _armedAt = null;
      return ExitPress.exit;
    }
    _armedAt = at;
    return ExitPress.askedAgain;
  }

  /// A press that did something else: switched to home from a tab, or popped
  /// an inner page. The next home press starts the pair again.
  void reset() => _armedAt = null;
}
