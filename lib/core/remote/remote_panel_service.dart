import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class RemotePanelConfig {
  final List<String> dnsServers;
  final int timeoutMs;
  final int forceIndex;

  final bool announcementEnabled;
  final String announcementTitle;
  final String announcementMessage;
  final String announcementButtonText;
  final String announcementButtonUrl;
  final String announcementTargetUser;

  final String latestVersion;
  final String minRequiredVersion;
  final bool forceUpdate;
  final String apkUrl;
  final String changelog;

  final bool maintenanceMode;
  final String maintenanceMessage;
  final String whatsappUrl;
  final String telegramUrl;
  final String websiteUrl;
  final bool enableVod;
  final bool enableEpg;
  final bool blockVpn;

  const RemotePanelConfig({
    this.dnsServers = const [],
    this.timeoutMs = 4000,
    this.forceIndex = -1,
    this.announcementEnabled = false,
    this.announcementTitle = 'Aviso',
    this.announcementMessage = '',
    this.announcementButtonText = '',
    this.announcementButtonUrl = '',
    this.announcementTargetUser = '',
    this.latestVersion = '1.0.3',
    this.minRequiredVersion = '1.0.3',
    this.forceUpdate = false,
    this.apkUrl = '',
    this.changelog = '',
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.whatsappUrl = '',
    this.telegramUrl = '',
    this.websiteUrl = '',
    this.enableVod = true,
    this.enableEpg = true,
    this.blockVpn = false,
  });

  bool shouldShowAnnouncementFor(String? currentUsername) {
    if (!announcementEnabled || announcementMessage.trim().isEmpty) {
      return false;
    }
    if (announcementTargetUser.isEmpty ||
        announcementTargetUser.toUpperCase() == 'TODOS') {
      return true;
    }
    if (currentUsername == null || currentUsername.trim().isEmpty) {
      return false;
    }
    return announcementTargetUser.toLowerCase() ==
        currentUsername.trim().toLowerCase();
  }

  factory RemotePanelConfig.fromJson(Map<String, dynamic> json) {
    final dns = (json['dns'] as Map<String, dynamic>?) ?? {};
    final ann = (json['announcement'] as Map<String, dynamic>?) ?? {};
    final ota = (json['ota'] as Map<String, dynamic>?) ?? {};
    final app = (json['app_settings'] as Map<String, dynamic>?) ?? {};

    return RemotePanelConfig(
      dnsServers: ((dns['servers'] as List<dynamic>?) ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      timeoutMs: (dns['timeout_ms'] as num?)?.toInt() ?? 4000,
      forceIndex: (dns['force_index'] as num?)?.toInt() ?? -1,
      announcementEnabled: ann['enabled'] == true,
      announcementTitle: ann['title']?.toString() ?? 'Aviso',
      announcementMessage: ann['message']?.toString() ?? '',
      announcementButtonText: ann['button_text']?.toString() ?? '',
      announcementButtonUrl: ann['button_url']?.toString() ?? '',
      announcementTargetUser: ann['target_user']?.toString().trim() ?? '',
      latestVersion: ota['latest_version']?.toString() ?? '1.0.3',
      minRequiredVersion: ota['min_required_version']?.toString() ?? '1.0.3',
      forceUpdate: ota['force_update'] == true,
      apkUrl: ota['apk_url']?.toString() ?? '',
      changelog: ota['changelog']?.toString() ?? '',
      maintenanceMode: app['maintenance_mode'] == true,
      maintenanceMessage: app['maintenance_message']?.toString() ??
          'Estamos em manutenção. Voltamos em breve.',
      whatsappUrl: app['whatsapp_url']?.toString() ?? '',
      telegramUrl: app['telegram_url']?.toString() ?? '',
      websiteUrl: app['website_url']?.toString() ?? '',
      enableVod: app['enable_vod'] != false,
      enableEpg: app['enable_epg'] != false,
      blockVpn: app['block_vpn'] == true,
    );
  }
}

class RemotePanelService extends ChangeNotifier {
  static const String baseUrl =
      'https://workers.dev';
  static const String appSecretKey = 'DouroApp2026_X9kP2m';
  static const String currentAppVersion = '1.0.3';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      headers: {'X-App-Key': appSecretKey},
    ),
  );

  RemotePanelConfig config = const RemotePanelConfig();
  int _activeDnsIndex = 0;

  String? get activeDns {
    if (config.dnsServers.isEmpty) return null;
    if (config.forceIndex >= 0 && config.forceIndex < config.dnsServers.length) {
      return config.dnsServers[config.forceIndex];
    }
    if (_activeDnsIndex >= 0 && _activeDnsIndex < config.dnsServers.length) {
      return config.dnsServers[_activeDnsIndex];
    }
    return config.dnsServers.first;
  }

  Future<void> initialize() async {
    try {
      final res = await _dio.get('/api/config');
      if (res.statusCode == 200) {
        final map = res.data is String
            ? jsonDecode(res.data as String) as Map<String, dynamic>
            : res.data as Map<String, dynamic>;
        config = RemotePanelConfig.fromJson(map);
        await _resolveHealthyDns();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _resolveHealthyDns() async {
    if (config.dnsServers.isEmpty) return;

    if (config.forceIndex >= 0 && config.forceIndex < config.dnsServers.length) {
      _activeDnsIndex = config.forceIndex;
      unawaited(_sendTelemetry(_activeDnsIndex));
      return;
    }

    for (int i = 0; i < config.dnsServers.length; i++) {
      final ok = await _pingServer(config.dnsServers[i]);
      if (ok) {
        _activeDnsIndex = i;
        unawaited(_sendTelemetry(i));
        return;
      }
    }
    _activeDnsIndex = 0;
  }

  Future<bool> _pingServer(String serverUrl) async {
    try {
      final client = HttpClient()
        ..connectionTimeout = Duration(milliseconds: config.timeoutMs)
        ..badCertificateCallback = (_, __, ___) => true;
      final req = await client.getUrl(Uri.parse('$serverUrl/player_api.php'));
      final res = await req.close().timeout(
            Duration(milliseconds: config.timeoutMs),
          );
      client.close(force: true);
      return res.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  Future<void> _sendTelemetry(int index) async {
    try {
      await _dio.post(
        '/api/telemetry',
        data: jsonEncode({'active_dns_index': index}),
      );
    } catch (_) {}
  }

  Uri rewriteUri(Uri original) {
    final target = activeDns;
    if (target == null || config.dnsServers.isEmpty) return original;

    final matchesManagedDns = config.dnsServers.any((s) {
      final parsed = Uri.tryParse(s);
      return parsed != null &&
          parsed.host.isNotEmpty &&
          parsed.host == original.host;
    });

    if (!matchesManagedDns) return original;

    final targetUri = Uri.tryParse(target);
    if (targetUri == null) return original;

    return original.replace(
      scheme: targetUri.scheme,
      host: targetUri.host,
      port: targetUri.hasPort ? targetUri.port : null,
    );
  }
}
