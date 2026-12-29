import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/global_audio_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';
import 'play_screen.dart';

class PracticePage extends StatefulWidget {
  final GlobalAudioController? audioController;
  const PracticePage({super.key, this.audioController});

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
          builder: (_) => PlayScreen(mode: mode, initialStats: stats),
        ),
      );
      await _refreshStats();
    } finally {
      _openingGame = false;
    }
  }

  void _showHowToPlaySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.help_outline_rounded, color: AppColors.amber),
                SizedBox(width: 8),
                Text(
                  'Nasıl Oynanır?',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const _GuideRow(
              icon: Icons.headphones_rounded,
              title: '1. Canlı Radyoyu Dinle',
              body:
                  'Dünyanın rastgele bir ülkesinden o an yayında olan gerçek bir radyo çalar. Müzik tarzı, konuşulan dil ve aksan ipucundur.',
            ),
            const _GuideRow(
              icon: Icons.timer_rounded,
              title: '2. Hızlı Tahmin Et',
              body:
                  '20 saniye içinde ne kadar hızlı doğru bilirsen o kadar yüksek puan (maksimum 1000 P) alırsın. Takılırsan -250 P karşılığı ipucu açabilirsin.',
            ),
            const _GuideRow(
              icon: Icons.public_rounded,
              title: '3. Günlük Av ve Pratik',
              body:
                  'Günlük Av tüm dünyada aynı 5 ülkeyi sorar ve sıralamaya işlenir. Rastgele sekmesindeki Klasik, Harita ve Sonsuz modları ise cihaz içi pratik içindir.',
            ),
            const _GuideRow(
              icon: Icons.report_problem_outlined,
              title: '4. Bozuk Yayın Koruması',
              body:
                  'Tüm yayınlar açılmadan önce doğrulanır. Yine de bir yayın sessizse puan kaybetmeden "Yayın Sessiz / Değiştir" tuşunu kullanabilirsin.',
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.amber,
                  foregroundColor: AppColors.background,
                ),
                child: const Text('Anladım, Başlayalım'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStatsSheet() {
    final stats = _stats;
    if (stats == null) return;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: AppColors.emerald),
                SizedBox(width: 8),
                Text(
                  'Bu cihazdaki istatistikler',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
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
              childAspectRatio: 2.15,
              children: [
                _BigStatTile(
                  label: 'Oynanan Oyun',
                  value: '${stats.totalGamesPlayed}',
                ),
                _BigStatTile(
                  label: 'Doğruluk Oranı',
                  value: '%${stats.accuracyPercent}',
                ),
                _BigStatTile(
                  label: 'Doğru Tahmin',
                  value: '${stats.totalCorrectGuesses}',
                ),
                _BigStatTile(
                  label: 'Klasik Rekor',
                  value: '${stats.bestClassicScore} P',
                ),
                _BigStatTile(
                  label: 'Harita Rekor',
                  value: '${stats.bestMapScore} P',
                ),
                _BigStatTile(
                  label: 'Sonsuz Seri',
                  value: '${stats.bestEndlessStreak}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSettingsSheet() {
    final stats = _stats;
    if (stats == null) return;

    double volume = stats.volume;
    bool haptics = stats.hapticsEnabled;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.tune_rounded, color: AppColors.amber),
                  SizedBox(width: 8),
                  Text(
                    'Ayarlar',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.volume_up_rounded,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Varsayılan Ses',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '%${(volume * 100).round()}',
                    style: const TextStyle(
                      color: AppColors.amber,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Slider(
                value: volume,
                activeColor: AppColors.amber,
                onChanged: (v) => setSheetState(() => volume = v),
                onChangeEnd: (v) async {
                  await _storage.saveVolume(v);
                  await _refreshStats();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Titreşim Geri Bildirimi',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Doğru/yanlış tahminlerde hafif titreşim',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                activeThumbColor: AppColors.amber,
                value: haptics,
                onChanged: (val) async {
                  setSheetState(() => haptics = val);
                  await _storage.saveHaptics(val);
                  await _refreshStats();
                },
              ),
              const Divider(color: AppColors.border, height: 24),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      backgroundColor: AppColors.surface,
                      title: const Text('İstatistikler sıfırlansın mı?'),
                      content: const Text(
                        'Bu cihazdaki antrenman rekorları silinecek.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dCtx).pop(false),
                          child: const Text('Vazgeç'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(dCtx).pop(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.coral,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Sıfırla'),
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
                        const SnackBar(
                          content: Text('İstatistikler sıfırlandı.'),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('İstatistikleri Sıfırla'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.coral,
                  side: BorderSide(color: AppColors.coral.withAlpha(120)),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Radio Browser Açık Dizin · OpenStreetMap',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: studioPadding,
    children: [
      const Kicker('SERBEST OYUN'),
      const SizedBox(height: 8),
      const Text('Rastgele', style: heroTitle),
      const SizedBox(height: 9),
      const Text(
        'Yeni bir frekansa geç. İstediğin kadar oyna.',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
      ),
      const SizedBox(height: 22),
      StudioPanel(
        color: const Color(0xff264b3e),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StudioGlyph(
              StudioTab.random,
              size: 38,
              color: AppColors.amber,
            ),
            const SizedBox(height: 22),
            const Text('Klasik av', style: sectionTitle),
            const SizedBox(height: 5),
            const Text(
              '5 yayın · 4 ülke seçeneği',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            PrimaryAction(
              'Rastgele oyuna başla',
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
                color: AppColors.mint,
              ),
              title: Text(mode.labelTr),
              subtitle: Text(mode.subtitleTr),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _startMode(mode),
            ),
          ),
        ),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          TextButton.icon(
            onPressed: _showStatsSheet,
            icon: const Icon(Icons.bar_chart),
            label: const Text('İstatistik'),
          ),
          IconButton(
            tooltip: 'Oyun ayarları',
            onPressed: _showSettingsSheet,
            icon: const Icon(Icons.tune),
          ),
          IconButton(
            tooltip: 'Nasıl oynanır?',
            onPressed: _showHowToPlaySheet,
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
    ],
  );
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
