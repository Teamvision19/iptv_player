import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/core/di/injection.dart';
import 'package:iptv_player/core/theme/app_palette.dart';
import 'package:iptv_player/core/theme/app_theme.dart';
import 'package:iptv_player/core/widgets/content_rail.dart';
import 'package:iptv_player/core/widgets/focusable_button.dart';
import 'package:iptv_player/core/widgets/poster_card.dart';
import 'package:iptv_player/data/models/models.dart';
import 'package:iptv_player/data/repositories/fakes/fake_repositories.dart';
import 'package:iptv_player/data/repositories/repositories.dart';
import 'package:iptv_player/features/home/home_screen.dart';
import 'package:iptv_player/l10n/generated/app_localizations.dart';

import '../../support/fake_hydrated_storage.dart';

Widget _buildTestApp({
  void Function(VodItem)? onOpenMovie,
  void Function(Series)? onOpenSeries,
  VoidCallback? onAddPlaylist,
  void Function(VodItem)? onPlayMovie,
}) {
  return MaterialApp(
    theme: buildTheme(
      palette: AppPalette.standard,
      hyperlegible: false,
      rtl: false,
    ),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: HomeScreen(
      onOpenMovie: onOpenMovie ?? (_) {},
      onOpenSeries: onOpenSeries ?? (_) {},
      onAddPlaylist: onAddPlaylist ?? () {},
      onPlayMovie: onPlayMovie,
    ),
  );
}

/// Pump the widget and suppress layout-overflow FlutterErrors.
Future<void> _pumpAndIgnoreOverflow(WidgetTester tester, Widget widget) async {
  final previousHandler = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    if (details.exceptionAsString().contains('overflowed')) return;
    previousHandler?.call(details);
  };
  await tester.pumpWidget(widget);
  await tester.pumpAndSettle();
  FlutterError.onError = previousHandler;
}

void main() {
  setUp(() async {
    installFakeHydratedStorage();
    await configureDependencies();
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('HomeScreen renders a movie title from fakes', (tester) async {
    await _pumpAndIgnoreOverflow(tester, _buildTestApp());

    final titleFinder = find.textContaining(
      RegExp('The Signal|Dune'),
      skipOffstage: false,
    );
    expect(titleFinder, findsAtLeastNWidgets(1));
  });

  testWidgets('HomeScreen renders Movies rail', (tester) async {
    await _pumpAndIgnoreOverflow(tester, _buildTestApp());

    expect(find.text('Movies', skipOffstage: false), findsAtLeastNWidgets(1));
  });

  testWidgets('HomeScreen renders Series rail', (tester) async {
    await _pumpAndIgnoreOverflow(tester, _buildTestApp());

    expect(find.text('Series', skipOffstage: false), findsAtLeastNWidgets(1));
  });

  testWidgets('HomeScreen does NOT render Live TV rail', (tester) async {
    await _pumpAndIgnoreOverflow(tester, _buildTestApp());

    // The Live TV rail has title 'Live' (from l10n.live).
    // We use skipOffstage: false to catch rails that are scrolled offscreen.
    expect(find.text('Live', skipOffstage: false), findsNothing);
  });

  testWidgets('banner Play plays; More Info opens details', (tester) async {
    VodItem? played;
    VodItem? opened;
    await _pumpAndIgnoreOverflow(
      tester,
      _buildTestApp(
        onPlayMovie: (m) => played = m,
        onOpenMovie: (m) => opened = m,
      ),
    );

    await tester.tap(find.text('Play').first);
    await tester.pump();
    expect(played, isNotNull);
    expect(opened, isNull);

    await tester.tap(find.text('More Info').first);
    await tester.pump();
    expect(opened, played);
  });

  testWidgets('HomeScreen hero Play button has autofocus: true', (
    tester,
  ) async {
    await _pumpAndIgnoreOverflow(tester, _buildTestApp());

    // The hero's Play FocusableButton should have autofocus.
    final playBtns = find.byWidgetPredicate(
      (w) => w is FocusableButton && w.autofocus == true,
      skipOffstage: false,
    );
    // At least one autofocused FocusableButton must exist.
    expect(playBtns, findsAtLeastNWidgets(1));
  });

  test('banner movie: has artwork, changes by day, same all day', () {
    VodItem m(String id, {bool art = true}) => VodItem(
      id: id,
      playlistId: 'p1',
      title: id,
      streamUrl: 'http://x/$id',
      posterUrl: art ? 'http://x/$id.jpg' : null,
    );
    final movies = [m('a', art: false), m('b'), m('c'), m('d')];
    final morning = featuredMovie(movies, DateTime(2026, 12, 4, 8));
    expect(morning.posterUrl, isNotNull);
    expect(featuredMovie(movies, DateTime(2026, 12, 4, 23)), morning);
    final week = {
      for (var d = 1; d <= 7; d++) featuredMovie(movies, DateTime(2026, 12, d)),
    };
    expect(week.length, 3);
    expect(featuredMovie([m('a', art: false)], DateTime(2026)).id, 'a');
  });

  testWidgets('Continue Watching skips items gone from the playlist', (
    tester,
  ) async {
    final playback = sl<PlaybackRepository>();
    for (final key in ['movie:m2', 'movie:gone']) {
      await playback.saveProgress(
        WatchProgress(
          itemKey: key,
          playlistId: 'p1',
          kind: MediaKind.movie,
          positionSec: 600,
          durationSec: 6000,
          updatedAt: DateTime(2026, 12, 4),
        ),
      );
    }
    await _pumpAndIgnoreOverflow(tester, _buildTestApp());

    expect(find.text('Continue Watching'), findsOneWidget);
    expect(find.text('movie:gone'), findsNothing);
  });

  testWidgets('holding a Continue Watching card asks, then removes it', (
    tester,
  ) async {
    await sl<PlaybackRepository>().saveProgress(
      WatchProgress(
        itemKey: 'movie:m2',
        playlistId: 'p1',
        kind: MediaKind.movie,
        positionSec: 600,
        durationSec: 6000,
        updatedAt: DateTime(2026, 12, 4),
      ),
    );
    await _pumpAndIgnoreOverflow(tester, _buildTestApp());
    final cwCard = find.byWidgetPredicate(
      (w) => w is PosterCard && w.onLongPress != null,
    );
    expect(cwCard, findsOneWidget);

    await tester.longPress(cwCard);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(cwCard, findsOneWidget);

    await tester.longPress(cwCard);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from Continue Watching').last);
    await tester.pumpAndSettle();
    expect(cwCard, findsNothing);
  });

  testWidgets('Movies rail stops at kHomeRailLimit cards', (tester) async {
    sl.unregister<ContentRepository>();
    sl.registerSingleton<ContentRepository>(_ManyMovies());

    await _pumpAndIgnoreOverflow(tester, _buildTestApp());

    final rail = tester.widget<ContentRail>(
      find.widgetWithText(ContentRail, 'Movies'),
    );
    expect(rail.items, hasLength(kHomeRailLimit));
  });
}

class _ManyMovies extends FakeContentRepository {
  @override
  Stream<List<VodItem>> movies(String playlistId) => Stream.value([
    for (var i = 0; i < 100; i++)
      VodItem(
        id: 'm$i',
        playlistId: playlistId,
        title: 'Movie $i',
        streamUrl: 'http://x/$i',
      ),
  ]);
}
