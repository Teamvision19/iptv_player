import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/core/a11y/accessibility_cubit.dart';
import 'package:iptv_player/core/a11y/accessibility_settings.dart';

import '../../support/fake_hydrated_storage.dart';

void main() {
  setUp(installFakeHydratedStorage);

  blocTest<AccessibilityCubit, AccessibilitySettings>(
    'toggleHighContrast flips the flag',
    build: AccessibilityCubit.new,
    act: (c) => c.toggleHighContrast(),
    expect: () => [const AccessibilitySettings(highContrast: true)],
  );

  blocTest<AccessibilityCubit, AccessibilitySettings>(
    'setTextScale updates scale',
    build: AccessibilityCubit.new,
    act: (c) => c.setTextScale(1.5),
    expect: () => [const AccessibilitySettings(textScale: 1.5)],
  );
}
