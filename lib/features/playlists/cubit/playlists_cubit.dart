import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';

// ── State ──────────────────────────────────────────────────────────────────

class PlaylistsState extends Equatable {
  final List<Playlist> playlists;
  final String? activeId;
  final bool loading;

  /// Playlists being re-imported now, and those whose last refresh failed.
  final Set<String> refreshing;
  final Set<String> refreshFailed;

  const PlaylistsState({
    this.playlists = const [],
    this.activeId,
    this.loading = false,
    this.refreshing = const {},
    this.refreshFailed = const {},
  });

  static const _absent = Object();

  PlaylistsState copyWith({
    List<Playlist>? playlists,
    Object? activeId = _absent,
    bool? loading,
    Set<String>? refreshing,
    Set<String>? refreshFailed,
  }) {
    return PlaylistsState(
      playlists: playlists ?? this.playlists,
      activeId: activeId == _absent ? this.activeId : activeId as String?,
      loading: loading ?? this.loading,
      refreshing: refreshing ?? this.refreshing,
      refreshFailed: refreshFailed ?? this.refreshFailed,
    );
  }

  @override
  List<Object?> get props => [
    playlists,
    activeId,
    loading,
    refreshing,
    refreshFailed,
  ];
}

// ── Cubit ──────────────────────────────────────────────────────────────────

class PlaylistsCubit extends Cubit<PlaylistsState> {
  final PlaylistRepository _playlists;
  final ContentRepository? _content;

  PlaylistsCubit(this._playlists, [this._content])
    : super(const PlaylistsState());

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    final result = await _playlists.all();
    String? activeId;
    // get active from stream (first value)
    await _playlists.active().first.then((p) => activeId = p?.id);
    result.when(
      ok: (list) => emit(PlaylistsState(playlists: list, activeId: activeId)),
      err: (f) => emit(state.copyWith(loading: false)),
    );
  }

  Future<void> select(String id) async {
    await _playlists.setActive(id);
    emit(state.copyWith(activeId: id));
  }

  Future<void> delete(String id) async {
    await _playlists.remove(id);
    await load();
  }

  /// Re-imports [p] from its source now.
  Future<void> refresh(Playlist p) async {
    final content = _content;
    if (content == null || state.refreshing.contains(p.id)) return;
    emit(
      state.copyWith(
        refreshing: {...state.refreshing, p.id},
        refreshFailed: {...state.refreshFailed}..remove(p.id),
      ),
    );
    final result = await content.importPlaylist(p);
    if (isClosed) return;
    final failed = result.when(ok: (_) => false, err: (_) => true);
    emit(
      state.copyWith(
        refreshing: {...state.refreshing}..remove(p.id),
        refreshFailed: failed
            ? {...state.refreshFailed, p.id}
            : state.refreshFailed,
      ),
    );
    if (failed) return;
    // Quietly: load() would swap the list for a spinner.
    final list = await _playlists.all();
    if (isClosed) return;
    list.when(
      ok: (l) => emit(state.copyWith(playlists: l)),
      err: (_) {},
    );
  }
}
