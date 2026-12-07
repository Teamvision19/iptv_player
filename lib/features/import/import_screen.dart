import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_android_tv_text_field/native_textfield_tv.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/injection.dart';
import '../../core/remote/remote_panel_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/focusable_button.dart';
import '../../data/credential_store.dart';
import '../../data/repositories/repositories.dart';
import '../../l10n/generated/app_localizations.dart';
import 'cubit/import_cubit.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key, required this.onImported});

  final VoidCallback onImported;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ImportCubit(
        sl<PlaylistRepository>(),
        sl<ContentRepository>(),
        credentialStore: sl<CredentialStore>(),
      ),
      child: BlocListener<ImportCubit, ImportState>(
        listener: (context, state) {
          if (state.done) {
            widget.onImported();
          }
        },
        child: _ImportView(),
      ),
    );
  }
}

class _ImportView extends StatefulWidget {
  @override
  State<_ImportView> createState() => _ImportViewState();
}

class _ImportViewState extends State<_ImportView> {
  final _formKey = GlobalKey<FormState>();

  final _usernameController = NativeTextFieldController();
  final _passwordController = NativeTextFieldController();

  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _passwordVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _usernameFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: p.bg,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: p.bg,
        title: Text(
          'Iniciar Sessão',
          style: textTheme.titleLarge?.copyWith(color: p.fg),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              _field(
                key: const ValueKey('import-username'),
                controller: _usernameController,
                focusNode: _usernameFocus,
                label: l10n.username,
                p: p,
                textTheme: textTheme,
              ),
              const SizedBox(height: 16),
              _field(
                key: const ValueKey('import-password'),
                controller: _passwordController,
                focusNode: _passwordFocus,
                label: l10n.password,
                p: p,
                textTheme: textTheme,
                obscure: true,
                isLast: true,
                suffix: Semantics(
                  label:
                      _passwordVisible ? l10n.hidePassword : l10n.showPassword,
                  child: IconButton(
                    tooltip: _passwordVisible
                        ? l10n.hidePassword
                        : l10n.showPassword,
                    icon: Icon(
                      _passwordVisible
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: p.dim,
                    ),
                    onPressed: () =>
                        setState(() => _passwordVisible = !_passwordVisible),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              BlocBuilder<ImportCubit, ImportState>(
                buildWhen: (a, b) =>
                    a.submitting != b.submitting ||
                    a.error != b.error ||
                    a.failure != b.failure,
                builder: (context, state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.error != null) ...[
                        Text(
                          _failureText(l10n, state),
                          style: textTheme.bodyMedium?.copyWith(color: p.live),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                      ],
                      _submitButton(context, state, p, textTheme, l10n),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    Key? key,
    required NativeTextFieldController controller,
    required FocusNode focusNode,
    required String label,
    required AppPalette p,
    required TextTheme textTheme,
    bool obscure = false,
    bool isLast = false,
    Widget? suffix,
  }) {
    void onSubmit() {
      if (isLast) {
        focusNode.unfocus();
      } else {
        FocusScope.of(context).nextFocus();
      }
    }

    if (Platform.isAndroid) {
      return AndroidTVTextField(
        key: key,
        focusNode: focusNode,
        controller: controller,
        hint: label,
        height: 64,
        obscureText: obscure,
        showPasswordToggle: obscure,
        backgroundColor: p.surface2,
        textColor: p.fg,
        focusedBorderColor: p.accent,
        unfocusedBorderColor: p.border,
        onSubmitted: (_) => onSubmit(),
      );
    }
    return TextFormField(
      key: key,
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure && !_passwordVisible,
      textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: (_) => onSubmit(),
      style: textTheme.bodyLarge?.copyWith(color: p.fg),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: textTheme.bodyMedium?.copyWith(color: p.dim),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: p.border),
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: p.accent, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        filled: true,
        fillColor: p.surface2,
        suffixIcon: suffix,
      ),
    );
  }

  Widget _submitButton(
    BuildContext context,
    ImportState state,
    AppPalette p,
    TextTheme textTheme,
    AppLocalizations l10n,
  ) {
    return FocusableButton(
      semanticLabel: l10n.importAction,
      onPressed: state.submitting ? () {} : () => _handleSubmit(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: state.submitting ? p.surface2 : p.accent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: state.submitting
            ? Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: p.fg),
                ),
              )
            : Center(
                child: Text(
                  'Entrar',
                  style: textTheme.labelLarge?.copyWith(
                    color: p.onAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _handleSubmit(BuildContext context) async {
    final cubit = context.read<ImportCubit>();
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    String dns = '';
    if (sl.isRegistered<RemotePanelService>()) {
      final panel = sl<RemotePanelService>();
      if (panel.activeDns == null || panel.activeDns!.isEmpty) {
        await panel.initialize();
      }
      dns = panel.activeDns ?? '';
    }

    cubit.submit(
      name: username.isEmpty ? 'Douro Digital TV' : username,
      serverUrl: dns,
      username: username,
      password: password,
    );
  }
}

String _failureText(AppLocalizations l10n, ImportState state) =>
    switch (state.failure) {
      ImportFailure.connectionRefused => l10n.importErrorRefused,
      ImportFailure.dns => l10n.importErrorDns,
      ImportFailure.timeout => l10n.importErrorTimeout,
      ImportFailure.credentials => l10n.importErrorCredentials,
      ImportFailure.unknown => l10n.importErrorUnknown,
      null => state.error ?? l10n.importErrorUnknown,
    };
import 'dart:async';
import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fvp/fvp.dart' as fvp;
import 'package:video_player/video_player.dart';

import '../../core/di/injection.dart';
import '../../core/remote/remote_panel_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/focusable_button.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import 'cubit/live_cubit.dart';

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
  const _MultiScreenView();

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
        final channels = state.channelsInGroup;
        final isLoading = state.loading && channels.isEmpty;

        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: p.bg,
            toolbarHeight: 48,
            title: Text(
              'Multi-Ecrã (${channels.length} canais)',
              style: TextStyle(fontSize: 15, color: p.fg),
            ),
            actions: <Widget>[
              for (final count in screenCounts)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: FocusableButton(
                    semanticLabel: '$count Ecrãs',
                    onPressed: () => setState(() => _slotsCount = count),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _slotsCount == count ? p.accent : p.surface2,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$count Ecrãs',
                        style: TextStyle(
                          color: _slotsCount == count ? p.onAccent : p.fg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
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
                    FocusableButton(
                      semanticLabel: 'Escolher Outro Canal',
                      onPressed: () => _pickChannel(index, channels),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        color: p.accent,
                        child: Text('Escolher Outro Canal', style: TextStyle(color: p.onAccent)),
                      ),
                    ),
                  ],
                ),
              )
            else if (ch != null)
              const Center(child: CircularProgressIndicator())
            else
              Center(
                child: FocusableButton(
                  semanticLabel: 'Ecrã ${index + 1} Escolher Canal',
                  onPressed: () => _pickChannel(index, channels),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: p.surface2,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.add_to_queue, color: p.fg, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Ecrã ${index + 1} • Escolher Canal',
style: TextStyle(color: p.fg, fontWeight: FontWeight.w600),
),
],
),
),
),
),
if (ch != null)
Positioned(
top: 6,
left: 6,
right: 6,
child: Row(
children: [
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
icon: const Icon(Icons.swap_horiz, color: Colors.white, size: 20),
onPressed: () => _pickChannel(index, channels),
),
IconButton(
tooltip: 'Fechar Ecrã',
icon: const Icon(Icons.close, color: Colors.redAccent, size: 20),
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
