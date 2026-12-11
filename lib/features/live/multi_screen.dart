import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/di/injection.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../player/video_controller.dart';

class MultiScreenPage extends StatefulWidget {
  const MultiScreenPage({super.key});

  @override
  State<MultiScreenPage> createState() => _MultiScreenPageState();
}

class _MultiScreenPageState extends State<MultiScreenPage> {
  int _slotsCount = 4;
  int _activeAudioSlot = 0;
  List<Channel> _allChannels = [];
  bool _loading = true;
  String? _statusError;
  int? _pickingForSlot;
  String _searchQuery = '';

  final List<Channel?> _selectedChannels = [null, null, null, null];
  final List<VideoPlayerControllerAdapter?> _adapters = [null, null, null, null];
  final List<String?> _slotErrors = [null, null, null, null];

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _loadChannels();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.of(context)) {
      _stopAllStreams();
    }
  }

  Future<void> _stopAllStreams() async {
    bool hadAny = false;
    for (int i = 0; i < 4; i++) {
      if (_adapters[i] != null || _selectedChannels[i] != null) {
        hadAny = true;
        final old = _adapters[i];
        _adapters[i] = null;
        _selectedChannels[i] = null;
        _slotErrors[i] = null;
        await old?.dispose();
      }
    }
    if (hadAny && mounted) {
      setState(() {});
    }
  }

  Future<void> _loadChannels() async {
    try {
      final active = await sl<PlaylistRepository>().active().first;
      if (active == null) {
        if (mounted) {
          setState(() {
            _statusError = 'Nenhuma lista ativa encontrada.';
            _loading = false;
          });
        }
        return;
      }
      final list = await sl<ContentRepository>().channels(active.id).first;
      if (mounted) {
        setState(() {
          _allChannels = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusError = 'Não foi possível carregar a lista de canais.';
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    for (final a in _adapters) {
      a?.dispose();
    }
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  Future<void> _setChannelForSlot(int slot, Channel channel) async {
    final old = _adapters[slot];
    setState(() {
      _selectedChannels[slot] = channel;
      _adapters[slot] = null;
      _slotErrors[slot] = null;
      _pickingForSlot = null;
    });
    await old?.dispose();

    try {
      final adapter = VideoPlayerControllerAdapter();
      await adapter.initialize(channel.streamUrl);
      await adapter.setVolume(slot == _activeAudioSlot ? 1.0 : 0.0);
      await adapter.play();

      if (mounted) {
        setState(() => _adapters[slot] = adapter);
      } else {
        await adapter.dispose();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _slotErrors[slot] = 'Canal indisponível ou offline.');
      }
    }
  }

  void _selectAudioSlot(int slot) {
    setState(() => _activeAudioSlot = slot);
    for (int i = 0; i < 4; i++) {
      _adapters[i]?.setVolume(i == slot ? 1.0 : 0.0);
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
        toolbarHeight: 46,
        title: const Text(
          'Multi-Ecrã',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: GestureDetector(
              onTap: _stopAllStreams,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.redAccent),
                ),
                child: const Text(
                  'Parar Tudo',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
          for (final count in options)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: GestureDetector(
                onTap: () => setState(() => _slotsCount = count),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _slotsCount == count ? p.accent : p.surface2,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$count Ecrãs',
                    style: TextStyle(
                      color: _slotsCount == count ? p.onAccent : p.fg,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_statusError != null)
            Center(
              child: Text(
                _statusError!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 16),
              ),
            )
          else
            _buildLayout(p),
          if (_pickingForSlot != null) _buildChannelOverlay(p),
        ],
      ),
    );
  }

    Widget _buildChannelOverlay(AppPalette p) {
    final filtered = _allChannels
        .where((c) => c.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Container(
      color: Colors.black87,
      alignment: Alignment.center,
      child: Container(
        width: 440,
        height: 300,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.surface2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.accent),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Pesquisar canal...',
                      hintStyle: TextStyle(color: Colors.white54),
                      prefixIcon: Icon(Icons.search, color: Colors.white54),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => setState(() => _pickingForSlot = null),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (ctx, i) => GestureDetector(
                  onTap: () => _setChannelForSlot(_pickingForSlot!, filtered[i]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.white12)),
                    ),
                    child: Text(
                      filtered[i].name,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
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
    final adapter = _adapters[index];
    final ch = _selectedChannels[index];
    final err = _slotErrors[index];
    final isAudio = _activeAudioSlot == index;

    return GestureDetector(
      onTap: () {
        if (ch == null) {
          setState(() {
            _searchQuery = '';
            _pickingForSlot = index;
          });
        } else {
          _selectAudioSlot(index);
        }
      },
      onLongPress: () => setState(() {
        _searchQuery = '';
        _pickingForSlot = index;
      }),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          border: Border.all(
            color: isAudio && ch != null ? p.accent : Colors.white24,
            width: isAudio && ch != null ? 2 : 1,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (err != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    err,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else if (adapter != null && adapter.isInitialized)
              FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: adapter.nativeController.value.size.width > 0
                      ? adapter.nativeController.value.size.width
                      : 1280,
                  height: adapter.nativeController.value.size.height > 0
                      ? adapter.nativeController.value.size.height
                      : 720,
                  child: VideoPlayer(adapter.nativeController),
                ),
              )
            else if (ch != null)
              const Center(child: CircularProgressIndicator())
            else
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_circle_outline, color: p.accent, size: 34),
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
                          shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() {
                        _searchQuery = '';
                        _pickingForSlot = index;
                      }),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.swap_horiz, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
