import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/app.dart';
import 'package:iptv_player/core/di/injection.dart';
import 'package:iptv_player/core/i18n/locale_cubit.dart';

import 'support/fake_hydrated_storage.dart';

void main() {
  setUp(() async {
    installFakeHydratedStorage();
    await sl.reset();
    await configureDependencies();
  });

  testWidgets('app boots to the home branch', (tester) async {
    await tester.pumpWidget(const NoorApp());
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('Material widgets find their strings in Arabic', (tester) async {
    await tester.pumpWidget(const NoorApp());
    await tester.pumpAndSettle();
    final el = tester.element(find.byType(Scaffold).first);
    el.read<LocaleCubit>().setArabic();
    await tester.pumpAndSettle();

    final ctx = tester.element(find.byType(Scaffold).first);
    // AppBar, BackButton and dialogs read these; missing ones threw.
    expect(MaterialLocalizations.of(ctx).backButtonTooltip, isNotEmpty);
    expect(tester.takeException(), isNull);
  });
}
