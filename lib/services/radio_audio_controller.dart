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
  bool _disposed = false;
  bool _foreground = true;
  bool _wantsPlayback = false;
  int _source = 0;
  VoidCallback? onUnexpectedPlaybackFailure;

  RadioAudioController() {
    _playerStateSub = _player.playerStateStream.listen((state) {
      if (_disposed) return;
      if (state.processingState == ProcessingState.completed &&
          _wantsPlayback) {
        _fail('Canlı yayın sona erdi.');
        return;
      }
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
        if (_wantsPlayback) _fail(error.toString());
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
    if (_bufferingWatchdog?.isActive ?? false) return;
    _bufferingWatchdog = Timer(const Duration(seconds: 7), () {
      if (_wantsPlayback && _status == RadioPlaybackStatus.tuning) {
        _fail('Yayın zaman aşımına uğradı.');
      }
    });
  }

  void _fail(String message) {
    if (_disposed || !_wantsPlayback) return;
    _wantsPlayback = false;
    _bufferingWatchdog?.cancel();
    _lastError = message;
    _setStatus(RadioPlaybackStatus.error);
    onUnexpectedPlaybackFailure?.call();
  }

  Future<bool> playStation(VerifiedStation station) => playUrl(station.streamUrl);

  Future<bool> playUrl(String url) async {
    final source = ++_source;
    _wantsPlayback = false;
    _bufferingWatchdog?.cancel();
    _lastError = null;
    _setStatus(RadioPlaybackStatus.tuning);
    try {
      await _player.stop();
      if (_disposed || source != _source) return false;
      await _player
          .setUrl(url)
          .timeout(const Duration(milliseconds: 3500));
      if (_disposed || source != _source) return false;
      _wantsPlayback = true;
      if (_foreground) _startPlayback(source);
      return true;
    } catch (e) {
      if (!_disposed && source == _source) {
        _lastError = e.toString();
        _setStatus(RadioPlaybackStatus.error);
      }
      return false;
    }
  }

  void _startPlayback(int source) {
    _setStatus(RadioPlaybackStatus.tuning);
    _startBufferingWatchdog();
    unawaited(_player.play().catchError((Object e) {
      if (source == _source) _fail(e.toString());
    }));
  }

  void setForeground(bool foreground) {
    if (_foreground == foreground || _disposed) return;
    _foreground = foreground;
    if (!_wantsPlayback) return;
    if (foreground) {
      _startPlayback(_source);
    } else {
      _bufferingWatchdog?.cancel();
      unawaited(_player.pause());
    }
  }

  Future<void> pause() async {
    _wantsPlayback = false;
    _bufferingWatchdog?.cancel();
    await _player.pause();
  }

  Future<void> resume() async {
    if (_disposed || !_foreground) return;
    _wantsPlayback = true;
    _startPlayback(_source);
  }

  Future<void> stop() async {
    _source++;
    _wantsPlayback = false;
    _bufferingWatchdog?.cancel();
    await _player.stop();
    _setStatus(RadioPlaybackStatus.idle);
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    if (_volume > 0 && _isMuted) {
      _isMuted = false;
    }
    await _player.setVolume(_isMuted ? 0.0 : _volume);
    if (!_disposed) notifyListeners();
  }

  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    await _player.setVolume(_isMuted ? 0.0 : _volume);
    if (!_disposed) notifyListeners();
  }

  void _setStatus(RadioPlaybackStatus next) {
    if (!_disposed && _status != next) {
      _status = next;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _bufferingWatchdog?.cancel();
    _playerStateSub?.cancel();
    _playbackEventSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}
