import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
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

String _country(String code) => findCountryByCode(code)?.nameTr ?? code;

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
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: z.surface,
        title: const Text('Günlük turdan çıkılsın mı?'),
        content: Text(
          'Açılan turun sunucu süresi işlemeye devam eder. İstediğin zaman kaldığın yerden dönebilirsin.',
          style: TextStyle(color: z.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Devam Et'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: z.coral,
              foregroundColor: Colors.white,
            ),
            child: const Text('Çık'),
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
      if (mounted) setState(() => error = studioError(e));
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
        setState(
          () => error =
              'Bu yayınlara bağlanılamadı. Yeniden deneyebilir veya bu turu geçebilirsin.',
        );
      }
    } catch (_) {
      if (mounted && id == generation) {
        setState(
          () => error =
              'Yayın açılamadı. Yeniden deneyebilir veya bu turu geçebilirsin.',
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
      if (mounted) setState(() => error = studioError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _buildDailyShareText() {
    final emojiBar = run.history
        .map((h) => h.correct ? '🟢' : '🔴')
        .join();
    return ScoringService.buildShareSummaryFromEmojis(
      mode: GameMode.daily,
      emojiBar: emojiBar,
      totalPoints: run.total,
      dailyStreak: run.streak,
      correctCount: run.correct,
    );
  }

  Future<void> _copyShareSummary() async {
    await Clipboard.setData(ClipboardData(text: _buildDailyShareText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Günlük Av sonucu panoya kopyalandı.')),
    );
  }

  Future<void> _shareSummary() async {
    await Share.share(_buildDailyShareText());
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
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
        appBar: AppBar(title: const Text('Günlük Av')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: studioPadding,
                children: [
                  Kicker(trDate(run.day)),
                  const SizedBox(height: 9),
                  Text(
                    run.done
                        ? 'Av tamamlandı'
                        : active
                        ? 'Bu yayın nereden?'
                        : last == null
                        ? 'Frekans aranıyor…'
                        : 'Tur sonucu',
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
                              Icon(Icons.graphic_eq, color: z.amber),
                              const SizedBox(width: 8),
                              Text('Yayın ${run.index + 1} / 5'),
                              const Spacer(),
                              Text('$seconds sn', style: sectionTitle),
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
                                ? 'Dinleme tamamlandı'
                                : tuning || audio.isTuning
                                ? 'Frekans aranıyor…'
                                : audio.isPlaying
                                ? 'Canlı yayın çalıyor'
                                : 'Yayın bekleniyor',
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
                      icon: const Icon(Icons.skip_next),
                      label: const Text('Bu turu geç (0 puan)'),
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
                          child: Text(_country(code)),
                        ),
                      ),
                  ] else if (last != null) ...[
                    StudioPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Kicker(
                            last.choice.isEmpty
                                ? 'TUR GEÇİLDİ'
                                : last.correct
                                ? 'DOĞRU TAHMİN'
                                : 'DOĞRU ÜLKE',
                            color: last.correct ? z.emerald : z.amber,
                          ),
                          const SizedBox(height: 6),
                          Text(_country(last.country), style: sectionTitle),
                          const SizedBox(height: 6),
                          Text(
                            'Bu tur +${last.points} puan · Toplam ${run.total} puan',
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
                                          localizeLanguageTr(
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
                                                      ? 'Favorilerde'
                                                      : 'Favorilere Ekle',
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
                                                  );
                                            },
                                            icon: const Icon(
                                              Icons.play_arrow_rounded,
                                              size: 18,
                                            ),
                                            label: const Text('Dinle'),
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
                                '${run.correct}/5 doğru · ${run.streak} günlük seri',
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
                            const Kicker('PAYLAŞILABİLİR ÖZET'),
                            const SizedBox(height: 6),
                            SelectableText(
                              _buildDailyShareText(),
                              style: const TextStyle(height: 1.45),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _copyShareSummary,
                                    icon: const Icon(Icons.copy_rounded, size: 17),
                                    label: const Text('Kopyala'),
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
                                    label: const Text('Paylaş'),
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
                      run.done ? 'Sıralamaya git' : 'Sonraki yayını aç',
                      busy
                          ? null
                          : () => run.done
                                ? Navigator.pop(context, true)
                                : open(),
                    ),
                  ] else if (!busy && error == null)
                    PrimaryAction('Yayını aç', open),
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
