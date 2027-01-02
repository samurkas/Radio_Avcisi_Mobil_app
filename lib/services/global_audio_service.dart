import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../core/app_brand.dart';
import 'radio_audio_controller.dart';
import 'storage_service.dart';

enum AudioErrorCode { dropped, ended, timeout, unavailable, resumeFailed }

class NowPlayingStation {
  final String name;
  final String streamUrl;
  final String countryLabel;
  final String subtitle;
  final bool isSpoken;
  final String stationUuid;
  final String countryCode;
  final String language;
  final List<String> tags;

  const NowPlayingStation({
    required this.name,
    required this.streamUrl,
    this.countryLabel = '',
    this.subtitle = '',
    this.isSpoken = false,
    this.stationUuid = '',
    this.countryCode = '',
    this.language = '',
    this.tags = const [],
  });
}

class RadioAudioHandler extends BaseAudioHandler {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<PlaybackEvent>? _eventSub;
  StreamSubscription<IcyMetadata?>? _icySub;
  StreamSubscription<void>? _noisySub;
  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;
  Timer? _bufferingWatchdog;

  bool _wantsPlayback = false;
  bool _resumeAfterInterruption = false;
  int _sourceToken = 0;

  RadioPlaybackStatus _status = RadioPlaybackStatus.idle;
  String? _icyTitle;
  String? _error;
  AudioErrorCode? _errorCode;
  double _volume = 0.85;
  bool _muted = false;
  NowPlayingStation? _station;
  VoidCallback? onChanged;

  RadioAudioHandler() {
    unawaited(_configureSession());
    _stateSub = _player.playerStateStream.listen(_handlePlayerState);
    _eventSub = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace _) {
        if (_wantsPlayback) {
          _fail(AudioErrorCode.dropped, 'Yayın bağlantısı kesildi.');
        }
      },
    );
    _icySub = _player.icyMetadataStream.listen((meta) {
      final raw = meta?.info?.title?.trim();
      final next = (raw == null || raw.isEmpty) ? null : raw;
      if (next != _icyTitle) {
        _icyTitle = next;
        _pushMediaItem();
        onChanged?.call();
      }
    });
  }

  RadioPlaybackStatus get status => _status;
  String? get icyTitle => _icyTitle;
  String? get error => _error;
  AudioErrorCode? get errorCode => _errorCode;
  double get volume => _volume;
  bool get isMuted => _muted;
  NowPlayingStation? get station => _station;

  Future<void> _configureSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      _noisySub = session.becomingNoisyEventStream.listen((_) {
        if (_wantsPlayback) {
          unawaited(pause());
        }
      });
      _interruptionSub = session.interruptionEventStream.listen((event) {
        if (event.begin) {
          if (event.type == AudioInterruptionType.duck) {
            unawaited(_player.setVolume((_muted ? 0.0 : _volume) * 0.3));
          } else if (_wantsPlayback) {
            _resumeAfterInterruption = true;
            unawaited(_player.pause());
          }
        } else {
          if (event.type == AudioInterruptionType.duck) {
            unawaited(_player.setVolume(_muted ? 0.0 : _volume));
          } else if (_resumeAfterInterruption) {
            _resumeAfterInterruption = false;
            unawaited(play());
          }
        }
      });
    } catch (_) {
      // Ses oturumu yapılandırılamasa da çalma akışı devam eder.
    }
  }

  void _handlePlayerState(PlayerState state) {
    if (state.processingState == ProcessingState.completed && _wantsPlayback) {
      _fail(AudioErrorCode.ended, 'Canlı yayın sona erdi.');
      return;
    }
    if (state.playing && state.processingState == ProcessingState.ready) {
      _bufferingWatchdog?.cancel();
      _setStatus(RadioPlaybackStatus.playing);
    } else if (state.playing &&
        state.processingState == ProcessingState.buffering) {
      _setStatus(RadioPlaybackStatus.tuning);
      _startWatchdog();
    } else if (!state.playing &&
        state.processingState == ProcessingState.ready) {
      _bufferingWatchdog?.cancel();
      _setStatus(RadioPlaybackStatus.paused);
    }
    _broadcastPlaybackState(state);
  }

  void _startWatchdog() {
    if (_bufferingWatchdog?.isActive ?? false) return;
    _bufferingWatchdog = Timer(const Duration(seconds: 9), () {
      if (_wantsPlayback && _status == RadioPlaybackStatus.tuning) {
        _fail(AudioErrorCode.timeout, 'Yayın zaman aşımına uğradı.');
      }
    });
  }

  void _fail(AudioErrorCode code, String message) {
    _wantsPlayback = false;
    _bufferingWatchdog?.cancel();
    _errorCode = code;
    _error = message;
    _setStatus(RadioPlaybackStatus.error);
    _broadcastPlaybackState(_player.playerState);
  }

  void _setStatus(RadioPlaybackStatus next) {
    if (_status != next) {
      _status = next;
      onChanged?.call();
    }
  }

  void _pushMediaItem() {
    final s = _station;
    if (s == null) return;
    final subtitle = _icyTitle ??
        [s.countryLabel, s.subtitle].where((e) => e.isNotEmpty).join(' · ');
    mediaItem.add(
      MediaItem(
        id: s.streamUrl,
        title: s.name,
        artist: subtitle.isEmpty ? AppBrand.appName : subtitle,
        album: AppBrand.appName,
      ),
    );
  }

  void _broadcastPlaybackState(PlayerState state) {
    final playing = state.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.stop,
        ],
        systemActions: const {MediaAction.stop},
        androidCompactActionIndices: const [0, 1],
        processingState: switch (state.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
      ),
    );
  }

  Future<bool> loadAndPlay(NowPlayingStation next) async {
    final token = ++_sourceToken;
    _station = next;
    _icyTitle = null;
    _error = null;
    _errorCode = null;
    _wantsPlayback = false;
    _resumeAfterInterruption = false;
    _bufferingWatchdog?.cancel();
    _setStatus(RadioPlaybackStatus.tuning);
    _pushMediaItem();
    try {
      await _player.stop();
      if (token != _sourceToken) return false;
      await _player.setVolume(_muted ? 0.0 : _volume);
      await _player.setUrl(next.streamUrl).timeout(const Duration(seconds: 5));
      if (token != _sourceToken) return false;
      _wantsPlayback = true;
      _startWatchdog();
      unawaited(
        _player.play().catchError((Object _) {
          if (token == _sourceToken) {
            _fail(AudioErrorCode.unavailable, 'Bu kanal şu anda çalmıyor.');
          }
        }),
      );
      return true;
    } catch (_) {
      if (token == _sourceToken) {
        _fail(
          AudioErrorCode.unavailable,
          'Bu kanal şu anda çalmıyor. Başka bir kanal seçebilirsin.',
        );
      }
      return false;
    }
  }

  Future<void> setVolumeValue(double value) async {
    _volume = value.clamp(0.0, 1.0);
    if (_volume > 0 && _muted) _muted = false;
    await _player.setVolume(_muted ? 0.0 : _volume);
    onChanged?.call();
  }

  Future<void> toggleMuteValue() async {
    _muted = !_muted;
    await _player.setVolume(_muted ? 0.0 : _volume);
    onChanged?.call();
  }

  @override
  Future<void> play() async {
    if (_station == null) return;
    _error = null;
    _errorCode = null;
    _wantsPlayback = true;
    _setStatus(RadioPlaybackStatus.tuning);
    _startWatchdog();
    try {
      if (_player.processingState == ProcessingState.idle) {
        await _player
            .setUrl(_station!.streamUrl)
            .timeout(const Duration(seconds: 5));
      }
      unawaited(
        _player.play().catchError((Object _) {
          _fail(AudioErrorCode.resumeFailed, 'Yayın yeniden başlatılamadı.');
        }),
      );
    } catch (_) {
      _fail(AudioErrorCode.resumeFailed, 'Yayın yeniden başlatılamadı.');
    }
  }

  @override
  Future<void> pause() async {
    _wantsPlayback = false;
    _resumeAfterInterruption = false;
    _bufferingWatchdog?.cancel();
    await _player.pause();
    _setStatus(RadioPlaybackStatus.paused);
    _broadcastPlaybackState(_player.playerState);
  }

  @override
  Future<void> stop() async {
    _sourceToken++;
    _wantsPlayback = false;
    _resumeAfterInterruption = false;
    _bufferingWatchdog?.cancel();
    await _player.stop();
    _station = null;
    _icyTitle = null;
    _error = null;
    _errorCode = null;
    _setStatus(RadioPlaybackStatus.idle);
    _broadcastPlaybackState(_player.playerState);
    await super.stop();
  }

  Future<void> disposeResources() async {
    _bufferingWatchdog?.cancel();
    await _stateSub?.cancel();
    await _eventSub?.cancel();
    await _icySub?.cancel();
    await _noisySub?.cancel();
    await _interruptionSub?.cancel();
    await _player.dispose();
  }
}

/// Uygulama genelinde arka plan sesi, ICY bilgisi ve uyku zamanlayıcısını yönetir.
class GlobalAudioController extends ChangeNotifier {
  final RadioAudioHandler? _handler;
  RadioAudioController? _fallback;
  final StorageService _storage;

  NowPlayingStation? _fallbackStation;
  String? _fallbackError;
  AudioErrorCode? _fallbackErrorCode;
  double _volume = 0.85;
  bool _muted = false;

  Timer? _sleepTimer;
  Timer? _fadeTimer;
  Duration? _sleepRemaining;
  Duration? _sleepPreset;
  bool _disposed = false;

  GlobalAudioController({
    this._handler,
    StorageService? storage,
  }) : _storage = storage ?? StorageService() {
    if (_handler != null) {
      _handler.onChanged = _notifySafely;
    }
  }

  static Future<GlobalAudioController> init({StorageService? storage}) async {
    if (kIsWeb) {
      final ctrl = GlobalAudioController(storage: storage);
      await ctrl.loadSavedVolume();
      return ctrl;
    }
    try {
      final handler = await AudioService.init(
        builder: RadioAudioHandler.new,
        config: const AudioServiceConfig(
          androidNotificationChannelId: '${AppBrand.packageId}.audio',
          androidNotificationChannelName: AppBrand.appName,
          androidNotificationIcon: 'drawable/ic_stat_radio',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
      final ctrl = GlobalAudioController(handler: handler, storage: storage);
      await ctrl.loadSavedVolume();
      return ctrl;
    } catch (e) {
      debugPrint('Arka plan ses servisi başlatılamadı: ${e.runtimeType}');
      return GlobalAudioController(storage: storage);
    }
  }

  Future<void> loadSavedVolume() async {
    try {
      final stats = await _storage.loadStats();
      await setVolume(stats.volume, persist: false);
    } catch (_) {
      // Varsayılan ses seviyesiyle devam et.
    }
  }

  RadioAudioController _ensureFallback() {
    final existing = _fallback;
    if (existing != null) return existing;
    final created = RadioAudioController();
    created.addListener(_notifySafely);
    created.onUnexpectedPlaybackFailure = () {
      _fallbackErrorCode = AudioErrorCode.dropped;
      _fallbackError = 'Yayın kesildi. Tekrar deneyebilirsin.';
      _notifySafely();
    };
    _fallback = created;
    return created;
  }

  NowPlayingStation? get activeStation => _handler?.station ?? _fallbackStation;

  RadioPlaybackStatus get status =>
      _handler?.status ?? _fallback?.status ?? RadioPlaybackStatus.idle;

  bool get isPlaying => status == RadioPlaybackStatus.playing;
  bool get isTuning => status == RadioPlaybackStatus.tuning;
  String? get icyTitle => _handler?.icyTitle;
  String? get error => _handler?.error ?? _fallbackError;
  AudioErrorCode? get errorCode => _handler?.errorCode ?? _fallbackErrorCode;
  double get volume => _handler?.volume ?? _volume;
  bool get isMuted => _handler?.isMuted ?? _muted;
  Duration? get sleepRemaining => _sleepRemaining;
  Duration? get sleepPreset => _sleepPreset;

  Future<bool> playListening(NowPlayingStation station) async {
    _cancelFade();
    _fallbackError = null;
    _fallbackErrorCode = null;
    if (_handler != null) {
      final ok = await _handler.loadAndPlay(station);
      _notifySafely();
      return ok;
    }
    _fallbackStation = station;
    _notifySafely();
    final fb = _ensureFallback();
    await fb.setVolume(_muted ? 0.0 : _volume);
    final ok = await fb.playUrl(station.streamUrl);
    if (!ok) {
      _fallbackErrorCode = AudioErrorCode.unavailable;
      _fallbackError = 'Bu kanal şu anda çalmıyor. Başka bir kanal seçebilirsin.';
    }
    _notifySafely();
    return ok;
  }

  Future<void> togglePlayPause() async {
    if (activeStation == null) return;
    _cancelFade();
    if (_handler != null) {
      if (isPlaying || isTuning) {
        await _handler.pause();
      } else {
        await _handler.play();
      }
      _notifySafely();
      return;
    }
    final fb = _ensureFallback();
    if (isPlaying || isTuning) {
      await fb.pause();
    } else {
      await fb.resume();
    }
    _notifySafely();
  }

  Future<void> pauseListeningForChallenge() async {
    if (activeStation == null || (!isPlaying && !isTuning)) return;
    _cancelFade();
    if (_handler != null) {
      await _handler.pause();
    } else {
      await _fallback?.pause();
    }
    _notifySafely();
  }

  Future<void> stopListening() async {
    setSleepTimer(null);
    _cancelFade();
    if (_handler != null) {
      await _handler.stop();
    } else {
      await _fallback?.stop();
      _fallbackStation = null;
      _fallbackError = null;
      _fallbackErrorCode = null;
    }
    _notifySafely();
  }

  Future<void> setVolume(double value, {bool persist = false}) async {
    final clamped = value.clamp(0.0, 1.0);
    _volume = clamped;
    if (clamped > 0 && _muted) _muted = false;
    if (_handler != null) {
      await _handler.setVolumeValue(clamped);
    } else {
      await _fallback?.setVolume(clamped);
    }
    if (persist) {
      unawaited(_storage.saveVolume(clamped));
    }
    _notifySafely();
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    if (_handler != null) {
      await _handler.toggleMuteValue();
    } else {
      await _fallback?.toggleMute();
    }
    _notifySafely();
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _cancelFade();
    if (duration == null || duration <= Duration.zero) {
      _sleepRemaining = null;
      _sleepPreset = null;
      _notifySafely();
      return;
    }
    _sleepPreset = duration;
    _sleepRemaining = duration;
    _notifySafely();
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      final current = _sleepRemaining;
      if (current == null) {
        timer.cancel();
        return;
      }
      final next = current - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        timer.cancel();
        _sleepRemaining = null;
        _sleepPreset = null;
        _notifySafely();
        unawaited(_fadeOutAndPause());
      } else {
        _sleepRemaining = next;
        _notifySafely();
      }
    });
  }

  Future<void> _fadeOutAndPause() async {
    final savedVolume = volume;
    const steps = 8;
    for (var i = steps - 1; i >= 0; i--) {
      if (_disposed || activeStation == null) return;
      final level = savedVolume * (i / steps);
      if (_handler != null) {
        await _handler.setVolumeValue(level);
      } else {
        await _fallback?.setVolume(level);
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    if (_handler != null) {
      await _handler.pause();
      await _handler.setVolumeValue(savedVolume);
    } else {
      await _fallback?.pause();
      await _fallback?.setVolume(savedVolume);
    }
    _volume = savedVolume;
    _notifySafely();
  }

  void _cancelFade() {
    _fadeTimer?.cancel();
    _fadeTimer = null;
  }

  void _notifySafely() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sleepTimer?.cancel();
    _fadeTimer?.cancel();
    if (_handler != null) {
      _handler.onChanged = null;
    }
    _fallback?.removeListener(_notifySafely);
    _fallback?.dispose();
    super.dispose();
  }
}
