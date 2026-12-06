import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../logging/app_logger.dart';
import '../../features/details/details_screen.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/grid/cubit/grid_cubit.dart';
import '../../features/grid/grid_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/import/import_screen.dart';
import '../../features/live/live_screen.dart';
import '../../features/live/multi_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/player/player_screen.dart';
import '../../features/player/video_controller.dart';
import '../../features/playlists/playlists_screen.dart';
import '../../features/search/cubit/search_cubit.dart';
import '../../features/search/search_screen.dart';
import '../../features/logs/logs_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../l10n/generated/app_localizations.dart';
import '../di/injection.dart';
import '../widgets/adaptive_shell.dart';

class PlayerQueueItem {
  final String itemKey, url, title;
  final String? subtitle;
  final String? recentKey;

  const PlayerQueueItem({
    required this.itemKey,
    required this.url,
    required this.title,
    this.subtitle,
    this.recentKey,
  });
}

class PlayerArgs {
  final String itemKey, url, title;
  final String? subtitle;
  final MediaKind kind;
  final String playlistId;
  final String? recentKey;
  final List<PlayerQueueItem>? queue;
  final int queueIndex;

  const PlayerArgs({
    required this.itemKey,
    required this.url,
    required this.title,
    this.subtitle,
    required this.kind,
    required this.playlistId,
    this.recentKey,
    this.queue,
    this.queueIndex = 0,
  });

  PlayerArgs atQueueIndex(int i) {
    final item = queue![i];
    return PlayerArgs(
      itemKey: item.itemKey,
      url: item.url,
      title: item.title,
      subtitle: item.subtitle,
      kind: kind,
      playlistId: playlistId,
      recentKey: item.recentKey,
      queue: queue,
      queueIndex: i,
    );
  }
}

GoRouter buildRouter() {
  return GoRouter(
    initialLocation: '/home',
        redirect: (context, state) async {
      final path = state.uri.path;
      if (path == '/import') return null;
      final activePlaylist = await sl<PlaylistRepository>().active().first;
      if (activePlaylist == null) return '/import';
      return null;
    },

    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final t = AppLocalizations.of(context)!;
          final dests = [
            NavDestinationData(Icons.home_outlined, t.home),
            NavDestinationData(Icons.favorite_border, t.favorites),
            NavDestinationData(Icons.live_tv_outlined, t.live),
            NavDestinationData(Icons.grid_view_rounded, 'Multi-Ecrã'),
            NavDestinationData(Icons.movie_outlined, t.movies),
            NavDestinationData(Icons.video_library_outlined, t.series),
            NavDestinationData(Icons.search, t.search),
          ];
          return AdaptiveShell(
            brand: t.brand,
            currentIndex: navigationShell.currentIndex,
            onSelect: navigationShell.goBranch,
            destinations: dests,
            body: navigationShell,
            onOpenSettings: () => context.push('/settings'),
            onOpenPlaylists: () => context.push('/playlists'),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => HomeScreen(
                  onOpenMovie: (m) => context.push('/details/movie', extra: m),
                  onPlayMovie: (m) => context.push(
                    '/player',
                    extra: PlayerArgs(
                      itemKey: 'movie:${m.id}',
                      url: m.streamUrl,
                      title: m.title,
                      kind: MediaKind.movie,
                      playlistId: m.playlistId,
                    ),
                  ),
                  onOpenSeries: (s) =>
                      context.push('/details/series', extra: s),
                  onAddPlaylist: () => context.push('/import'),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (context, state) =>
                    FavoritesScreen(onOpen: (e) => _openFavorite(context, e)),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/live',
                builder: (context, state) => LiveScreen(
                  onPlayChannel: (channels, index) => context.push(
                    '/player',
                    extra: PlayerArgs(
                      itemKey: 'channel:${channels[index].id}',
                      url: channels[index].streamUrl,
                      title: channels[index].name,
                      kind: MediaKind.channel,
                      playlistId: channels[index].playlistId,
                      queue: [
                        for (final c in channels)
                          PlayerQueueItem(
                            itemKey: 'channel:${c.id}',
                            url: c.streamUrl,
                            title: c.name,
                          ),
                      ],
                      queueIndex: index,
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/movies',
                builder: (context, state) => GridScreen(
                  kind: GridKind.movies,
                  onOpen: (e) => _openGridEntry(context, e),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/series',
                builder: (context, state) => GridScreen(
                  kind: GridKind.series,
                  onOpen: (e) => _openGridEntry(context, e),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) =>
                    SearchScreen(onOpen: (e) => _openSearchEntry(context, e)),
              ),
                        ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/multiscreen',
                builder: (context, state) => const MultiScreenPage(),
              ),
            ],
          ),
        ],
      ),
                GoRoute(
        path: '/details/movie',
        builder: (context, state) {
          final movie = state.extra as VodItem?;
          if (movie == null) {
            return Scaffold(
              appBar: AppBar(),
              body: Center(
                child: Text(AppLocalizations.of(context)!.itemUnavailable),
              ),
            );
          }
          return DetailsScreen.movie(
            movie,
            onBack: () => context.pop(),
            onPlay: (m) => context.push(
              '/player',
              extra: PlayerArgs(
                itemKey: 'movie:${movie.id}',
                url: movie.streamUrl,
                title: movie.title,
                kind: MediaKind.movie,
                playlistId: movie.playlistId,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: '/details/series',
        builder: (context, state) {
          final series = state.extra as Series?;
          if (series == null) {
            return Scaffold(
              appBar: AppBar(),
              body: Center(
                child: Text(AppLocalizations.of(context)!.itemUnavailable),
              ),
            );
          }
          return DetailsScreen.series(
            series,
            onBack: () => context.pop(),
            onPlayEpisode: (episodes, index) => context.push(
              '/player',
              extra: PlayerArgs(
                itemKey: 'episode:${episodes[index].id}',
                url: episodes[index].streamUrl,
                title: episodes[index].title,
                kind: MediaKind.episode,
                playlistId: series.playlistId,
                recentKey: 'series:${series.id}',
                queue: [
                  for (final ep in episodes)
                    PlayerQueueItem(
                      itemKey: 'episode:${ep.id}',
                      url: ep.streamUrl,
                      title: ep.title,
                      recentKey: 'series:${series.id}',
                    ),
                ],
                queueIndex: index,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: '/player',
        builder: (context, state) {
          final a = state.extra as PlayerArgs?;
          if (a == null) {
            return Scaffold(
              appBar: AppBar(),
              body: Center(
                child: Text(AppLocalizations.of(context)!.itemUnavailable),
              ),
            );
          }
          final queue = a.queue;
          VoidCallback? onPrev;
          VoidCallback? onNext;
          if (queue != null) {
            if (a.queueIndex > 0) {
              onPrev = () => context.replace(
                '/player',
                extra: a.atQueueIndex(a.queueIndex - 1),
              );
            }
            if (a.queueIndex < queue.length - 1) {
              onNext = () => context.replace(
                '/player',
                extra: a.atQueueIndex(a.queueIndex + 1),
              );
            }
          }
          return PlayerScreen(
            controller: VideoPlayerControllerAdapter(),
            key: ValueKey('player-${a.itemKey}'),
            itemKey: a.itemKey,
            url: a.url,
            title: a.title,
            subtitle: a.subtitle,
            onBack: () => context.pop(),
            playbackRepository: sl<PlaybackRepository>(),
            kind: a.kind,
            playlistId: a.playlistId,
            recentKey: a.recentKey,
            onPlayPrevious: onPrev,
            onPlayNext: onNext,
          );
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(path: '/logs', builder: (context, state) => const LogsScreen()),
      GoRoute(
        path: '/playlists',
        builder: (context, state) => PlaylistsScreen(
          onAddPlaylist: () => context.push('/import'),
          onSelected: (p) => context.go('/home'),
        ),
      ),
      GoRoute(
        path: '/import',
        builder: (context, state) =>
            ImportScreen(onImported: () => context.go('/home')),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) =>
            OnboardingScreen(onGetStarted: () => context.go('/import')),
      ),
    ],
  );
}

void _openFavorite(BuildContext c, GridEntry e) {
  if (e.badge == 'LIVE') {
    c.push(
      '/player',
      extra: PlayerArgs(
        itemKey: 'channel:${e.id}',
        url: e.streamUrl ?? '',
        title: e.title,
        kind: MediaKind.channel,
        playlistId: e.playlistId,
      ),
    );
    return;
  }
  _openGridEntry(c, e, origin: 'favorites');
}

void _openGridEntry(BuildContext c, GridEntry e, {String origin = 'grid'}) {
  if (e.isSeries) {
    c.push(
      '/details/series',
      extra: Series(
        id: e.id,
        playlistId: e.playlistId,
        title: e.title,
        posterUrl: e.posterUrl,
      ),
    );
  } else {
    c.push(
      '/details/movie',
      extra: VodItem(
        id: e.id,
        playlistId: e.playlistId,
        title: e.title,
        posterUrl: e.posterUrl,
        streamUrl: e.streamUrl ?? '',
      ),
    );
  }
}

void _openSearchEntry(BuildContext c, SearchEntry e) {
  switch (e.kind) {
    case SearchEntryKind.movie:
      c.push(
        '/details/movie',
        extra: VodItem(
          id: e.id,
          playlistId: e.playlistId,
          title: e.title,
          posterUrl: e.posterUrl,
          streamUrl: e.streamUrl ?? '',
        ),
      );
    case SearchEntryKind.series:
      c.push(
        '/details/series',
        extra: Series(
          id: e.id,
          playlistId: e.playlistId,
          title: e.title,
          posterUrl: e.posterUrl,
        ),
      );
    case SearchEntryKind.channel:
      c.push(
        '/player',
        extra: PlayerArgs(
          itemKey: 'channel:${e.id}',
          url: e.streamUrl ?? '',
          title: e.title,
          kind: MediaKind.channel,
          playlistId: e.playlistId,
        ),
      );
  }
}
