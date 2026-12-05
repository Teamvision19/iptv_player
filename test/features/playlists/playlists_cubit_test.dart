import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/core/result.dart';
import 'package:iptv_player/data/models/models.dart';
import 'package:iptv_player/data/repositories/fakes/fake_repositories.dart';
import 'package:iptv_player/features/playlists/cubit/playlists_cubit.dart';

void main() {
  group('PlaylistsCubit', () {
    late FakePlaylistRepository playlists;
    late PlaylistsCubit cubit;

    setUp(() {
      playlists = FakePlaylistRepository();
      cubit = PlaylistsCubit(playlists);
    });

    tearDown(() async {
      await cubit.close();
    });

    test('initial state is loading=false with empty playlists', () {
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.playlists, isEmpty);
      expect(cubit.state.activeId, isNull);
    });

    test('load() yields seeded p1 playlist in state.playlists', () async {
      await cubit.load();

      expect(cubit.state.playlists, isNotEmpty);
      expect(cubit.state.playlists.any((p) => p.id == 'p1'), isTrue);
    });

    test('select(p1) sets state.activeId == p1', () async {
      await cubit.load();
      await cubit.select('p1');

      expect(cubit.state.activeId, 'p1');
    });
  });

  group('refresh', () {
    test('marks the playlist while it updates, then clears it', () async {
      final content = _GatedContent();
      final cubit = PlaylistsCubit(FakePlaylistRepository(), content);
      await cubit.load();
      final p = cubit.state.playlists.first;

      final done = cubit.refresh(p);
      expect(cubit.state.refreshing, {p.id});
      content.gate.complete(const Ok(null));
      await done;
      expect(cubit.state.refreshing, isEmpty);
      expect(cubit.state.refreshFailed, isEmpty);
      await cubit.close();
    });

    test('records a failure until the next try', () async {
      final content = _GatedContent();
      final cubit = PlaylistsCubit(FakePlaylistRepository(), content);
      await cubit.load();
      final p = cubit.state.playlists.first;

      final done = cubit.refresh(p);
      content.gate.complete(const Err(Failure('down')));
      await done;
      expect(cubit.state.refreshFailed, {p.id});

      content.gate = Completer();
      final again = cubit.refresh(p);
      expect(cubit.state.refreshFailed, isEmpty);
      content.gate.complete(const Ok(null));
      await again;
      await cubit.close();
    });
  });
}

class _GatedContent extends FakeContentRepository {
  Completer<Result<void>> gate = Completer();

  @override
  Future<Result<void>> importPlaylist(Playlist p) => gate.future;
}
