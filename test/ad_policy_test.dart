import 'package:flutter_test/flutter_test.dart';

import 'package:weddingledger/core/ads/ad_policy.dart';

/// The rules that decide when an ad may interrupt. No SDK, no device, no real
/// clock: an ad that shows too often is the failure mode, and it is a policy
/// bug long before it is a rendering one.
void main() {
  late DateTime at;
  late AdPolicy policy;

  setUp(() {
    at = DateTime(2026, 12, 30, 20, 0, 0);
    policy = AdPolicy(
      now: () => at,
      minGap: const Duration(minutes: 3),
      maxPerSession: 2,
      appOpenGap: const Duration(minutes: 4),
      appOpenMinBackground: const Duration(seconds: 30),
    );
  });

  test('a break needs ads on, a free user and a gap since the last one', () {
    expect(policy.canShowBreak(pro: false, ready: true), isTrue);
    expect(policy.canShowBreak(pro: true, ready: true), isFalse);
    expect(policy.canShowBreak(pro: false, ready: false), isFalse);
    expect(policy.canShowBreak(pro: false, ready: true, capture: true), isFalse);

    policy.noteShown();
    expect(policy.canShowBreak(pro: false, ready: true), isFalse,
        reason: 'two breaks in the same minute is a pop-up, not a break');

    at = at.add(const Duration(minutes: 3, seconds: 1));
    expect(policy.canShowBreak(pro: false, ready: true), isTrue);
  });

  test('a session has a cap even when the gaps are respected', () {
    policy.noteShown();
    at = at.add(const Duration(minutes: 5));
    policy.noteShown();
    at = at.add(const Duration(minutes: 5));
    expect(policy.canShowBreak(pro: false, ready: true), isFalse);
    expect(policy.shownThisSession, 2);
  });

  test('an app-open ad needs a real return, not a glance', () {
    expect(policy.canShowAppOpen(pro: false, ready: true), isFalse,
        reason: 'a cold start is not a return');

    policy.noteBackgrounded();
    at = at.add(const Duration(seconds: 10));
    expect(policy.canShowAppOpen(pro: false, ready: true), isFalse);

    at = at.add(const Duration(seconds: 25));
    expect(policy.canShowAppOpen(pro: false, ready: true), isTrue);

    policy.noteAppOpen();
    policy.noteBackgrounded();
    at = at.add(const Duration(seconds: 60));
    expect(policy.canShowAppOpen(pro: false, ready: true), isFalse,
        reason: 'the same few minutes must not carry two full-screen ads');
  });

  test('an ad that failed to show does not spend the session cap', () {
    expect(policy.shownThisSession, 0);
    policy.noteShown();
    expect(policy.shownThisSession, 1);
  });
}
