import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every value a capture fixture gives a choice field must be an id the spec
/// defines.
///
/// A fixture value that is not an id does not fail anything: the label lookup
/// falls through, the raw key is printed, and the frame ships with a word the app
/// never shows - which is how a pet app's frame printed "groom" in a list of
/// capitalised categories while the app was perfectly correct. The capture is the
/// only place this can happen quietly, so the check lives next to it and reads the
/// same files the capture reads.
void main() {
  test('capture fixtures only use choice ids the spec defines', () {
    final spec = jsonDecode(File('assets/spec.json').readAsStringSync())
        as Map<String, dynamic>;
    final choiceIds = <String, Set<String>>{};
    for (final field in (spec['fields'] as List).cast<Map<String, dynamic>>()) {
      final options = (field['options'] as List?)?.cast<Map<String, dynamic>>();
      if (options == null || options.isEmpty) continue;
      choiceIds['${field['id']}'] = {for (final o in options) '${o['id']}'};
    }
    expect(choiceIds, isNotEmpty, reason: 'the spec should declare choice fields');

    final fixtures = Directory('test')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.contains('shots_test.dart'))
        .toList();
    expect(fixtures, isNotEmpty, reason: 'the capture harnesses should be present');

    final offenders = <String>[];
    for (final file in fixtures) {
      final source = file.readAsStringSync();
      for (final entry in choiceIds.entries) {
        final pattern = RegExp("'${entry.key}': '([^']*)'");
        for (final m in pattern.allMatches(source)) {
          final value = m.group(1)!;
          if (!entry.value.contains(value)) {
            offenders.add('${file.path}: ${entry.key} = "$value" '
                '(spec has ${entry.value.join(", ")})');
          }
        }
      }
    }
    expect(offenders, isEmpty,
        reason: 'these fixture values are not spec ids, so the frame would print '
            'the raw key: ${offenders.join("; ")}');
  });
}
