import 'dart:async';
import 'package:flutter/material.dart';
import '../data/countries.dart';
import '../data/language_labels.dart';
import '../services/league_service.dart';
import '../services/radio_audio_controller.dart';
import '../services/stream_validator_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';

String _country(String code) => findCountryByCode(code)?.nameTr ?? code;

class RankedGame extends StatefulWidget {
  final LeagueService league;
  final DailyRun initial;
  const RankedGame({super.key, required this.league, required this.initial});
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
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Günlük turdan çıkılsın mı?'),
        content: const Text(
          'Açılan turun sunucu süresi işlemeye devam eder. İstediğin zaman kaldığın yerden dönebilirsin.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Devam Et'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coral,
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

  @override
  Widget build(BuildContext context) {
    final last = run.history.lastOrNull;
    final active = run.choices.isNotEmpty;
    final seconds = (20 - listenTime.elapsed.inSeconds).clamp(0, 20);
    final mustConfirmExit = active && !run.done;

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
                      color: const Color(0xff214239),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.graphic_eq,
                                color: AppColors.amber,
                              ),
                              const SizedBox(width: 8),
                              Text('Yayın ${run.index + 1} / 5'),
                              const Spacer(),
                              Text('$seconds sn', style: sectionTitle),
                            ],
                          ),
                          const SizedBox(height: 15),
                          LinearProgressIndicator(
                            value: seconds / 20,
                            color: AppColors.amber,
                            backgroundColor: AppColors.border,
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
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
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
                            foregroundColor: AppColors.textPrimary,
                            side: BorderSide(
                              color: pendingChoice == code
                                  ? AppColors.amber
                                  : AppColors.border,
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
                            color: last.correct
                                ? AppColors.emerald
                                : AppColors.amber,
                          ),
                          const SizedBox(height: 6),
                          Text(_country(last.country), style: sectionTitle),
                          const SizedBox(height: 6),
                          Text(
                            'Bu tur +${last.points} puan · Toplam ${run.total} puan',
                          ),
                          if (_revealedStation != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.radio_rounded,
                                        size: 16,
                                        color: AppColors.amber,
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(
                                          _revealedStation!.name,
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
                                  if (_revealedStation!.state.isNotEmpty ||
                                      _revealedStation!.language.isNotEmpty ||
                                      _revealedStation!.tags.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        if (_revealedStation!.state.isNotEmpty)
                                          _revealedStation!.state,
                                        if (_revealedStation!
                                            .language
                                            .isNotEmpty)
                                          localizeLanguageTr(
                                            _revealedStation!.language,
                                          ),
                                        if (_revealedStation!.tags.isNotEmpty)
                                          _revealedStation!.tags
                                              .take(2)
                                              .join(', '),
                                      ].join(' · '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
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
                                style: const TextStyle(color: AppColors.mint),
                              ),
                            ),
                        ],
                      ),
                    ),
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
