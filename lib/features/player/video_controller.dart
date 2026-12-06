import 'dart:async';
import 'dart:io' show Platform;

import 'package:equatable/equatable.dart';
import 'package:fvp/fvp.dart' as fvp;
import 'package:video_player/video_player.dart';

import '../../core/debug_flags.dart';
import '../../core/di/injection.dart';
import '../../core/logging/app_logger.dart';
import '../../core/remote/remote_panel_service.dart';

/// Immutable snapshot of the player state.
class PlayerStatus extends Equatable {
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final bool buffering;

  /// While holding after a stall: how much is loaded ahead so far, out of
  /// [refillTarget]. Null when not holding.
  final Duration? refillLoaded;
  final Duration refillTarget;

  /// The picture stopped while it should be playing: the hardware decoder
  /// stopped answering and only a fresh player can recover.
  final bool stuck;

  const PlayerStatus({
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.buffering,
    this.refillLoaded,
    this.refillTarget = Duration.zero,
    this.stuck = false,
  });

  @override
  List<Object?> get props => [
    isPlaying,
    position,
    duration,
    buffering,
    refillLoaded,
    refillTarget,
    stuck,
  ];
}

/// An audio or subtitle track the stream offers. [id] is its number among
/// tracks of the same kind, as MDK counts them.
class MediaTrack extends Equatable {
  const MediaTrack({required this.id, required this.label});

  final int id;

  /// The track's title or language name; empty when the stream names neither.
  final String label;

  @override
  List<Object?> get props => [id, label];
}

/// Abstract interface that all player backends implement.
abstract class PlayerController {
  Future<void> initialize(String url, {Duration? startAt});
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setVolume(double v);
  double get volume;
  Stream<PlayerStatus> get status;
  Duration get position;
  Duration get duration;
  bool get isPlaying;
  String? get streamBadge;
  int? get currentBitRate;
  Future<void> release();
  List<MediaTrack> get audioTracks;
  List<MediaTrack> get subtitleTracks;
  int? get activeAudio;
  int? get activeSubtitle;
  void selectAudio(int id);
  void selectSubtitle(int? id);
  Future<void> dispose();
}

/// Concrete adapter that wraps [VideoPlayerController] and registers fvp once.
class VideoPlayerControllerAdapter implements PlayerController {
  static bool _fvpRegistered = false;

  VideoPlayerController? _controller;
  final _statusCtrl = StreamController<PlayerStatus>.broadcast();
  bool _initialized = false;
  double _volume = 1.0;

  bool get isInitialized => _initialized && _controller != null;

  VideoPlayerController get nativeController {
    assert(_controller != null, 'Call initialize() first');
    return _controller!;
  }

  @override
  Future<void> initialize(String url, {Duration? startAt}) async {
    if (!_fvpRegistered) {
      fvp.registerWith(
        options: Platform.isAndroid
            ? {
                'maxWidth': 1920,
                'maxHeight': 1088,
                'tunnel': false,
                'player': {
                  if (kAudioRenderer.isNotEmpty)
                    'audio.renderer': kAudioRenderer,
                  'buffer': '2000+60000',
                },
                'global': {'logLevel': kFvpCaptureBuild ? 'all' : 'info'},
              }
            : null,
      );
      _fvpRegistered = true;
    }

    _dropNative('reopen');
    _stuck = false;
    _frozenSince = null;
    _lastPosition = Duration.zero;

    final rawUri = Uri.parse(url);
    final effectiveUri = sl.isRegistered<RemotePanelService>()
        ? sl<RemotePanelService>().rewriteUri(rawUri)
        : rawUri;

    final c = VideoPlayerController.networkUrl(
      effectiveUri,
      viewType: Platform.isAndroid
          ? VideoViewType.platformView
          : VideoViewType.textureView,
    );
    _controller = c;
    await c.initialize();
    if (_controller != c) return;
    _initialized = true;
    _pendingStart = null;
    _endRefill();
    _isVod = _controller!.value.duration < const Duration(days: 1);
    if (startAt != null && startAt > Duration.zero) {
      if (Platform.isAndroid) {
        _pendingStart = startAt;
      } else {
        await _controller!.seekTo(startAt);
      }
    }

    _readTracks(c);

    _controller!.addListener(_onControllerUpdate);
    _watchdog?.cancel();
    _watchdog = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _checkStuck(),
    );
    _emit();
  }

  var _audioTracks = const <MediaTrack>[];
  var _subtitleTracks = const <MediaTrack>[];
  int? _activeAudio;
  int? _activeSubtitle;

  void _readTracks(VideoPlayerController c) {
    final info = c.getMediaInfo();
    List<MediaTrack> tracks(Iterable<Map<String, String>>? metadata) => [
      for (final (i, m) in (metadata ?? const <Map<String, String>>[]).indexed)
        MediaTrack(id: i, label: trackLabel(m)),
    ];
    _audioTracks = tracks(info?.audio?.map((t) => t.metadata));
    _subtitleTracks = tracks(info?.subtitle?.map((t) => t.metadata));
    _activeAudio =
        c.getActiveAudioTracks()?.firstOrNull ??
        (_audioTracks.isEmpty ? null : 0);
    c.setSubtitleTracks(const []);
    _activeSubtitle = null;
    appLog.info(
      'tracks: audio=${_audioTracks.map((t) => t.label).toList()} '
      'subtitles=${_subtitleTracks.map((t) => t.label).toList()}',
    );
  }

  static String trackLabel(Map<String, String> metadata) {
    final title = metadata['title']?.trim() ?? '';
    if (title.isNotEmpty) return title;
    final lang = (metadata['language'] ?? metadata['lang'] ?? '').trim();
    if (lang.isEmpty || lang == 'und') return '';
    return _languageNames[lang.toLowerCase()] ?? lang.toUpperCase();
  }

  static const _languageNames = {
    'en': 'English',
    'eng': 'English',
    'ar': 'العربية',
    'ara': 'العربية',
    'fr': 'Français',
    'fre': 'Français',
    'fra': 'Français',
    'es': 'Español',
    'spa': 'Español',
    'de': 'Deutsch',
    'ger': 'Deutsch',
    'deu': 'Deutsch',
    'it': 'Italiano',
    'ita': 'Italiano',
    'pt': 'Português',
    'por': 'Português',
    'tr': 'Türkçe',
    'tur': 'Türkçe',
    'ru': 'Русский',
    'rus': 'Русский',
    'hi': 'हिन्दी',
    'hin': 'हिन्दी',
    'ur': 'اردو',
    'urd': 'اردو',
    'fa': 'فارسی',
    'per': 'فارسی',
    'fas': 'فارسی',
    'nl': 'Nederlands',
    'dut': 'Nederlands',
    'nld': 'Nederlands',
  };
  @override
  List<MediaTrack> get audioTracks => _audioTracks;
  @override
  List<MediaTrack> get subtitleTracks => _subtitleTracks;
  @override
  int? get activeAudio => _activeAudio;
  @override
  int? get activeSubtitle => _activeSubtitle;

  @override
  void selectAudio(int id) {
    _lastSeekAt = DateTime.now();
    _controller?.setAudioTracks([id]);
    _activeAudio = id;
    appLog.info('audio track -> $id');
  }

  @override
  void selectSubtitle(int? id) {
    _lastSeekAt = DateTime.now();
    _controller?.setSubtitleTracks(id == null ? const [] : [id]);
    _activeSubtitle = id;
    appLog.info('subtitle track -> ${id ?? 'off'}');
  }

  static const stuckAfter = Duration(seconds: 12);
  static const stuckWithDataAfter = Duration(seconds: 60);

  Timer? _watchdog;
  Duration _lastPosition = Duration.zero;
  DateTime? _frozenSince;
  bool _stuck = false;

  void _checkStuck() {
    final c = _controller;
    if (c == null || _stuck) return;
    final v = c.value;
    final moved = v.position != _lastPosition;
    _lastPosition = v.position;
    if (!_wantPlay || moved) {
      _frozenSince = null;
      return;
    }
    final since = _frozenSince ??= DateTime.now();
    final frozen = DateTime.now().difference(since);
    final playing = v.isPlaying && !v.isBuffering && !_refilling;
    if ((playing && frozen >= stuckAfter) ||
        (!_refilling &&
            frozen >= stuckWithDataAfter &&
            _loadedAhead(v) >= const Duration(seconds: 10))) {
      _stuck = true;
      appLog.error(
        'picture stuck at ${v.position.inSeconds}s for ${frozen.inSeconds}s '
        '(buffering=${v.isBuffering}, ahead=${_loadedAhead(v).inSeconds}s): '
        'decoder not responding',
      );
      _emit();
    }
  }

  static int leakedPlayers = 0;

  Future<void> _dropNative(String why) {
    _endRefill();
    _watchdog?.cancel();
    _watchdog = null;
    final old = _controller;
    _controller = null;
    _initialized = false;
    if (old == null) return Future.value();
    old.removeListener(_onControllerUpdate);
    final watch = Stopwatch()..start();
    var done = false;
    var leaked = false;
    final alarm = Timer(const Duration(seconds: 5), () {
      if (done) return;
      leaked = true;
      leakedPlayers++;
      appLog.error(
        'player release ($why) not finished after 5 s: decoder leaked, '
        '$leakedPlayers so far',
      );
    });
    return old.dispose().then(
      (_) {
        done = true;
        alarm.cancel();
        if (leaked) leakedPlayers--;
        appLog.info(
          'player released ($why) in ${watch.elapsedMilliseconds} ms',
        );
      },
      onError: (Object e, StackTrace st) {
        done = true;
        alarm.cancel();
        appLog.handle(e, st, 'player release ($why) failed');
      },
    );
  }

  @override
  Future<void> release() async {
    _wantPlay = false;
    _pendingStart = null;
    _frozenSince = null;
    unawaited(_dropNative('background'));
  }

  void _onControllerUpdate() {
    final v = _controller?.value;
    if (v != null && v.hasError && v.errorDescription != _lastLoggedError) {
      _lastLoggedError = v.errorDescription;
      appLog.error('fvp error: ${v.errorDescription}');
    }
    _checkRefill();
    _emit();
  }

  static const refillAhead = Duration(seconds: 30);

  bool _isVod = false;
  static const _seekGrace = Duration(seconds: 10);
  DateTime _lastSeekAt = DateTime(0);
  bool _wantPlay = false;
  bool _refilling = false;
  DateTime? _refillSince;
  int _refillLoggedAt = 0;
  Timer? _refillTimer;

  Duration _loadedAhead(VideoPlayerValue v) {
    for (final r in v.buffered) {
      if (r.start <= v.position + const Duration(seconds: 1) &&
          r.end >= v.position) {
        return r.end - v.position;
      }
    }
    return Duration.zero;
  }

  void _checkRefill() {
    final c = _controller;
    if (c == null || !_isVod) return;
    final v = c.value;
    if (!_refilling) {
      if (_wantPlay &&
          _pendingStart == null &&
          DateTime.now().difference(_lastSeekAt) > _seekGrace &&
          v.isPlaying &&
          v.isBuffering &&
          v.position > const Duration(seconds: 3) &&
          _loadedAhead(v) < refillAhead) {
        _refilling = true;
        _refillSince = DateTime.now();
        _refillLoggedAt = 0;
        appLog.info(
          'stall at ${v.position.inSeconds}s: holding for '
          '${refillAhead.inSeconds}s of buffer',
        );
        unawaited(c.pause());
        _refillTimer = Timer.periodic(
          const Duration(milliseconds: 500),
          (_) {
            if (_controller != c) return;
            c.position.then((_) {
              _checkRefill();
              _emit();
            });
          },
        );
      }
      return;
    }
    final ahead = _loadedAhead(v);
    final secs = DateTime.now().difference(_refillSince!).inSeconds;
    if (secs >= _refillLoggedAt + 5) {
      _refillLoggedAt = secs;
      appLog.info('refill ${ahead.inSeconds}s loaded after ${secs}s');
    }
    final atEnd =
        v.duration > Duration.zero &&
        v.position + ahead >= v.duration - const Duration(seconds: 1);
    if (ahead >= refillAhead || atEnd) {
      final waited = DateTime.now().difference(_refillSince!);
      appLog.info(
        'refilled ${ahead.inSeconds}s in '
        '${waited.inMilliseconds} ms, playing on',
      );
      _endRefill();
      if (_wantPlay) unawaited(c.play());
    }
  }

  void _endRefill() {
    _refilling = false;
    _refillTimer?.cancel();
    _refillTimer = null;
  }

  String? _lastLoggedError;

  void _emit() {
    if (_statusCtrl.isClosed) return;
    final ctrl = _controller;
    if (ctrl == null) return;
    _statusCtrl.add(
      PlayerStatus(
        isPlaying: ctrl.value.isPlaying || _refilling,
        position: _pendingStart ?? ctrl.value.position,
        duration: ctrl.value.duration,
        buffering: ctrl.value.isBuffering || _refilling,
        refillLoaded: _refilling ? _loadedAhead(ctrl.value) : null,
        refillTarget: refillAhead,
        stuck: _stuck,
      ),
    );
  }

  Duration? _pendingStart;

  @override
  Future<void> play() async {
    _wantPlay = true;
    await _controller?.play();
    final target = _pendingStart;
    if (target != null) unawaited(_resumeOnceRolling(target));
  }

  Future<void> _resumeOnceRolling(Duration target) async {
    final c = _controller;
    if (c == null) return;
    await c.setVolume(0);
    final rolling = Completer<void>();
    void check() {
      final v = c.value;
      if (v.isPlaying &&
          !v.isBuffering &&
          v.position >= const Duration(seconds: 1)) {
        if (!rolling.isCompleted) rolling.complete();
      }
    }

    c.addListener(check);
    check();
    final opened = DateTime.now();
    await rolling.future.timeout(const Duration(seconds: 15), onTimeout: () {});
    c.removeListener(check);
    if (_controller != c) return;
    if (_pendingStart == target) {
      appLog.info(
        'resume seek to ${target.inSeconds}s after '
        '${DateTime.now().difference(opened).inMilliseconds} ms '
        '(at ${c.value.position.inMilliseconds} ms)',
      );
      _lastSeekAt = DateTime.now();
      await c.seekTo(target);
      _pendingStart = null;
    }
    if (_controller == c) await c.setVolume(_volume);
  }

  @override
  Future<void> pause() async {
    _wantPlay = false;
    _endRefill();
    await _controller?.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    _pendingStart = null;
    _lastSeekAt = DateTime.now();
    await _controller?.seekTo(position);
  }

  @override
  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    await _controller?.setVolume(_volume);
  }

  @override
  double get volume => _volume;

  @override
  Stream<PlayerStatus> get status => _statusCtrl.stream;

  @override
  Duration get position =>
      _pendingStart ?? _controller?.value.position ?? Duration.zero;

  @override
  Duration get duration => _controller?.value.duration ?? Duration.zero;

  @override
  bool get isPlaying => (_controller?.value.isPlaying ?? false) || _refilling;

  @override
  String? get streamBadge {
    final size = _controller?.value.size;
    if (size == null || size.isEmpty) return null;
    return '${size.width.toInt()}×${size.height.toInt()}';
  }

  @override
  int? get currentBitRate {
    if (!_initialized || _controller == null) return null;
    try {
      return _controller!.getMediaInfo()?.bitRate;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> dispose() async {
    await _statusCtrl.close();
    await _dropNative('close');
  }
}
