import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fvp/fvp.dart' as fvp;
import 'package:video_player/video_player.dart';

import '../../core/di/injection.dart';
import '../../core/remote/remote_panel_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import 'cubit/live_cubit.dart';
import 'cubit/live_state.dart';

class MultiScreenPage extends StatelessWidget {
  const MultiScreenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LiveCubit(
        sl<ContentRepository>(),
        sl<PlaylistRepository>(),
        playback: sl<PlaybackRepository>(),
      )..load(),
      child: const _MultiScreenView(),
    );
  }
}

class _MultiScreenView extends StatefulWidget {
  const _MultiScreenView({super.key});

  @override
  State<_MultiScreenView> createState() => _MultiScreenViewState();
}

class _MultiScreenViewState extends State<_MultiScreenView> {
  static bool _fvpInitialized = false;

  int _slotsCount = 4;
  int _activeAudioSlot = 0;

  final List<Channel?> _selectedChannels = List<Channel?>.filled(4, null);
  final List<VideoPlayerController?> _controllers =
      List<VideoPlayerController?>.filled(4, null);
  final List<String?> _errors = List<String?>.filled(4, null);

  @override
  void initState() {
    super.initState();
    _ensureFvpRegistered();
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _ensureFvpRegistered() {
    if (_fvpInitialized) return;
    fvp.registerWith(
      options: Platform.isAndroid
          ? <String, dynamic>{
              'maxWidth': 1280,
              'maxHeight': 720,
              'tunnel': false,
              'player': <String, dynamic>{'buffer': '2000+30000'},
            }
          : null,
    );
    _fvpInitialized = true;
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c?.dispose();
    }
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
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
      final rawUri = Uri.parse(channel.streamUrl);
      final effectiveUri = sl.isRegistered<RemotePanelService>()
          ? sl<RemotePanelService>().rewriteUri(rawUri)
          : rawUri;

      final ctrl = VideoPlayerController.networkUrl(
        effectiveUri,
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

  Future<void> _clearSlot(int slot) async {
    final old = _controllers[slot];
    setState(() {
      _selectedChannels[slot] = null;
      _controllers[slot] = null;
      _errors[slot] = null;
    });
    await old?.dispose();
  }

  Future<void> _pickChannel(int slot, List<Channel> channels) async {
    final chosen = await showDialog<Channel>(
      context: context,
      builder: (ctx) => _ChannelPickerDialog(channels: channels),
    );
    if (chosen != null) {
      await _setChannelForSlot(slot, chosen);
      _selectAudioSlot(slot);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final screenCounts = <int>{2, 3, 4};

    return BlocBuilder<LiveCubit, LiveState>(
      builder: (context, state) {
        final channels = state.channels;
        final isLoading = state.loading && channels.isEmpty;

        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: p.bg,
            toolbarHeight: 46,
            title: Text(
              'Multi-Ecrã (${channels.length} canais)',
              style: const TextStyle(fontSize: 15),
            ),
            actions: <Widget>[
              for (final count in screenCounts)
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
          body: isLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildLayout(p, channels),
        );
      },
    );
  }

  Widget _buildLayout(AppPalette p, List<Channel> channels) {
    if (_slotsCount == 2) {
      return Row(
        children: <Widget>[
          Expanded(child: _buildSlot(0, p, channels)),
          Expanded(child: _buildSlot(1, p, channels)),
        ],
      );
    }
    if (_slotsCount == 3) {
      return Column(
        children: <Widget>[
          Expanded(flex: 3, child: _buildSlot(0, p, channels)),
          Expanded(
            flex: 2,
            child: Row(
              children: <Widget>[
                Expanded(child: _buildSlot(1, p, channels)),
                Expanded(child: _buildSlot(2, p, channels)),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      children: <Widget>[
        Expanded(
          child: Row(
            children: <Widget>[
              Expanded(child: _buildSlot(0, p, channels)),
              Expanded(child: _buildSlot(1, p, channels)),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: <Widget>[
              Expanded(child: _buildSlot(2, p, channels)),
              Expanded(child: _buildSlot(3, p, channels)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSlot(int index, AppPalette p, List<Channel> channels) {
    final ctrl = _controllers[index];
    final ch = _selectedChannels[index];
    final err = _errors[index];
    final isAudio = _activeAudioSlot == index;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          border: Border.all(
            color: isAudio && ch != null ? p.accent : Colors.white24,
            width: isAudio && ch != null ? 2 : 1,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (ctrl != null && ctrl.value.isInitialized)
              GestureDetector(
                onTap: () => _selectAudioSlot(index),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: ctrl.value.size.width,
                    height: ctrl.value.size.height,
                    child: VideoPlayer(ctrl),
                  ),
                ),
              )
            else if (err != null)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(err, style: const TextStyle(color: Colors.redAccent)),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => _pickChannel(index, channels),
                      child: const Text('Escolher Outro Canal'),
                    ),
                  ],
                ),
              )
            else if (ch != null)
              const Center(child: CircularProgressIndicator())
            else
              Center(
                child: ElevatedButton.icon(
                  autofocus: index == 0,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.surface2,
                    foregroundColor: p.fg,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onPressed: () => _pickChannel(index, channels),
                  icon: const Icon(Icons.add_to_queue),
                  label: Text('Ecrã ${index + 1} • Escolher Canal'),
                ),
              ),

            if (ch != null)
              Positioned(
                top: 6,
                left: 6,
                right: 6,
                child: Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black87,
borderRadius: BorderRadius.circular(6),
),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
Icon(
isAudio ? Icons.volume_up : Icons.volume_off,
size: 16,
color: isAudio ? p.accent : Colors.white54,
),
const SizedBox(width: 6),
Text(
ch.name,
style: const TextStyle(color: Colors.white, fontSize: 12),
),
],
),
),
const Spacer(),
IconButton(
tooltip: 'Trocar Canal',
style: IconButton.styleFrom(backgroundColor: Colors.black87),
icon: const Icon(Icons.swap_horiz, color: Colors.white, size: 18),
onPressed: () => _pickChannel(index, channels),
),
const SizedBox(width: 4),
IconButton(
tooltip: 'Fechar Ecrã',
style: IconButton.styleFrom(backgroundColor: Colors.black87),
icon: const Icon(Icons.close, color: Colors.redAccent, size: 18),
onPressed: () => _clearSlot(index),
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
class _ChannelPickerDialog extends StatefulWidget {
final List channels;
const _ChannelPickerDialog({required this.channels});
@override
State<_ChannelPickerDialog> createState() => _ChannelPickerDialogState();
}
class _ChannelPickerDialogState extends State<_ChannelPickerDialog> {
String _query = '';
@override
Widget build(BuildContext context) {
final p = context.palette;
final filtered = _query.isEmpty
? widget.channels
: widget.channels
.where((c) => c.name.toLowerCase().contains(_query.toLowerCase()))
.toList();
return Dialog(
backgroundColor: p.bg2,
child: SizedBox(
width: 520,
height: 460,
child: Column(
children: [
Padding(
padding: const EdgeInsets.all(12),
child: TextField(
autofocus: true,
style: const TextStyle(color: Colors.white),
decoration: InputDecoration(
hintText: 'Pesquisar canal (${widget.channels.length} disponíveis)...',
hintStyle: const TextStyle(color: Colors.white54),
prefixIcon: const Icon(Icons.search, color: Colors.white54),
filled: true,
fillColor: p.surface2,
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(10),
borderSide: BorderSide.none,
),
),
onChanged: (v) => setState(() => _query = v),
),
),
Expanded(
child: filtered.isEmpty
? const Center(
child: Text(
'Nenhum canal encontrado na lista ativa.',
style: TextStyle(color: Colors.white70),
),
)
: ListView.builder(
itemCount: filtered.length,
itemBuilder: (ctx, i) {
final ch = filtered[i];
return ListTile(
leading: const Icon(Icons.live_tv, color: Colors.white70),
title: Text(ch.name, style: const TextStyle(color: Colors.white)),
subtitle: ch.groupTitle != null
? Text(ch.groupTitle!, style: const TextStyle(color: Colors.white54, fontSize: 12))
: null,
onTap: () => Navigator.of(context).pop(ch),
);
},
),
),
],
),
),
);
}
}
