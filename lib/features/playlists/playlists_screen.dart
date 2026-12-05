import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/injection.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/focusable_button.dart';
import '../../core/widgets/status_views.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../l10n/generated/app_localizations.dart';
import 'cubit/playlists_cubit.dart';

class PlaylistsScreen extends StatefulWidget {
  const PlaylistsScreen({
    super.key,
    required this.onAddPlaylist,
    required this.onSelected,
  });

  final VoidCallback onAddPlaylist;
  final void Function(Playlist) onSelected;

  @override
  State<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<PlaylistsScreen> {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          PlaylistsCubit(sl<PlaylistRepository>(), sl<ContentRepository>())
            ..load(),
      child: _PlaylistsView(
        onAddPlaylist: widget.onAddPlaylist,
        onSelected: widget.onSelected,
      ),
    );
  }
}

class _PlaylistsView extends StatelessWidget {
  const _PlaylistsView({required this.onAddPlaylist, required this.onSelected});

  final VoidCallback onAddPlaylist;
  final void Function(Playlist) onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<PlaylistsCubit, PlaylistsState>(
      builder: (context, state) {
        if (state.loading) {
          return const LoadingState();
        }

        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            backgroundColor: p.bg,
            title: Text(
              l10n.playlists,
              style: textTheme.titleLarge?.copyWith(color: p.fg),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Playlist items
              ...state.playlists.asMap().entries.map(
                (entry) => _PlaylistTile(
                  playlist: entry.value,
                  refreshing: state.refreshing.contains(entry.value.id),
                  refreshFailed: state.refreshFailed.contains(entry.value.id),
                  onMore: () => _showActions(context, entry.value),
                  isActive: state.activeId == entry.value.id,
                  autofocus: entry.key == 0,
                  onTap: () {
                    context.read<PlaylistsCubit>().select(entry.value.id);
                    onSelected(entry.value);
                  },
                  palette: p,
                  textTheme: textTheme,
                ),
              ),
              const SizedBox(height: 12),

              // Add Playlist button (dashed border)
              _AddPlaylistButton(
                autofocus: state.playlists.isEmpty,
                onPressed: onAddPlaylist,
                palette: p,
                textTheme: textTheme,
              ),

              const SizedBox(height: 24),

              // Compliance text
              Text(
                l10n.complianceNote,
                style: textTheme.bodySmall?.copyWith(color: p.dim),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Refresh now / Delete for one playlist. Delete asks first: it cannot be
/// undone and takes the playlist's saved progress and favorites with it.
Future<void> _showActions(BuildContext context, Playlist playlist) async {
  final cubit = context.read<PlaylistsCubit>();
  final l10n = AppLocalizations.of(context)!;
  final action = await showDialog<String>(
    context: context,
    builder: (context) => _ActionsDialog(
      title: playlist.name,
      actions: [
        (id: 'refresh', label: l10n.refreshNow, danger: false),
        (id: 'delete', label: l10n.deletePlaylist, danger: true),
      ],
    ),
  );
  if (!context.mounted) return;
  switch (action) {
    case 'refresh':
      await cubit.refresh(playlist);
    case 'delete':
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => _ConfirmDeleteDialog(name: playlist.name),
      );
      if (ok ?? false) await cubit.delete(playlist.id);
  }
}

class _ActionsDialog extends StatelessWidget {
  const _ActionsDialog({required this.title, required this.actions});

  final String title;
  final List<({String id, String label, bool danger})> actions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tt = Theme.of(context).textTheme;
    return AlertDialog(
      backgroundColor: p.bg2,
      title: Text(title, style: tt.titleLarge?.copyWith(color: p.fg)),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, a) in actions.indexed)
              FocusableButton(
                autofocus: i == 0,
                semanticLabel: a.label,
                onPressed: () => Navigator.of(context).pop(a.id),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    a.label,
                    style: tt.bodyLarge?.copyWith(
                      color: a.danger ? p.live : p.fg,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmDeleteDialog extends StatelessWidget {
  const _ConfirmDeleteDialog({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tt = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;
    Widget button(String label, bool value, {Color? fill, Color? text}) =>
        FocusableButton(
          autofocus: !value,
          semanticLabel: label,
          onPressed: () => Navigator.of(context).pop(value),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill ?? p.surface2,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              style: tt.labelLarge?.copyWith(color: text ?? p.fg),
            ),
          ),
        );
    return AlertDialog(
      backgroundColor: p.bg2,
      title: Text(
        l10n.deletePlaylistTitle(name),
        style: tt.titleLarge?.copyWith(color: p.fg),
      ),
      content: Text(
        l10n.deletePlaylistBody,
        style: tt.bodyLarge?.copyWith(color: p.dim),
      ),
      actions: [
        button(l10n.cancel, false),
        button(l10n.deletePlaylist, true, fill: p.live, text: p.onAccent),
      ],
    );
  }
}

class _PlaylistTile extends StatelessWidget {
  const _PlaylistTile({
    required this.playlist,
    required this.refreshing,
    required this.refreshFailed,
    required this.onMore,
    required this.isActive,
    required this.autofocus,
    required this.onTap,
    required this.palette,
    required this.textTheme,
  });

  final Playlist playlist;
  final bool refreshing;
  final bool refreshFailed;
  final VoidCallback onMore;
  final bool isActive;
  final bool autofocus;
  final VoidCallback onTap;
  final AppPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final l10n = AppLocalizations.of(context)!;
    final typeLabel = _typeLabel(l10n, playlist.type);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: _body(context, l10n, typeLabel)),
          const SizedBox(width: 8),
          FocusableButton(
            semanticLabel: l10n.playlistActions,
            onPressed: onMore,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.surface2,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border),
              ),
              child: Icon(Icons.more_vert, color: p.fg, size: IconSize.md),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n, String typeLabel) {
    final p = palette;
    return FocusableButton(
      autofocus: autofocus,
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.surface2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? p.accent : p.border,
            width: isActive ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Initial avatar
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Center(
                child: Text(
                  playlist.initial,
                  style: textTheme.titleMedium?.copyWith(
                    color: p.onAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Name + subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    style: textTheme.bodyLarge?.copyWith(
                      color: p.fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    playlist.serverUrl ?? typeLabel,
                    style: textTheme.bodySmall?.copyWith(color: p.dim),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (refreshing || refreshFailed) ...[
                    const SizedBox(height: 2),
                    Text(
                      refreshing ? l10n.updating : l10n.updateFailed,
                      style: textTheme.bodySmall?.copyWith(
                        color: refreshFailed ? p.live : p.accent,
                      ),
                    ),
                  ] else if (playlist.channelCount > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${playlist.channelCount} ${l10n.channels}',
                      style: textTheme.bodySmall?.copyWith(color: p.dim),
                    ),
                  ],
                ],
              ),
            ),
            // Active checkmark
            if (isActive)
              Icon(
                Icons.check_circle_rounded,
                color: p.accent,
                size: IconSize.md,
              ),
          ],
        ),
      ),
    );
  }

  String _typeLabel(AppLocalizations l10n, PlaylistType type) => switch (type) {
    PlaylistType.xtream => l10n.typeXtream,
    PlaylistType.m3u => l10n.typeM3u,
    PlaylistType.upload => l10n.typeUpload,
  };
}

class _AddPlaylistButton extends StatelessWidget {
  const _AddPlaylistButton({
    required this.onPressed,
    required this.autofocus,
    required this.palette,
    required this.textTheme,
  });

  final VoidCallback onPressed;
  final bool autofocus;
  final AppPalette palette;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final l10n = AppLocalizations.of(context)!;
    return FocusableButton(
      autofocus: autofocus,
      semanticLabel: l10n.addPlaylist,
      onPressed: onPressed,
      child: CustomPaint(
        painter: _DashedBorderPainter(color: p.border),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: p.fg, size: IconSize.sm),
              const SizedBox(width: 8),
              Text(
                l10n.addPlaylist,
                style: textTheme.labelLarge?.copyWith(color: p.fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const dashWidth = 6.0;
    const dashSpace = 4.0;
    const cornerRadius = 14.0;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(cornerRadius),
    );
    final path = Path()..addRRect(rect);
    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}
