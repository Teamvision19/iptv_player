import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/injection.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/focusable_button.dart';
import '../../core/widgets/status_views.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../l10n/generated/app_localizations.dart';
import 'cubit/home_cubit.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenMovie,
    required this.onOpenSeries,
    required this.onAddPlaylist,
    this.onPlayMovie,
  });

  final void Function(VodItem) onOpenMovie;
  final void Function(Series) onOpenSeries;
  final VoidCallback onAddPlaylist;
  final void Function(VodItem)? onPlayMovie;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeCubit(
        sl<ContentRepository>(),
        sl<PlaybackRepository>(),
        sl<PlaylistRepository>(),
      )..load(),
      child: _HomeView(
        onAddPlaylist: onAddPlaylist,
      ),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView({
    required this.onAddPlaylist,
  });

  final VoidCallback onAddPlaylist;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        if (state.loading) {
          return const LoadingState();
        }

        return Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topCenter,
              radius: 1.3,
              colors: [
                p.surface2,
                p.bg,
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              child: Column(
                children: [
                  // Cabeçalho limpo no topo
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.live_tv_rounded, color: p.accent, size: 28),
                          const SizedBox(width: 10),
                          Text(
                            'DOURO DIGITAL TV',
                            style: TextStyle(
                              color: p.fg,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${state.movies.length} Filmes  •  ${state.series.length} Séries',
                        style: TextStyle(color: p.dim, fontSize: 13),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // 3 Cartões Grandes ao Centro: TV AO VIVO, FILMES, SÉRIES
                  SizedBox(
                    height: 195,
                    child: Row(
                      children: [
                        Expanded(
                          child: _MainCategoryCard(
                            title: 'TV AO VIVO',
                            subtitle: 'Canais em Direto',
                            icon: Icons.live_tv_rounded,
                            colors: const [Color(0xFF0284C7), Color(0xFF0369A1)],
                            autofocus: true,
                            onTap: () => StatefulNavigationShell.of(context).goBranch(2),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _MainCategoryCard(
                            title: 'FILMES',
                            subtitle: '${state.movies.length} Títulos',
                            icon: Icons.movie_creation_rounded,
                            colors: const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                            onTap: () => StatefulNavigationShell.of(context).goBranch(3),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _MainCategoryCard(
                            title: 'SÉRIES',
                            subtitle: '${state.series.length} Séries',
                            icon: Icons.video_library_rounded,
                            colors: const [Color(0xFF0D9488), Color(0xFF0F766E)],
                            onTap: () => StatefulNavigationShell.of(context).goBranch(4),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Barra Inferior com as restantes opções
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: p.surface2.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _BottomOptionButton(
                          icon: Icons.grid_view_rounded,
                          label: 'Multi-Ecrã',
                          onTap: () => StatefulNavigationShell.of(context).goBranch(6),
                        ),
                        _BottomOptionButton(
                          icon: Icons.favorite_rounded,
                          label: 'Favoritos',
                          onTap: () => StatefulNavigationShell.of(context).goBranch(1),
                        ),
                        _BottomOptionButton(
                          icon: Icons.search_rounded,
                          label: 'Pesquisar',
                          onTap: () => StatefulNavigationShell.of(context).goBranch(5),
                        ),
                        _BottomOptionButton(
                          icon: Icons.playlist_play_rounded,
                          label: 'Contas / Listas',
                          onTap: () => context.push('/playlists'),
                        ),
                        _BottomOptionButton(
                          icon: Icons.settings_rounded,
                          label: 'Definições',
                          onTap: () => context.push('/settings'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MainCategoryCard extends StatelessWidget {
  const _MainCategoryCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.autofocus = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return FocusableButton(
      autofocus: autofocus,
      semanticLabel: title,
      onPressed: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 42),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomOptionButton extends StatelessWidget {
  const _BottomOptionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return FocusableButton(
      semanticLabel: label,
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: p.accent, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: p.fg,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
