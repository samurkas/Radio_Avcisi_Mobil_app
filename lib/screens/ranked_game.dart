import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../core/app_strings.dart';
import '../data/countries.dart';
import '../data/language_labels.dart';
import '../models/game_models.dart';
import '../models/station_item.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/radio_audio_controller.dart';
import '../services/scoring_service.dart';
import '../services/stream_validator_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';

class RankedGame extends StatefulWidget {
  final LeagueService league;
  final DailyRun initial;
  final GlobalAudioController? audioController;
  final LibraryService? library;
  final bool signedIn;

  const RankedGame({
    super.key,
    required this.league,
    required this.initial,
    this.audioController,
    this.library,
    this.signedIn = false,
  });

  @override
  State<RankedGame> createState() => _RankedGameState();
}

class _RankedGameState extends State<RankedGame> with WidgetsBindingObserver {
  final audio = RadioAudioController();
  final validator = StreamValidatorService();
  final listenTime = Stopwatch();
  late DailyRun run = widget.initial;
  Timer? ticker;
  String? error, pendingChoice, _playedUrl;
  RevealedStation? _revealedStation;
  int feed = 0, generation = 0;
  bool busy = false,
      tuning = false,
      heard = false,
      ended = false,
      foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    audio.addListener(syncClock);
    audio.onUnexpectedPlaybackFailure = () => scheduleMicrotask(() {
      if (mounted && !tuning && !busy && !ended) tune();
    });
    ticker = Timer.periodic(const Duration(milliseconds: 180), (_) {
      if (!mounted || !listenTime.isRunning) return;
      if (listenTime.elapsedMilliseconds >= 20000) {
        ended = true;
        listenTime.stop();
        unawaited(audio.pause());
      }
      setState(() {});
    });
    open();
  }

  void syncClock() {
    if (!mounted) return;
    if (foreground && !ended && audio.isPlaying) {
      heard = true;
      listenTime.start();
    } else {
      listenTime.stop();
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    audio.setForeground(foreground);
    syncClock();
  }

  @override
  void dispose() {
    generation++;
    WidgetsBinding.instance.removeObserver(this);
    ticker?.cancel();
    audio.removeListener(syncClock);
    audio.dispose();
    super.dispose();
  }

  Future<bool> _confirmExit() async {
    final z = context.zonara;
    final l = context.l10n;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: z.surface,
        title: Text(l.t('Günlük turdan çıkılsın mı?', 'Leave daily round?')),
        content: Text(
          l.t(
            'Açılan turun sunucu süresi işlemeye devam eder. İstediğin zaman kaldığın yerden dönebilirsin.',
            'The server timer for this round keeps running. You can return anytime to continue.',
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

  Future<void> open() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      _playedUrl = null;
      _revealedStation = null;
    });
    try {
      final next = await widget.league.open(run);
      if (!mounted) return;
      setState(() {
        run = next;
        feed = 0;
        ended = false;
        heard = false;
        pendingChoice = null;
        listenTime.stop();
        listenTime.reset();
      });
      if (next.urls.isNotEmpty) {
        final stats = await StorageService().loadStats();
        if (!mounted) return;
        await audio.setVolume(stats.volume);
        if (mounted) unawaited(tune());
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = studioError(e, isEn: context.l10n.isEn));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> tune() async {
    if (tuning || ended) return;
    final id = ++generation;
    setState(() {
      tuning = true;
      error = null;
    });
    try {
      while (feed < run.urls.length && mounted && id == generation) {
        final url = run.urls[feed++];
        if (!await validator.validateStream(url)) continue;
        if (!mounted || id != generation) return;
        if (await audio.playUrl(url) &&
            audio.status != RadioPlaybackStatus.error) {
          _playedUrl = url;
          return;
        }
      }
      if (mounted && id == generation) {
        final l = context.l10n;
        setState(
          () => error = l.t(
            'Bu yayınlara bağlanılamadı. Yeniden deneyebilir veya bu turu geçebilirsin.',
            'Could not connect to these streams. You can retry or skip this round.',
          ),
        );
      }
    } catch (_) {
      if (mounted && id == generation) {
        final l = context.l10n;
        setState(
          () => error = l.t(
            'Yayın açılamadı. Yeniden deneyebilir veya bu turu geçebilirsin.',
            'Stream failed to open. You can retry or skip this round.',
          ),
        );
      }
    } finally {
      if (mounted && id == generation) setState(() => tuning = false);
    }
  }

  Future<void> submit(String code) async {
    final skipping = code.isEmpty;
    if (busy || (!skipping && (!heard || tuning))) return;
    generation++;
    setState(() {
      busy = true;
      tuning = false;
      pendingChoice = code;
      ended = true;
      error = null;
    });
    listenTime.stop();
    try {
      unawaited(audio.stop().catchError((Object _) {}));
      final next = skipping
          ? await widget.league.skip(run)
          : await widget.league.answer(run, code);
      if (mounted) {
        RevealedStation? matched;
        if (_playedUrl != null) {
          matched = next.revealStations
              .where((s) => s.url == _playedUrl && s.name.isNotEmpty)
              .firstOrNull;
        }
        matched ??= next.revealStations
            .where((s) => s.name.isNotEmpty)
            .firstOrNull;
        final last = next.history.lastOrNull;
        if (last != null && last.correct) {
          unawaited(
            widget.library?.recordChallengeDiscovery(
              last.country,
              stationName: matched?.name ?? '',
              league: widget.league,
              signedIn: widget.signedIn,
            ),
          );
        }
        setState(() {
          run = next;
          _revealedStation = matched;
          pendingChoice = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = studioError(e, isEn: context.l10n.isEn));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _buildDailyShareText(bool isEn) {
    final emojiBar = run.history
        .map((h) => h.correct ? '🟢' : '🔴')
        .join();
    return ScoringService.buildShareSummaryFromEmojis(
      mode: GameMode.daily,
      emojiBar: emojiBar,
      totalPoints: run.total,
      dailyStreak: run.streak,
      correctCount: run.correct,
      isEn: isEn,
    );
  }

  Future<void> _copyShareSummary() async {
    final l = context.l10n;
    await Clipboard.setData(ClipboardData(text: _buildDailyShareText(l.isEn)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l.t(
            'Günlük Av sonucu panoya kopyalandı.',
            'Daily Hunt result copied to clipboard.',
          ),
        ),
      ),
    );
  }

  Future<void> _shareSummary() async {
    await Share.share(_buildDailyShareText(context.l10n.isEn));
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final last = run.history.lastOrNull;
    final active = run.choices.isNotEmpty;
    final seconds = (20 - listenTime.elapsed.inSeconds).clamp(0, 20);
    final mustConfirmExit = active && !run.done;
    final revealedItem = (_revealedStation != null && last != null)
        ? StationItem.fromRevealed(_revealedStation!, countryCode: last.country)
        : null;

    return PopScope(
      canPop: !mustConfirmExit,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await _confirmExit();
        if (leave && mounted) {
          await audio.stop();
          if (context.mounted) Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: LocalizedBackButton(
            onPressed: () async {
              if (!mustConfirmExit) {
                Navigator.of(context).pop();
                return;
              }
              final leave = await _confirmExit();
              if (leave && mounted) {
                await audio.stop();
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
          title: Text(l.t('Günlük Av', 'Daily Hunt')),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: studioPadding,
                children: [
                  Kicker(l.formatDayKey(run.day)),
                  const SizedBox(height: 9),
                  Text(
                    run.done
                        ? l.t('Av tamamlandı', 'Hunt complete')
                        : active
                        ? l.t('Bu yayın nereden?', 'Where is this broadcast from?')
                        : last == null
                        ? l.t('Frekans aranıyor…', 'Tuning in…')
                        : l.t('Tur sonucu', 'Round result'),
                    style: heroTitle,
                  ),
                  const SizedBox(height: 17),
                  if (active) ...[
                    StudioPanel(
                      color: z.featurePanel,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.graphic_eq_rounded, color: z.amber),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  l.t(
                                    'Yayın ${run.index + 1} / 5',
                                    'Broadcast ${run.index + 1} / 5',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                l.t('$seconds sn', '${seconds}s'),
                                style: sectionTitle,
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          LinearProgressIndicator(
                            value: seconds / 20,
                            color: z.amber,
                            backgroundColor: z.border,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            ended
                                ? l.t('Dinleme tamamlandı', 'Listening finished')
                                : tuning || audio.isTuning
                                ? l.t('Frekans aranıyor…', 'Tuning in…')
                                : audio.isPlaying
                                ? l.t('Canlı yayın çalıyor', 'Live broadcast playing')
                                : l.t('Yayın bekleniyor', 'Waiting for stream'),
                            style: TextStyle(color: z.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: busy || pendingChoice != null
                          ? null
                          : () => submit(''),
                      icon: const Icon(Icons.skip_next_rounded),
                      label: Text(
                        l.t('Bu turu geç (0 puan)', 'Skip round (0 pts)'),
                      ),
                    ),
                    for (final code in run.choices)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            minimumSize: const Size.fromHeight(48),
                            foregroundColor: z.textPrimary,
                            side: BorderSide(
                              color: pendingChoice == code
                                  ? z.amber
                                  : z.border,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          onPressed:
                              !heard || busy || tuning || pendingChoice != null
                              ? null
                              : () => submit(code),
                          child: Row(
                            children: [
                              if (findCountryByCode(code)?.flag.isNotEmpty ??
                                  false) ...[
                                Text(
                                  findCountryByCode(code)!.flag,
                                  style: const TextStyle(fontSize: 20),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Text(
                                  l.countryNameByCode(code),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ] else if (last != null) ...[
                    StudioPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Kicker(
                            last.choice.isEmpty
                                ? l.t('TUR GEÇİLDİ', 'ROUND SKIPPED')
                                : last.correct
                                ? l.t('DOĞRU TAHMİN', 'CORRECT GUESS')
                                : l.t('DOĞRU ÜLKE', 'CORRECT COUNTRY'),
                            color: last.correct ? z.emerald : z.amber,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l.countryNameByCode(last.country),
                            style: sectionTitle,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l.t(
                              'Bu tur +${last.points} puan · Toplam ${run.total} puan',
                              'Round +${last.points} pts · Total ${run.total} pts',
                            ),
                          ),
                          if (revealedItem != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: z.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: z.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.radio_rounded,
                                        size: 16,
                                        color: z.amber,
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(
                                          revealedItem.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (revealedItem.state.isNotEmpty ||
                                      revealedItem.language.isNotEmpty ||
                                      revealedItem.tags.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        if (revealedItem.state.isNotEmpty)
                                          revealedItem.state,
                                        if (revealedItem.language.isNotEmpty)
                                          l.isEn
                                              ? revealedItem.language
                                              : localizeLanguageTr(
                                                  revealedItem.language,
                                                ),
                                        if (revealedItem.tags.isNotEmpty)
                                          revealedItem.tags.take(2).join(', '),
                                      ].join(' · '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: z.textSecondary,
                                      ),
                                    ),
                                  ],
                                  if (widget.library != null ||
                                      (widget.audioController != null &&
                                          revealedItem
                                              .streamUrl
                                              .isNotEmpty)) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        if (widget.library != null &&
                                            revealedItem.streamUrl.isNotEmpty)
                                          ListenableBuilder(
                                            listenable: widget.library!,
                                            builder: (context, _) {
                                              final isFav = widget.library!
                                                  .isFavorite(
                                                    revealedItem.streamUrl,
                                                  );
                                              return OutlinedButton.icon(
                                                onPressed: () =>
                                                    widget.library!
                                                        .toggleFavorite(
                                                          revealedItem,
                                                          league: widget.league,
                                                          signedIn:
                                                              widget.signedIn,
                                                        ),
                                                icon: Icon(
                                                  isFav
                                                      ? Icons.favorite_rounded
                                                      : Icons
                                                            .favorite_border_rounded,
                                                  size: 16,
                                                  color: isFav
                                                      ? z.coral
                                                      : z.textSecondary,
                                                ),
                                                label: Text(
                                                  isFav
                                                      ? l.t(
                                                          'Favorilerde',
                                                          'Favorited',
                                                        )
                                                      : l.t(
                                                          'Favorilere Ekle',
                                                          'Favorite',
                                                        ),
                                                ),
                                              );
                                            },
                                          ),
                                        if (widget.audioController != null &&
                                            revealedItem.streamUrl.isNotEmpty)
                                          FilledButton.tonalIcon(
                                            onPressed: () async {
                                              await widget.audioController!
                                                  .playListening(
                                                    revealedItem.toNowPlaying(),
                                                  );
                                              await widget.library
                                                  ?.recordListening(
                                                    revealedItem,
                                                    league: widget.league,
                                                    signedIn: widget.signedIn,
                                                  );
                                            },
                                            icon: const Icon(
                                              Icons.play_arrow_rounded,
                                              size: 18,
                                            ),
                                            label: Text(l.t('Dinle', 'Listen')),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          if (run.done)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                l.t(
                                  '${run.correct}/5 doğru · ${run.streak} günlük seri',
                                  '${run.correct}/5 correct · ${run.streak}-day streak',
                                ),
                                style: TextStyle(color: z.mint),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (run.done) ...[
                      const SizedBox(height: 12),
                      StudioPanel(
                        color: z.featurePanel,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Kicker(l.t('PAYLAŞILABİLİR ÖZET', 'SHAREABLE SUMMARY')),
                            const SizedBox(height: 6),
                            SelectableText(
                              _buildDailyShareText(l.isEn),
                              style: const TextStyle(height: 1.45),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _copyShareSummary,
                                    icon: const Icon(Icons.copy_rounded, size: 17),
                                    label: Text(l.t('Kopyala', 'Copy')),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: _shareSummary,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: z.emerald,
                                      foregroundColor: z.ink,
                                    ),
                                    icon: const Icon(Icons.share_rounded, size: 17),
                                    label: Text(l.t('Paylaş', 'Share')),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    PrimaryAction(
                      run.done
                          ? l.t('Sıralamaya git', 'View leaderboard')
                          : l.t('Sonraki yayını aç', 'Open next broadcast'),
                      busy
                          ? null
                          : () => run.done
                                ? Navigator.pop(context, true)
                                : open(),
                    ),
                  ] else if (!busy && error == null)
                    PrimaryAction(l.t('Yayını aç', 'Open broadcast'), open),
                  if (busy)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: LinearProgressIndicator(),
                    ),
                  if (error != null)
                    Notice(
                      error!,
                      retry: busy
                          ? null
                          : () => pendingChoice != null
                                ? submit(pendingChoice!)
                                : open(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
