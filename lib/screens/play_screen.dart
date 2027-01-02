import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../core/app_strings.dart';
import '../models/game_models.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/radio_audio_controller.dart';
import '../services/scoring_service.dart';
import '../services/station_queue_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/choice_grid.dart';
import '../widgets/radio_player_card.dart';
import '../widgets/round_reveal_card.dart';
import '../widgets/studio.dart';
import '../widgets/world_map_picker.dart';
import 'summary_screen.dart';

class PlayScreen extends StatefulWidget {
  final GameMode mode;
  final PlayerStats initialStats;
  final LibraryService? library;
  final LeagueService? league;
  final bool signedIn;

  const PlayScreen({
    super.key,
    required this.mode,
    required this.initialStats,
    this.library,
    this.league,
    this.signedIn = false,
  });

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> with WidgetsBindingObserver {
  static const int _fixedRounds = 5;
  static const int _endlessLives = 3;

  late final StationQueueService _queueService;
  late final RadioAudioController _audioController;
  final StorageService _storage = StorageService();
  final FocusNode _keyboardFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  PreparedRound? _currentRound;
  RoundResult? _currentResult;
  CountryMeta? _selectedChoice;
  final List<RoundResult> _results = <RoundResult>[];

  int _roundNumber = 1;
  int _totalPoints = 0;
  int _livesRemaining = _endlessLives;
  double _timeRemaining = ScoringService.defaultRoundSeconds;
  double _totalRoundTime = ScoringService.defaultRoundSeconds;
  double _dialSeed = 0.35;

  bool _isLoadingRound = true;
  bool _hintUsed = false;
  String? _hintText;
  bool _timeExpired = false;
  bool _extendedTime = false;
  bool _foreground = true;
  bool _advancing = false;
  final Set<String> _brokenUrls = {};
  String? _loadError;

  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _queueService = StationQueueService(mode: widget.mode);
    _audioController = RadioAudioController();
    _audioController.setVolume(widget.initialStats.volume);
    _audioController.onUnexpectedPlaybackFailure = _handleUnexpectedStreamDrop;

    _loadNextRound();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _audioController.setForeground(_foreground);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    unawaited(_storage.saveVolume(_audioController.volume));
    _scrollController.dispose();
    _keyboardFocusNode.dispose();
    _audioController.dispose();
    _queueService.dispose();
    super.dispose();
  }

  bool get _isLastRound {
    if (widget.mode == GameMode.endless) {
      return _livesRemaining <= 0;
    }
    return _roundNumber >= _fixedRounds;
  }

  Future<bool> _confirmExit() async {
    final z = context.zonara;
    final l = context.l10n;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: z.surface,
        title: Text(l.t('Oyundan çıkılsın mı?', 'Leave practice game?')),
        content: Text(
          l.t(
            'Mevcut oyun ilerlemen kaydedilmeyecek. Ana menüye dönmek istediğine emin misin?',
            'Your current practice progress will not be saved. Are you sure you want to leave?',
          ),
          style: TextStyle(color: z.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.t('Devam Et', 'Keep playing')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: z.coral,
              foregroundColor: Colors.white,
            ),
            child: Text(l.t('Çık', 'Leave')),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  Future<void> _loadNextRound() async {
    _brokenUrls.clear();
    _countdownTimer?.cancel();
    setState(() {
      _currentRound = null;
      _isLoadingRound = true;
      _loadError = null;
      _currentResult = null;
      _selectedChoice = null;
      _hintUsed = false;
      _hintText = null;
      _timeExpired = false;
      _extendedTime = false;
      _totalRoundTime = ScoringService.defaultRoundSeconds;
      _timeRemaining = ScoringService.defaultRoundSeconds;
      _dialSeed = 0.12 + Random().nextDouble() * 0.76;
    });

    try {
      final prepared = await _queueService.fetchNextRound();
      if (!mounted) return;

      await _startPreparedRound(prepared);
    } catch (_) {
      if (!mounted) return;
      final l = context.l10n;
      setState(() {
        _isLoadingRound = false;
        _loadError = l.t(
          'Canlı radyo istasyonlarına bağlanılamadı. İnternet bağlantını kontrol edip tekrar dene.',
          'Could not connect to live radio stations. Check your connection and try again.',
        );
      });
    }
  }

  Future<void> _startPreparedRound(PreparedRound prepared) async {
    setState(() {
      _currentRound = prepared;
    });

    final played = await _audioController.playStation(prepared.station);
    if (!mounted) return;

    if (!played || _audioController.status == RadioPlaybackStatus.error) {
      _brokenUrls.add(prepared.station.streamUrl);
      if (_brokenUrls.length >= 4) throw StateError('Yayın başlatılamadı.');
      final replacement = await _queueService.reportBrokenAndGetReplacement(
        prepared,
        excludedUrls: _brokenUrls,
      );
      if (mounted) await _startPreparedRound(replacement);
      return;
    }

    setState(() {
      _isLoadingRound = false;
    });

    if (widget.initialStats.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    _startCountdown();
  }

  void _handleUnexpectedStreamDrop() {
    if (!mounted || _isLoadingRound || _currentResult != null) return;
    if (_loadError != null || _timeExpired) return;
    _skipBrokenStation(silent: true);
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_currentResult != null) {
        timer.cancel();
        return;
      }

      if (!_foreground || !_audioController.isPlaying) return;
      setState(() {
        _timeRemaining = max(0.0, _timeRemaining - 0.1);
        if (_timeRemaining <= 0.0) {
          _timeExpired = true;
          unawaited(_audioController.pause());
          timer.cancel();
        }
      });
    });
  }

  void _onExtendTime() {
    if (_currentResult != null || _extendedTime) return;
    setState(() {
      _timeExpired = false;
      _extendedTime = true;
      _timeRemaining = 10.0;
      _totalRoundTime = 10.0;
    });
    if (!_audioController.isPlaying) {
      _audioController.resume();
    }
    _startCountdown();
  }

  void _onUseHint() {
    final round = _currentRound;
    if (round == null || _hintUsed || _currentResult != null) return;
    final l = context.l10n;

    final tags = round.station.tags
        .where(
          (t) =>
              !t.toLowerCase().contains(round.country.nameEn.toLowerCase()) &&
              !t.toLowerCase().contains(round.country.nameTr.toLowerCase()),
        )
        .take(2)
        .toList();

    final parts = <String>[
      l.t(
        'Kıta: ${l.continentLabel(round.country.continent)}',
        'Continent: ${l.continentLabel(round.country.continent)}',
      ),
      if (tags.isNotEmpty)
        l.t('Tarz: ${tags.join(', ')}', 'Tags: ${tags.join(', ')}'),
    ];

    setState(() {
      _hintUsed = true;
      _hintText = parts.join('  •  ');
    });
  }

  Future<void> _skipBrokenStation({bool silent = false}) async {
    final round = _currentRound;
    if (round == null ||
        _loadError != null ||
        _currentResult != null ||
        _isLoadingRound) {
      return;
    }

    _countdownTimer?.cancel();
    setState(() {
      _isLoadingRound = true;
    });

    if (!silent && mounted) {
      final l = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l.t(
              'Yeni canlı frekans aranıyor (puan kaybı yok)...',
              'Finding a new live stream (no penalty)...',
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }

    try {
      await _audioController.stop();
      if (!mounted) return;
      _brokenUrls.add(round.station.streamUrl);
      if (silent && _brokenUrls.length >= 4) throw StateError('Yayın kesildi.');
      final replacement = await _queueService.reportBrokenAndGetReplacement(
        round,
        excludedUrls: _brokenUrls,
      );
      if (!mounted) return;
      _timeRemaining = ScoringService.defaultRoundSeconds;
      _totalRoundTime = ScoringService.defaultRoundSeconds;
      _timeExpired = false;
      _extendedTime = false;
      _hintUsed = false;
      _hintText = null;
      await _startPreparedRound(replacement);
    } catch (_) {
      if (!mounted) return;
      final l = context.l10n;
      setState(() {
        _isLoadingRound = false;
        _loadError = l.t(
          'Frekans değiştirilemedi. Lütfen tekrar dene.',
          'Could not switch station. Please try again.',
        );
      });
    }
  }

  void _onSelectChoice(CountryMeta guessed) {
    final round = _currentRound;
    if (round == null ||
        _loadError != null ||
        _currentResult != null ||
        _isLoadingRound) {
      return;
    }

    _countdownTimer?.cancel();
    final isCorrect = guessed == round.country;
    final points = ScoringService.calculateChoiceScore(
      isCorrect: isCorrect,
      timeRemaining: _timeRemaining,
      totalTime: _totalRoundTime,
      usedHint: _hintUsed,
      extendedTime: _extendedTime,
    );

    _finalizeRound(
      RoundResult(
        roundNumber: _roundNumber,
        station: round.station,
        correctCountry: round.country,
        guessedCountry: guessed,
        isCorrect: isCorrect,
        timeRemaining: _timeRemaining,
        usedHint: _hintUsed,
        points: points,
      ),
      selectedChoice: guessed,
    );
  }

  void _onSubmitMapGuess(LatLng point, CountryMeta nearestCountry) {
    final round = _currentRound;
    if (round == null ||
        _loadError != null ||
        _currentResult != null ||
        _isLoadingRound) {
      return;
    }

    _countdownTimer?.cancel();
    final distanceKm = ScoringService.haversineDistanceKm(
      point.latitude,
      point.longitude,
      round.station.lat,
      round.station.lng,
    );

    final exactCountryMatch =
        nearestCountry == round.country || distanceKm <= 180.0;
    final points = ScoringService.calculateMapScore(
      distanceKm: distanceKm,
      exactCountryMatch: exactCountryMatch,
      usedHint: _hintUsed,
    );

    _finalizeRound(
      RoundResult(
        roundNumber: _roundNumber,
        station: round.station,
        correctCountry: round.country,
        guessedCountry: nearestCountry,
        guessedLat: point.latitude,
        guessedLng: point.longitude,
        isCorrect: exactCountryMatch,
        distanceKm: distanceKm,
        timeRemaining: _timeRemaining,
        usedHint: _hintUsed,
        points: points,
      ),
    );
  }

  void _finalizeRound(RoundResult result, {CountryMeta? selectedChoice}) {
    unawaited(_audioController.pause());
    if (result.isCorrect) {
      unawaited(
        widget.library?.recordChallengeDiscovery(
          result.correctCountry.code,
          stationName: result.station.name,
          league: widget.league,
          signedIn: widget.signedIn,
        ),
      );
    }
    if (widget.initialStats.hapticsEnabled) {
      if (result.isCorrect) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }

    setState(() {
      _selectedChoice = selectedChoice;
      _currentResult = result;
      _results.add(result);
      _totalPoints += result.points;
      if (widget.mode == GameMode.endless && !result.isCorrect) {
        _livesRemaining = max(0, _livesRemaining - 1);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _onNextOrFinish() async {
    if (_advancing || _currentResult == null) return;
    _advancing = true;
    try {
      await _storage.saveVolume(_audioController.volume);
      if (!mounted) return;

      if (_isLastRound) {
        await _audioController.stop();
        final updated = await _storage.recordGameFinished(
          mode: widget.mode,
          results: _results,
          totalPoints: _totalPoints,
          now: _queueService.sessionDate,
        );
        if (!mounted) return;
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => SummaryScreen(
              mode: widget.mode,
              results: _results,
              totalPoints: _totalPoints,
              updatedStats: updated,
              library: widget.library,
              league: widget.league,
              signedIn: widget.signedIn,
            ),
          ),
        );
        return;
      }

      setState(() {
        _roundNumber++;
        _currentRound = null;
      });
      await _loadNextRound();
    } finally {
      _advancing = false;
    }
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    if (widget.mode == GameMode.map ||
        _currentResult != null ||
        _isLoadingRound) {
      return;
    }
    final round = _currentRound;
    if (round == null) return;

    final keyMap = {
      LogicalKeyboardKey.digit1: 0,
      LogicalKeyboardKey.digit2: 1,
      LogicalKeyboardKey.digit3: 2,
      LogicalKeyboardKey.digit4: 3,
    };

    final idx = keyMap[event.logicalKey];
    if (idx != null && idx < round.choices.length) {
      _onSelectChoice(round.choices[idx]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final round = _currentRound;
    final headerTitle = widget.mode == GameMode.endless
        ? l.t('Tur $_roundNumber', 'Round $_roundNumber')
        : l.t(
            'Tur $_roundNumber / $_fixedRounds',
            'Round $_roundNumber / $_fixedRounds',
          );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await _confirmExit();
        if (leave && mounted) {
          await _audioController.stop();
          if (context.mounted) Navigator.of(context).pop();
        }
      },
      child: KeyboardListener(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Scaffold(
          appBar: AppBar(
            leading: LocalizedBackButton(
              onPressed: () async {
                final leave = await _confirmExit();
                if (leave && mounted) {
                  await _audioController.stop();
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
            ),
            title: Text(
              '${l.gameModeLabel(widget.mode)} • $headerTitle',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              if (widget.mode == GameMode.endless)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(
                    children: List.generate(
                      _endlessLives,
                      (i) => Icon(
                        i < _livesRemaining
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: i < _livesRemaining ? z.coral : z.textSecondary,
                        size: 20,
                      ),
                    ),
                  ),
                )
              else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Text(
                      l.pointsShort(_totalPoints),
                      style: TextStyle(
                        color: z.amber,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: _loadError != null
                ? _ErrorView(
                    message: _loadError!,
                    onRetry: () {
                      if (!_isLoadingRound) _loadNextRound();
                    },
                  )
                : ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      if (widget.mode != GameMode.endless) ...[
                        _RoundProgressBar(
                          totalRounds: _fixedRounds,
                          currentRound: _roundNumber,
                          results: _results,
                        ),
                        const SizedBox(height: 12),
                      ],
                      RadioPlayerCard(
                        audioController: _audioController,
                        timeRemaining: _timeRemaining,
                        totalTime: _totalRoundTime,
                        dialSeed: _dialSeed,
                        hintUsed: _hintUsed,
                        hintText: _hintText,
                        canInteract: !_isLoadingRound && _currentResult == null,
                        timeExpired: _timeExpired,
                        extendedTime: _extendedTime,
                        onUseHint: _onUseHint,
                        onExtendTime: _onExtendTime,
                        onSkipBroken: () => _skipBrokenStation(),
                        onTogglePlayPause: () {
                          if (_audioController.isPlaying) {
                            _audioController.pause();
                          } else {
                            _audioController.resume();
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_isLoadingRound || round == null)
                        const _TuningPlaceholder()
                      else ...[
                        if (widget.mode == GameMode.map)
                          WorldMapPicker(
                            revealed: _currentResult != null,
                            enabled: !_isLoadingRound,
                            actualLocation: LatLng(
                              round.station.lat,
                              round.station.lng,
                            ),
                            actualCountry: round.country,
                            onSubmitGuess: _onSubmitMapGuess,
                          )
                        else
                          ChoiceGrid(
                            choices: round.choices,
                            selectedCountry: _selectedChoice,
                            correctCountry: round.country,
                            revealed: _currentResult != null,
                            enabled: !_isLoadingRound,
                            onSelect: _onSelectChoice,
                          ),
                        if (_currentResult != null) ...[
                          const SizedBox(height: 16),
                          RoundRevealCard(
                            result: _currentResult!,
                            isLastRound: _isLastRound,
                            onNext: _onNextOrFinish,
                            library: widget.library,
                            league: widget.league,
                            signedIn: widget.signedIn,
                          ),
                        ],
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _TuningPlaceholder extends StatelessWidget {
  const _TuningPlaceholder();

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
      decoration: BoxDecoration(
        color: z.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: z.border),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(strokeWidth: 3, color: z.amber),
          ),
          const SizedBox(height: 14),
          Text(
            l.t(
              'Canlı dünya radyosu doğrulanıyor...',
              'Verifying live world stream...',
            ),
            style: TextStyle(
              color: z.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l.t(
              'Yalnızca çalışan ve canlı yayınlar getirilir.',
              'Only active live broadcasts are loaded.',
            ),
            style: TextStyle(color: z.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, color: z.coral, size: 48),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: z.textPrimary, fontSize: 15),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l.t('Tekrar Dene', 'Try Again')),
              style: FilledButton.styleFrom(
                backgroundColor: z.amber,
                foregroundColor: z.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundProgressBar extends StatelessWidget {
  final int totalRounds;
  final int currentRound;
  final List<RoundResult> results;

  const _RoundProgressBar({
    required this.totalRounds,
    required this.currentRound,
    required this.results,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return Row(
      children: List.generate(totalRounds, (index) {
        Color color = z.border;
        if (index < results.length) {
          final r = results[index];
          color = (r.isCorrect || r.points >= 600) ? z.emerald : z.coral;
        } else if (index == currentRound - 1) {
          color = z.amber;
        }

        return Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 6,
            margin: EdgeInsets.only(right: index == totalRounds - 1 ? 0 : 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        );
      }),
    );
  }
}
