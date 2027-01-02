import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../models/game_models.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';
import 'play_screen.dart';

class PracticePage extends StatefulWidget {
  final GlobalAudioController? audioController;
  final LibraryService? library;
  final LeagueService? league;
  final bool signedIn;

  const PracticePage({
    super.key,
    this.audioController,
    this.library,
    this.league,
    this.signedIn = false,
  });

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  final StorageService _storage = StorageService();
  PlayerStats? _stats;
  bool _openingGame = false;

  @override
  void initState() {
    super.initState();
    _refreshStats();
  }

  Future<void> _refreshStats() async {
    final loaded = await _storage.loadStats();
    if (!mounted) return;
    setState(() {
      _stats = loaded;
    });
  }

  Future<void> _startMode(GameMode mode) async {
    if (_openingGame) return;
    _openingGame = true;
    try {
      await widget.audioController?.pauseListeningForChallenge();
      final stats = await _storage.loadStats();
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PlayScreen(
            mode: mode,
            initialStats: stats,
            library: widget.library,
            league: widget.league,
            signedIn: widget.signedIn,
          ),
        ),
      );
      await _refreshStats();
    } finally {
      _openingGame = false;
    }
  }

  void _showHowToPlaySheet() {
    final z = context.zonara;
    final l = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.help_outline_rounded, color: z.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.t('Nasıl Oynanır?', 'How to Play'),
                      style: TextStyle(
                        color: z.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _GuideRow(
                icon: Icons.headphones_rounded,
                title: l.t('1. Canlı Radyoyu Dinle', '1. Listen Live'),
                body: l.t(
                  'Dünyanın rastgele bir ülkesinden o an yayında olan gerçek bir radyo çalar. Müzik tarzı, konuşulan dil ve aksan ipucundur.',
                  'A real live radio station plays from a random country. Music style, spoken language, and accent are your clues.',
                ),
              ),
              _GuideRow(
                icon: Icons.timer_rounded,
                title: l.t('2. Hızlı Tahmin Et', '2. Guess Quickly'),
                body: l.t(
                  '20 saniye içinde ne kadar hızlı doğru bilirsen o kadar yüksek puan (maksimum 1000 P) alırsın. Takılırsan -250 P karşılığı ipucu açabilirsin.',
                  'The faster you guess within 20 seconds, the more points you earn (up to 1000 pts). Hints cost 250 pts.',
                ),
              ),
              _GuideRow(
                icon: Icons.public_rounded,
                title: l.t('3. Günlük Av ve Pratik', '3. Daily Hunt & Practice'),
                body: l.t(
                  'Günlük Av tüm dünyada aynı 5 ülkeyi sorar ve sıralamaya işlenir. Pratik sekmesindeki Klasik, Harita ve Sonsuz modları ise cihaz içi pratik içindir.',
                  'Daily Hunt gives everyone worldwide the same 5 countries for the leaderboard. Classic, Map, and Endless are offline-friendly practice.',
                ),
              ),
              _GuideRow(
                icon: Icons.sync_problem_rounded,
                title: l.t('4. Bozuk Yayın Koruması', '4. Stream Protection'),
                body: l.t(
                  'Tüm yayınlar açılmadan önce doğrulanır. Yine de bir yayın sessizse puan kaybetmeden "Yayın Değiştir" tuşunu kullanabilirsin.',
                  'Streams are validated before playback. If one goes silent, switch stations without losing points.',
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: z.amber,
                    foregroundColor: z.ink,
                  ),
                  child: Text(l.t('Anladım, Başlayalım', 'Got it, let’s play')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStatsSheet() {
    final stats = _stats;
    if (stats == null) return;
    final z = context.zonara;
    final l = context.l10n;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.bar_chart_rounded, color: z.emerald),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.t('Bu cihazdaki istatistikler', 'Stats on this device'),
                      style: TextStyle(
                        color: z.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.85,
                children: [
                  _BigStatTile(
                    label: l.t('Oynanan Oyun', 'Games Played'),
                    value: '${stats.totalGamesPlayed}',
                  ),
                  _BigStatTile(
                    label: l.t('Doğruluk Oranı', 'Accuracy'),
                    value: l.formatPercent(stats.accuracyPercent),
                  ),
                  _BigStatTile(
                    label: l.t('Doğru Tahmin', 'Correct Guesses'),
                    value: '${stats.totalCorrectGuesses}',
                  ),
                  _BigStatTile(
                    label: l.t('Klasik Rekor', 'Classic Best'),
                    value: l.pointsShort(stats.bestClassicScore),
                  ),
                  _BigStatTile(
                    label: l.t('Harita Rekor', 'Map Best'),
                    value: l.pointsShort(stats.bestMapScore),
                  ),
                  _BigStatTile(
                    label: l.t('Sonsuz Seri', 'Endless Streak'),
                    value: '${stats.bestEndlessStreak}',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettingsSheet() {
    final stats = _stats;
    if (stats == null) return;
    final z = context.zonara;
    final l = context.l10n;

    double volume = stats.volume;
    bool haptics = stats.hapticsEnabled;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.tune_rounded, color: z.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.t('Oyun Ayarları', 'Practice Settings'),
                        style: TextStyle(
                          color: z.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.volume_up_rounded, color: z.textSecondary),
                  const SizedBox(width: 10),
                  Text(
                    l.t('Varsayılan Ses', 'Default Volume'),
                    style: TextStyle(
                      color: z.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    l.formatPercent((volume * 100).round()),
                    style: TextStyle(
                      color: z.amber,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Slider(
                value: volume,
                activeColor: z.amber,
                onChanged: (v) => setSheetState(() => volume = v),
                onChangeEnd: (v) async {
                  await _storage.saveVolume(v);
                  await _refreshStats();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l.t('Titreşim Geri Bildirimi', 'Haptic Feedback'),
                  style: TextStyle(
                    color: z.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  l.t(
                    'Doğru/yanlış tahminlerde hafif titreşim',
                    'Light vibration on right/wrong answers',
                  ),
                  style: TextStyle(color: z.textSecondary, fontSize: 12),
                ),
                value: haptics,
                onChanged: (val) async {
                  setSheetState(() => haptics = val);
                  await _storage.saveHaptics(val);
                  await _refreshStats();
                },
              ),
              Divider(color: z.border, height: 24),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      backgroundColor: z.surface,
                      title: Text(
                        l.t(
                          'İstatistikler sıfırlansın mı?',
                          'Reset practice stats?',
                        ),
                      ),
                      content: Text(
                        l.t(
                          'Bu cihazdaki antrenman rekorları silinecek. Favorilerin ve pasaportun korunur.',
                          'Local practice records will be cleared. Your favorites and passport are kept.',
                        ),
                        style: TextStyle(color: z.textSecondary),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dCtx).pop(false),
                          child: Text(l.t('Vazgeç', 'Cancel')),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(dCtx).pop(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: z.coral,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(l.t('Sıfırla', 'Reset')),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await _storage.resetStats();
                    await _refreshStats();
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            l.t(
                              'İstatistikler sıfırlandı.',
                              'Practice stats cleared.',
                            ),
                          ),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(l.t('İstatistikleri Sıfırla', 'Reset Stats')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: z.coral,
                  side: BorderSide(color: z.coral.withAlpha(120)),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l.t(
                  'Radio Browser Açık Dizin · OpenStreetMap',
                  'Radio Browser Open Directory · OpenStreetMap',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: z.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    return ListView(
      padding: studioPadding,
      children: [
        Kicker(l.t('SERBEST ANTRENMAN', 'FREE PRACTICE')),
        const SizedBox(height: 8),
        Text(l.t('Pratik', 'Practice'), style: heroTitle),
        const SizedBox(height: 9),
        Text(
          l.t(
            'Yeni bir frekansa geç. İstediğin kadar oyna, yeni ülkeleri pasaportuna ekle.',
            'Tune into a new frequency. Play freely and collect new passport stamps.',
          ),
          style: TextStyle(color: z.textSecondary, fontSize: 16),
        ),
        const SizedBox(height: 22),
        StudioPanel(
          color: z.featurePanel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: z.amberSoft,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: z.amber.withAlpha(110)),
                ),
                child: Icon(Icons.radio_rounded, size: 24, color: z.amber),
              ),
              const SizedBox(height: 18),
              Text(l.t('Klasik av', 'Classic hunt'), style: sectionTitle),
              const SizedBox(height: 5),
              Text(
                l.t(
                  '5 yayın · 4 ülke seçeneği',
                  '5 broadcasts · 4 country choices',
                ),
                style: TextStyle(color: z.textSecondary),
              ),
              const SizedBox(height: 16),
              PrimaryAction(
                l.t('Rastgele oyuna başla', 'Start random game'),
                () => _startMode(GameMode.classic),
                icon: Icons.play_arrow_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final mode in [GameMode.map, GameMode.endless])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StudioPanel(
              padding: EdgeInsets.zero,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 5,
                ),
                leading: Icon(
                  mode == GameMode.map
                      ? Icons.travel_explore_rounded
                      : Icons.all_inclusive_rounded,
                  color: z.mint,
                ),
                title: Text(l.gameModeLabel(mode)),
                subtitle: Text(
                  l.gameModeSubtitle(mode),
                  style: TextStyle(color: z.textSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _startMode(mode),
              ),
            ),
          ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: Icon(Icons.bar_chart_rounded, size: 17, color: z.emerald),
              label: Text(l.t('İstatistik', 'Stats')),
              onPressed: _showStatsSheet,
            ),
            ActionChip(
              avatar: Icon(Icons.tune_rounded, size: 17, color: z.amber),
              label: Text(l.t('Ayarlar', 'Settings')),
              onPressed: _showSettingsSheet,
            ),
            ActionChip(
              avatar: Icon(
                Icons.help_outline_rounded,
                size: 17,
                color: z.mint,
              ),
              label: Text(l.t('Nasıl oynanır?', 'How to play')),
              onPressed: _showHowToPlaySheet,
            ),
          ],
        ),
      ],
    );
  }
}

class _GuideRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _GuideRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: z.amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: z.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    color: z.textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BigStatTile extends StatelessWidget {
  final String label;
  final String value;

  const _BigStatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: z.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: z.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: z.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: z.textSecondary, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
