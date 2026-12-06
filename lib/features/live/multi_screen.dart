import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fvp/fvp.dart' as fvp;
import 'package:video_player/video_player.dart';

import '../../core/di/injection.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

class MultiScreenPage extends StatefulWidget {
  const MultiScreenPage({super.key});

  @override
  State<MultiScreenPage> createState() => _MultiScreenPageState();
}

class _MultiScreenPageState extends State<MultiScreenPage> {
  static bool _fvpInitialized = false;

  int _slotsCount = 4;
  int _activeAudioSlot = 0;
  List<Channel> _allChannels = [];
  bool _loading = true;

  StreamSubscription<Playlist?>? _playlistSub;
  StreamSubscription<List<Channel>>? _channelsSub;

  final List<Channel?> _selectedChannels = [null, null, null, null];
  final List<VideoPlayerController?> _controllers = [null, null, null, null];
  final List<String?> _errors = [null, null, null, null];

  @override
  void initState() {
    super.initState();
    _ensureFvpRegistered();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _listenChannels();
  }

  void _ensureFvpRegistered() {
    if (_fvpInitialized) return;
    fvp.registerWith(
      options: Platform.isAndroid
          ? {
              'maxWidth': 1280,
              'maxHeight': 720,
              'tunnel': false,
              'player': {'buffer': '2000+30000'},
            }
          : null,
    );
    _fvpInitialized = true;
  }

  void _listenChannels() {
    _playlistSub = sl<PlaylistRepository>().active().listen((active) async {
      _channelsSub?.cancel();
      String? targetId = active?.id;

      if (targetId == null) {
        final res = await sl<PlaylistRepository>().all();
        final dynamic r = res;
        try {
          final list = (r as dynamic).value as List<Playlist>?;
          if (list != null && list.isNotEmpty) targetId = list.first.id;
        } catch (_) {
          try {
            final list = (r as dynamic).data as List<Playlist>?;
            if (list != null && list.isNotEmpty) targetId = list.first.id;
          } catch (_) {}
        }
      }

      if (targetId != null) {
        _channelsSub =
            sl<ContentRepository>().channels(targetId).listen((list) {
          if (mounted) {
            setState(() {
              _allChannels = list;
              _loading = false;
            });
          }
        });
      } else if (mounted) {
        setState(() => _loading = false);
      }
    });
  }

  @override
  void dispose() {
    _playlistSub?.cancel();
    _channelsSub?.cancel();
    for (final c in _controllers) {
      c?.dispose();
    }
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _setChannelForSlot(int slot, Channel channel) async {
    final old = _controllers[slot];
    setState(() {
      _selectedChannels[slot] = channel;
      _controllers[slot] = null;
      _errors[slot] = null;
    });
    await old?.dispose();

    try {
      final ctrl = VideoPlayerController.networkUrl(
        Uri.parse(channel.streamUrl),
        viewType: VideoViewType.textureView,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await ctrl.initialize();
      await ctrl.setVolume(slot == _activeAudioSlot ? 1.0 : 0.0);
      await ctrl.play();

      if (mounted) {
        setState(() => _controllers[slot] = ctrl);
      } else {
        await ctrl.dispose();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errors[slot] = 'Falha ao reproduzir: ${channel.name}');
      }
    }
  }

  void _selectAudioSlot(int slot) {
    setState(() => _activeAudioSlot = slot);
    for (int i = 0; i < 4; i++) {
      _controllers[i]?.setVolume(i == slot ? 1.0 : 0.0);
    }
  }

  Future<void> _pickChannel(int slot) async {
    if (_allChannels.isEmpty) {
      _listenChannels();
    }
    final chosen = await showModalBottomSheet<Channel>(
      context: context,
      backgroundColor: context.palette.bg2,
      isScrollControlled: true,
      builder: (ctx) => _ChannelPickerSheet(channels: _allChannels),
    );
    if (chosen != null) {
      await _setChannelForSlot(slot, chosen);
      _selectAudioSlot(slot);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final options = <int>[2, 3, 4];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: p.bg,
        toolbarHeight: 44,
        title: Text(
          'Multi-Ecrã (${_allChannels.length} canais)',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          for (final count in options)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _slotsCount == count ? p.accent : p.surface2,
                  foregroundColor: _slotsCount == count ? p.onAccent : p.fg,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () => setState(() => _slotsCount = count),
                child: Text('$count Ecrãs'),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _buildLayout(p),
    );
  }
  Widget _buildLayout(AppPalette p) {
    if (_slotsCount == 2) {
      return Row(
        children: [
          Expanded(child: _buildSlot(0, p)),
          Expanded(child: _buildSlot(1, p)),
        ],
      );
    }
    if (_slotsCount == 3) {
      return Column(
        children: [
          Expanded(flex: 3, child: _buildSlot(0, p)),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Expanded(child: _buildSlot(1, p)),
                Expanded(child: _buildSlot(2, p)),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(child: _buildSlot(0, p)),
              Expanded(child: _buildSlot(1, p)),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _buildSlot(2, p)),
              Expanded(child: _buildSlot(3, p)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSlot(int index, AppPalette p) {
    final ctrl = _controllers[index];
    final ch = _selectedChannels[index];
    final isAudio = _activeAudioSlot == index;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: const Color(0xFF111111),
        child: InkWell(
          autofocus: index == 0,
          focusColor: p.accent.withValues(alpha: 0.25),
          onTap: () {
            if (ch == null) {
              _pickChannel(index);
            } else {
              _selectAudioSlot(index);
            }
          },
          onLongPress: () => _pickChannel(index),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: isAudio && ch != null ? p.accent : Colors.white24,
                width: isAudio && ch != null ? 2 : 1,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (ctrl != null && ctrl.value.isInitialized)
                  FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: ctrl.value.size.width > 0
                          ? ctrl.value.size.width
                          : 1280,
                      height: ctrl.value.size.height > 0
                          ? ctrl.value.size.height
                          : 720,
                      child: VideoPlayer(ctrl),
                    ),
                  )
                else if (_errors[index] != null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        _errors[index]!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else if (ch != null)
                  const Center(child: CircularProgressIndicator())
                else
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_circle_outline,
                          color: p.accent,
                          size: 34,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Escolher Canal',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                if (ch != null)
                  Positioned(
                    top: 6,
                    left: 8,
                    right: 8,
                    child: Row(
                      children: [
                        Icon(
                          isAudio ? Icons.volume_up : Icons.volume_off,
                          color: isAudio ? p.accent : Colors.white54,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            ch.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              shadows: [
                                Shadow(blurRadius: 4, color: Colors.black),
                              ],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        InkWell(
                          onTap: () => _pickChannel(index),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.swap_horiz,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChannelPickerSheet extends StatefulWidget {
  const _ChannelPickerSheet({required this.channels});

  final List<Channel> channels;

  @override
  State<_ChannelPickerSheet> createState() => _ChannelPickerSheetState();
}

class _ChannelPickerSheetState extends State<_ChannelPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final filtered = _query.isEmpty
        ? widget.channels
        : widget.channels
            .where((c) => c.name.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: false,
              style: TextStyle(color: p.fg),
              decoration: InputDecoration(
                hintText: 'Pesquisar canal...',
                hintStyle: TextStyle(color: p.fg.withValues(alpha: 0.5)),
                prefixIcon: Icon(Icons.search, color: p.fg),
                filled: true,
                fillColor: p.surface2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'Nenhum canal encontrado',
                      style: TextStyle(color: p.fg.withValues(alpha: 0.7)),
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final ch = filtered[i];
                      return ListTile(
                        autofocus: i == 0,
                        title: Text(ch.name, style: TextStyle(color: p.fg)),
                        onTap: () => Navigator.of(context).pop(ch),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
