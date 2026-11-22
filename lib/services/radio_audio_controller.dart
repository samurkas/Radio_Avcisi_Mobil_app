import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/game_models.dart';

enum RadioPlaybackStatus {
  idle,
  tuning,
  playing,
  paused,
  error,
}

class RadioAudioController extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();

  RadioPlaybackStatus _status = RadioPlaybackStatus.idle;
  double _volume = 0.85;
  bool _isMuted = false;
  String? _lastError;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<PlaybackEvent>? _playbackEventSub;
  Timer? _bufferingWatchdog;
  VoidCallback? onUnexpectedPlaybackFailure;

  RadioAudioController() {
    _playerStateSub = _player.playerStateStream.listen((state) {
      if (state.playing && state.processingState == ProcessingState.ready) {
        _bufferingWatchdog?.cancel();
        _setStatus(RadioPlaybackStatus.playing);
      } else if (state.playing &&
          state.processingState == ProcessingState.buffering) {
        _setStatus(RadioPlaybackStatus.tuning);
        _startBufferingWatchdog();
      } else if (!state.playing &&
          state.processingState == ProcessingState.ready) {
        _bufferingWatchdog?.cancel();
        _setStatus(RadioPlaybackStatus.paused);
      }
    });

    _playbackEventSub = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace _) {
        _bufferingWatchdog?.cancel();
        _lastError = error.toString();
        _setStatus(RadioPlaybackStatus.error);
        onUnexpectedPlaybackFailure?.call();
      },
    );
  }

  RadioPlaybackStatus get status => _status;
  double get volume => _volume;
  bool get isMuted => _isMuted;
  bool get isPlaying => _status == RadioPlaybackStatus.playing;
  bool get isTuning => _status == RadioPlaybackStatus.tuning;
  String? get lastError => _lastError;

  void _startBufferingWatchdog() {
    _bufferingWatchdog?.cancel();
    _bufferingWatchdog = Timer(const Duration(seconds: 7), () {
      if (_status == RadioPlaybackStatus.tuning) {
        _lastError = 'Yayın zaman aşımına uğradı';
        _setStatus(RadioPlaybackStatus.error);
        onUnexpectedPlaybackFailure?.call();
      }
    });
  }

  /// Akışı anti-spoiler kuralına uygun şekilde başlatır.
  /// 3.5 saniye içinde bağlantı kurulmazsa false döndürür.
  Future<bool> playStation(VerifiedStation station) async {
    _bufferingWatchdog?.cancel();
    _lastError = null;
    _setStatus(RadioPlaybackStatus.tuning);

    try {
      await _player.stop();
      await _player.setVolume(_isMuted ? 0.0 : _volume);

      await _player
          .setUrl(
            station.streamUrl,
            headers: const {
              'User-Agent': 'RadyoAvcisi/1.1 (Flutter Player)',
              'Icy-MetaData': '0',
            },
          )
          .timeout(const Duration(milliseconds: 3500));

      unawaited(_player.play());
      _startBufferingWatchdog();
      return true;
    } catch (e) {
      _bufferingWatchdog?.cancel();
      _lastError = e.toString();
      _setStatus(RadioPlaybackStatus.error);
      return false;
    }
  }

  Future<void> pause() async {
    _bufferingWatchdog?.cancel();
    try {
      await _player.pause();
      _setStatus(RadioPlaybackStatus.paused);
    } catch (_) {}
  }

  Future<void> resume() async {
    try {
      unawaited(_player.play());
      _setStatus(RadioPlaybackStatus.playing);
    } catch (_) {}
  }

  Future<void> stop() async {
    _bufferingWatchdog?.cancel();
    try {
      await _player.stop();
      _setStatus(RadioPlaybackStatus.idle);
    } catch (_) {}
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    if (_volume > 0 && _isMuted) {
      _isMuted = false;
    }
    await _player.setVolume(_isMuted ? 0.0 : _volume);
    notifyListeners();
  }

  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    await _player.setVolume(_isMuted ? 0.0 : _volume);
    notifyListeners();
  }

  void _setStatus(RadioPlaybackStatus next) {
    if (_status != next) {
      _status = next;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _bufferingWatchdog?.cancel();
    _playerStateSub?.cancel();
    _playbackEventSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
