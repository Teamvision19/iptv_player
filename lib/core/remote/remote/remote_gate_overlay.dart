import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/credential_store.dart';
import '../../../data/repositories/repositories.dart';
import '../../di/injection.dart';
import 'remote_panel_service.dart';

class RemoteGateOverlay extends StatefulWidget {
  final RemotePanelService service;
  final Widget child;

  const RemoteGateOverlay({
    super.key,
    required this.service,
    required this.child,
  });

  @override
  State<RemoteGateOverlay> createState() => _RemoteGateOverlayState();
}

class _RemoteGateOverlayState extends State<RemoteGateOverlay> {
  bool _announcementShown = false;
  bool _otaShown = false;

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_onConfigChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPopups());
  }

  @override
  void dispose() {
    widget.service.removeListener(_onConfigChanged);
    super.dispose();
  }

  void _onConfigChanged() {
    if (mounted) {
      setState(() {});
      _checkPopups();
    }
  }

  Future<String?> _getCurrentUsername() async {
    try {
      final active = await sl<PlaylistRepository>().active().first;
      if (active == null) return null;
      final creds = await sl<CredentialStore>().read(active.id);
      return creds?.username;
    } catch (_) {
      return null;
    }
  }

  Future<void> _checkPopups() async {
    final cfg = widget.service.config;
    if (cfg.maintenanceMode) return;

    final needsUpdate =
        cfg.latestVersion.isNotEmpty &&
        cfg.latestVersion != RemotePanelService.currentAppVersion;

    if (needsUpdate && !_otaShown) {
      _otaShown = true;
      _showOtaDialog(cfg);
      return;
    }

    if (!_announcementShown) {
      final currentUser = await _getCurrentUsername();
      if (!mounted) return;
      if (cfg.shouldShowAnnouncementFor(currentUser)) {
        _announcementShown = true;
        _showAnnouncementDialog(cfg);
      }
    }
  }

  void _showOtaDialog(RemotePanelConfig cfg) {
    showDialog<void>(
      context: context,
      barrierDismissible: !cfg.forceUpdate,
      builder: (ctx) => PopScope(
        canPop: !cfg.forceUpdate,
        child: AlertDialog(
          title: Text('Nova Versão Disponível (${cfg.latestVersion})'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cfg.changelog.isNotEmpty) Text(cfg.changelog),
              if (cfg.apkUrl.isNotEmpty) ...[
                const SizedBox(height: 12),
                SelectableText(
                  cfg.apkUrl,
                  style: const TextStyle(fontSize: 12, color: Colors.lightBlueAccent),
                ),
              ],
            ],
          ),
          actions: [
            if (cfg.apkUrl.isNotEmpty)
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: cfg.apkUrl));
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Link da APK copiado!')),
                  );
                },
                child: const Text('Copiar Link APK'),
              ),
            if (!cfg.forceUpdate)
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Mais Tarde'),
              ),
          ],
        ),
      ),
    );
  }

  void _showAnnouncementDialog(RemotePanelConfig cfg) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(cfg.announcementTitle),
        content: Text(cfg.announcementMessage),
        actions: [
          if (cfg.announcementButtonUrl.isNotEmpty)
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: cfg.announcementButtonUrl));
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Link copiado!')),
                );
              },
              child: Text(
                cfg.announcementButtonText.isNotEmpty
                    ? cfg.announcementButtonText
                    : 'Copiar Link',
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.service.config;
    if (cfg.maintenanceMode) {
      return Scaffold(
        backgroundColor: const Color(0xFF070B14),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.build_circle_outlined,
                    size: 64, color: Colors.amber),
                const SizedBox(height: 16),
                const Text(
                  'Manutenção em Curso',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  cfg.maintenanceMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return widget.child;
  }
}
