import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/debug_flags.dart';
import 'core/device.dart';
import 'core/logging/app_logger.dart';
import 'core/di/injection.dart';
import 'core/remote/remote_panel_service.dart';
import 'core/sync_service.dart';

class _IptvHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.userAgent = 'IPTVSmartersPlayer';
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) => true;
    return _FailoverHttpClient(client);
  }
}

class _FailoverHttpClient implements HttpClient {
  final HttpClient _inner;
  _FailoverHttpClient(this._inner);

  Uri _rewrite(Uri url) {
    if (sl.isRegistered<RemotePanelService>()) {
      return sl<RemotePanelService>().rewriteUri(url);
    }
    return url;
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => _inner.getUrl(_rewrite(url));

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) =>
      _inner.openUrl(method, _rewrite(url));

  @override
  Future<HttpClientRequest> postUrl(Uri url) => _inner.postUrl(_rewrite(url));

  @override
  Future<HttpClientRequest> headUrl(Uri url) => _inner.headUrl(_rewrite(url));

  @override
  Future<HttpClientRequest> putUrl(Uri url) => _inner.putUrl(_rewrite(url));

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) =>
      _inner.deleteUrl(_rewrite(url));

  @override
  Future<HttpClientRequest> patchUrl(Uri url) =>
      _inner.patchUrl(_rewrite(url));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> main() async {
  HttpOverrides.global = _IptvHttpOverrides();
  WidgetsFlutterBinding.ensureInitialized();
  await initAppLogging();
  FlutterError.onError = (details) {
    appLog.handle(details.exception, details.stack, 'FlutterError');
    FlutterError.presentError(details);
  };
  Logger.root.level = kFvpCaptureBuild ? Level.ALL : Level.INFO;
  Logger.root.onRecord.listen((r) {
    if (!kFvpCaptureBuild && isMdkProgressNoise(r.message)) return;
    final line = '[${r.loggerName}] ${r.message}';
    if (r.level >= Level.SEVERE) {
      appLog.error(line);
    } else if (r.level >= Level.WARNING) {
      appLog.warning(line);
    } else {
      appLog.debug(line);
    }
    if (kFvpCaptureBuild) {
      // ignore: avoid_print
      print('[${r.loggerName}] ${r.level.name}: ${r.message}');
    }
  });
  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: HydratedStorageDirectory(
      (await getApplicationSupportDirectory()).path,
    ),
  );
  await configureProductionDependencies();

  final remotePanel = RemotePanelService();
  sl.registerSingleton<RemotePanelService>(remotePanel);
  await remotePanel.initialize();

  await Device.init();
  AppLifecycleListener(onPause: flushAppLog, onDetach: flushAppLog);

  runApp(const NoorApp());

  unawaited(sl<SyncService>().syncActive());
}
