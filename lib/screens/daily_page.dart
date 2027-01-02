import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';
import 'ranked_game.dart';

class DailyPage extends StatefulWidget {
  final bool preview;
  final VoidCallback onBoard, onAccount;
  final Future<void> Function()? onSignIn;
  final LeagueService? league;
  final GlobalAudioController? audioController;
  final LibraryService? library;
  final bool signedIn;

  const DailyPage({
    super.key,
    required this.preview,
    required this.onBoard,
    required this.onAccount,
    this.onSignIn,
    this.league,
    this.audioController,
    this.library,
    this.signedIn = false,
  });

  @override
  State<DailyPage> createState() => _DailyPageState();
}

class _DailyPageState extends State<DailyPage> with WidgetsBindingObserver {
  late final league = widget.league ?? LeagueService();
  DailyRun? run;
  String? error;
  bool loading = false, playing = false;
  Timer? midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    midnight?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !playing) refresh();
  }

  Future<void> refresh() async {
    if (widget.preview || loading || !mounted) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final next = await league.status();
      if (!mounted) return;
      setState(() => run = next);
      midnight?.cancel();
      // Challenge dates are Istanbul dates. Schedule from the server's reference clock.
      midnight = Timer(Duration(milliseconds: next.untilRolloverMs + 250), () {
        if (mounted && !playing) refresh();
      });
    } catch (e) {
      if (mounted) setState(() => error = studioError(e, isEn: context.l10n.isEn));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> enter() async {
    if (widget.preview) {
      if (widget.onSignIn != null) {
        await widget.onSignIn!();
      } else {
        widget.onAccount();
      }
      return;
    }
    final current = run;
    if (current == null || playing || current.done) return;
    playing = true;
    await widget.audioController?.pauseListeningForChallenge();
    if (!mounted) {
      playing = false;
      return;
    }
    final ranking = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RankedGame(
          league: league,
          initial: current,
          audioController: widget.audioController,
          library: widget.library,
          signedIn: widget.signedIn,
        ),
      ),
    );
    if (!mounted) return;
    playing = false;
    if (ranking == true) {
      widget.onBoard();
      return;
    }
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final r = run;
    final day =
        r?.day ??
        DateTime.now()
            .toUtc()
            .add(const Duration(hours: 3))
            .toIso8601String()
            .split('T')
            .first;
    final done = r?.done == true;
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: studioPadding,
        children: [
          Kicker(l.formatDayKey(day)),
          const SizedBox(height: 8),
          Text(l.t('Günlük Av', 'Daily Hunt'), style: heroTitle),
          const SizedBox(height: 14),
          DecoratedBox(
            decoration: BoxDecoration(
              color: z.surface,
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: z.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                  child: AspectRatio(
                    aspectRatio: 2.15,
                    child: Image.asset(
                      artPath,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, .15),
                      semanticLabel: l.t(
                        'Günün kısa dalga radyosu',
                        "Today's shortwave radio",
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(17),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const DialRule(),
                      const SizedBox(height: 6),
                      Text(
                        done
                            ? l.t('Bugünkü av tamamlandı', "Today's hunt is done")
                            : l.t(
                                'Beş yayın, beş ülke.',
                                'Five broadcasts, five countries.',
                              ),
                        style: sectionTitle,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        done && r != null
                            ? l.t(
                                '${r.correct}/5 doğru · ${r.total} puan',
                                '${r.correct}/5 correct · ${r.total} pts',
                              )
                            : l.t(
                                '20 saniye dinle. Doğru ülkeyi erken bul, hız puanını artır.',
                                'Listen for 20 seconds. Guess right early for a bigger speed bonus.',
                              ),
                        style: TextStyle(color: z.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 14),
                      if (widget.preview) ...[
                        Text(
                          l.t(
                            'Günlük seri Google hesabıyla açılır.',
                            'Daily series requires signing in with Google.',
                          ),
                          style: TextStyle(color: z.mint),
                        ),
                        const SizedBox(height: 8),
                      ],
                      PrimaryAction(
                        widget.preview
                            ? (widget.onSignIn != null
                                  ? l.t(
                                      'Google ile giriş yap',
                                      'Sign in with Google',
                                    )
                                  : l.t(
                                      'Hesap durumunu gör',
                                      'View account status',
                                    ))
                            : done
                            ? l.t('Sıralamayı gör', 'View leaderboard')
                            : loading && r == null
                            ? l.t('Seri alınıyor…', 'Loading series…')
                            : r?.stage == 'live' || r?.stage == 'ready'
                            ? l.t('Seriye devam et', 'Resume series')
                            : l.t('Günlük seriyi başlat', 'Start daily hunt'),
                        widget.preview
                            ? enter
                            : done
                            ? widget.onBoard
                            : r == null || loading
                            ? null
                            : enter,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (error != null) ...[
            Notice(error!, retry: refresh),
            const SizedBox(height: 14),
          ],
          StudioPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.t('Bugünkü turlar', "Today's rounds"),
                        style: sectionTitle,
                      ),
                    ),
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: z.amber,
                      size: 19,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l.t('${r?.streak ?? 0} gün', '${r?.streak ?? 0}d'),
                      style: TextStyle(
                        color: z.amber,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (int i = 0; i < 5; i++)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: i == 4 ? 0 : 6),
                          child: Container(
                            alignment: Alignment.center,
                            height: 35,
                            decoration: BoxDecoration(
                              color: r != null && i < r.history.length
                                  ? (r.history[i].correct
                                        ? z.emeraldSoft
                                        : z.coralSoft)
                                  : z.surfaceElevated,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: r != null && i < r.history.length
                                ? Icon(
                                    r.history[i].correct
                                        ? Icons.check_rounded
                                        : Icons.close_rounded,
                                    size: 18,
                                    color: r.history[i].correct
                                        ? z.emerald
                                        : z.coral,
                                    semanticLabel: l.t(
                                      'Tur ${i + 1}, ${r.history[i].correct ? "doğru" : "yanlış"}',
                                      'Round ${i + 1}, ${r.history[i].correct ? "correct" : "wrong"}',
                                    ),
                                  )
                                : Text(
                                    '${i + 1}',
                                    style: TextStyle(color: z.textSecondary),
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 11),
                Text(
                  l.t(
                    'Türkiye saatiyle her gece 00.00’da yenilenir.',
                    'Resets daily at 00:00 Istanbul time (UTC+3).',
                  ),
                  style: TextStyle(fontSize: 12, color: z.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(l.t('Puan nasıl hesaplanır?', 'How is scoring calculated?')),
            childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 15),
            children: [
              Text(
                l.t(
                  'Her doğru tahmin 600 puan. Sunucu yayını açtıktan sonraki 4 saniye bağlantı payıdır. Sonraki 20 saniyede hız bonusu 400’den 0’a iner. Yanlış cevap 0 puandır. Beş turu tamamladığında puanın üç listeye de eklenir.',
                  'Each correct guess awards 600 points. The first 4 seconds after the server opens the round are a connection buffer. Over the next 20 seconds, the speed bonus scales from 400 down to 0. Wrong answers score 0.',
                ),
                style: TextStyle(color: z.textSecondary, height: 1.45),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
