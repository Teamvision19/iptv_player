import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Visible text comes from AppLocalizations: a hard-coded string stays
/// English when the app is in Arabic.
void main() {
  test('screens show no hard-coded English text', () {
    final pattern = RegExp(
      r'''(Text\(\s*|label: |message: |tooltip: |title: )'[A-Z][a-z]''',
    );
    final hits = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.contains('/generated/') ||
          f.path.contains('/fakes/') ||
          f.path.endsWith('.g.dart')) {
        continue;
      }
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (pattern.hasMatch(lines[i])) hits.add('${f.path}:${i + 1}');
      }
    }
    expect(hits, isEmpty);
  });
}
