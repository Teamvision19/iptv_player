import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/core/theme/app_typography.dart';

void main() {
  test('text theme sets foreground color on body and headline', () {
    final t = buildTextTheme(
      fg: const Color(0xFFFFFFFF),
      dim: const Color(0xFF888888),
      hyperlegible: false,
      rtl: false,
    );
    expect(t.bodyLarge!.color, const Color(0xFFFFFFFF));
    expect(t.headlineMedium!.color, const Color(0xFFFFFFFF));
    expect(t.bodyMedium!.color, const Color(0xFF888888));
  });

  test('headline uses a bold weight', () {
    final t = buildTextTheme(
      fg: Colors.white,
      dim: Colors.grey,
      hyperlegible: false,
      rtl: false,
    );
    expect(t.headlineMedium!.fontWeight, FontWeight.w800);
  });

  test('rtl uses the Arabic family, hyperlegible overrides to Atkinson', () {
    final ar = buildTextTheme(
      fg: Colors.white,
      dim: Colors.grey,
      hyperlegible: false,
      rtl: true,
    );
    expect(ar.bodyLarge!.fontFamily, 'IBMPlexSansArabic');
    final hl = buildTextTheme(
      fg: Colors.white,
      dim: Colors.grey,
      hyperlegible: true,
      rtl: true,
    );
    expect(hl.bodyLarge!.fontFamily, 'AtkinsonHyperlegible');
  });

  test('every text style the app uses is defined in the type scale', () {
    // An undefined slot falls back to Material's default size without the
    // bundled font (the home banner title rendered in the system font).
    final t = buildTextTheme(
      fg: Colors.white,
      dim: Colors.grey,
      hyperlegible: false,
      rtl: false,
    );
    final slots = <String, TextStyle?>{
      'displayLarge': t.displayLarge,
      'displayMedium': t.displayMedium,
      'displaySmall': t.displaySmall,
      'headlineLarge': t.headlineLarge,
      'headlineMedium': t.headlineMedium,
      'headlineSmall': t.headlineSmall,
      'titleLarge': t.titleLarge,
      'titleMedium': t.titleMedium,
      'titleSmall': t.titleSmall,
      'bodyLarge': t.bodyLarge,
      'bodyMedium': t.bodyMedium,
      'bodySmall': t.bodySmall,
      'labelLarge': t.labelLarge,
      'labelMedium': t.labelMedium,
      'labelSmall': t.labelSmall,
    };
    final used = <String>{};
    final pattern = RegExp(r'textTheme\??\.(\w+)');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      for (final m in pattern.allMatches(f.readAsStringSync())) {
        if (slots.containsKey(m.group(1))) used.add(m.group(1)!);
      }
    }
    expect(used, isNotEmpty);
    for (final slot in used) {
      expect(slots[slot]?.fontFamily, isNotNull, reason: '$slot is undefined');
    }
  });
}
