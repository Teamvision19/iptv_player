import 'dart:convert';
import 'dart:io';

import 'package:iptv_player/core/logging/app_logger.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/credential_store.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';

// ── State ──────────────────────────────────────────────────────────────────

enum ImportTab { xtream, m3u, upload }

enum ImportFailure {
  connectionRefused,
  dns,
  timeout,
  credentials,
  unknown,
}

class ImportState extends Equatable {
  final ImportTab tab;
  final bool submitting;
  final String? error;
  final ImportFailure? failure;
  final bool done;

  const ImportState({
    this.tab = ImportTab.xtream,
    this.submitting = false,
    this.error,
    this.failure,
    this.done = false,
  });

  static const _absent = Object();

  ImportState copyWith({
    ImportTab? tab,
    bool? submitting,
    Object? error = _absent,
    Object? failure = _absent,
    bool? done,
  }) {
    return ImportState(
      tab: tab ?? this.tab,
      submitting: submitting ?? this.submitting,
      error: error == _absent ? this.error : error as String?,
      failure:
          failure == _absent ? this.failure : failure as ImportFailure?,
      done: done ?? this.done,
    );
  }

  @override
  List<Object?> get props => [tab, submitting, error, failure, done];
}

// ── Cubit ──────────────────────────────────────────────────────────────────

class ImportCubit extends Cubit<ImportState> {
  final PlaylistRepository _playlists;
  final ContentRepository _content;
  final CredentialStore _credentials;

  static const String _projectId = 'kniqdtosmliiuxekwtpl';
  static const String _supabaseKey =
      'sb_publishable_Et0xW5FaUMXH3jHy1FoxzA_-4uUq21D';

  ImportCubit(
    this._playlists,
    this._content, {
    CredentialStore? credentialStore,
  })  : _credentials = credentialStore ?? InMemoryCredentialStore(),
        super(const ImportState());

  void selectTab(ImportTab tab) =>
      emit(state.copyWith(tab: tab, error: null, done: false));

  Future<String?> _fetchDnsFromSupabase() async {
    final client = HttpClient();
    try {
      final uri = Uri.https(
        '$_projectId.supabase.co',
        '/rest/v1/configuracao',
        {'select': 'dns_url'},
      );
      final request = await client.getUrl(uri);
      request.headers.set('apikey', _supabaseKey);
      request.headers.set('Authorization', 'Bearer $_supabaseKey');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode == 200) {
        final data = jsonDecode(body) as List<dynamic>;
        if (data.isNotEmpty && data[0]['dns_url'] != null) {
          return data[0]['dns_url'].toString().trim();
        }
        throw Exception('Tabela configuracao vazia no Supabase');
      }
      throw Exception('Erro Supabase (${response.statusCode}): $body');
    } finally {
      client.close();
    }
  }

  Future<void> submit({
    required String name,
    String? serverUrl,
    String? username,
    String? password,
  }) async {
    emit(state.copyWith(submitting: true, error: null));

    try {
      String? resolvedServerUrl = serverUrl;

      if (state.tab == ImportTab.xtream &&
          (resolvedServerUrl == null || resolvedServerUrl.isEmpty)) {
        resolvedServerUrl = await _fetchDnsFromSupabase();
        if (resolvedServerUrl == null || resolvedServerUrl.isEmpty) {
          emit(state.copyWith(
            submitting: false,
            error: 'Não foi possível obter o DNS do painel.',
            failure: ImportFailure.dns,
          ));
          return;
        }
      }

      final cleanUser = username?.trim() ?? '';
      final cleanPass = password?.trim() ?? '';

      final id =
          '${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}_${DateTime.now().millisecondsSinceEpoch}';
      final initial = name.isNotEmpty ? name[0].toUpperCase() : 'T';

      final playlist = Playlist(
        id: id,
        name: name,
        type: _tabToType(state.tab),
        serverUrl: resolvedServerUrl,
        initial: initial,
      );

      if (state.tab == ImportTab.xtream) {
        await _credentials.save(id, username: cleanUser, password: cleanPass);
      }

      appLog.info('import start type=${playlist.type.name} '
          'server=${scrubUrl(resolvedServerUrl ?? '-')}');

      final importResult = await _content.importPlaylist(playlist);
      await importResult.when(
        ok: (_) async {
          final addResult = await _playlists.add(playlist);
          await addResult.when(
            ok: (_) async {
              await _playlists.setActive(playlist.id);
              appLog.info('import ok id=$id');
              emit(state.copyWith(submitting: false, done: true));
            },
            err: (f) async {
              appLog.error('import failed saving playlist: ${f.message}');
              emit(state.copyWith(submitting: false, error: f.message));
            },
          );
        },
        err: (f) async {
          appLog.error('import failed fetching playlist: ${f.message} '
              'cause=${f.cause}');
          emit(state.copyWith(
            submitting: false,
            error:
                'DNS: [$resolvedServerUrl] | User: [$cleanUser] | Pass: [$cleanPass] | Erro: ${f.cause}',
            failure: null,
          ));
        },
      );
    } catch (e, st) {
      appLog.handle(e, st, 'import threw');
      emit(state.copyWith(
        submitting: false,
        error: 'Erro inesperado: $e',
        failure: null,
      ));
    }
  }

  static ImportFailure classify(Object? cause) {
    final text = cause?.toString().toLowerCase() ?? '';
    if (text.contains('connection refused')) {
      return ImportFailure.connectionRefused;
    }
    if (text.contains('failed host lookup') ||
        text.contains('nodename nor servname') ||
        text.contains('no address associated')) {
      return ImportFailure.dns;
    }
    if (text.contains('timed out') || text.contains('timeout')) {
      return ImportFailure.timeout;
    }
    if (text.contains('401') ||
        text.contains('403') ||
        text.contains('unauthor')) {
      return ImportFailure.credentials;
    }
    return ImportFailure.unknown;
  }

  PlaylistType _tabToType(ImportTab tab) {
    switch (tab) {
      case ImportTab.xtream:
        return PlaylistType.xtream;
      case ImportTab.m3u:
        return PlaylistType.m3u;
      case ImportTab.upload:
        return PlaylistType.upload;
    }
  }
}
