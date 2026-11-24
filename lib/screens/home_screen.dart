import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/game_models.dart';
import '../services/distractor_service.dart';
import '../services/scoring_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'play_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
      final stats = await _storage.loadStats();
      if (!mounted) return;

      if (mode == GameMode.daily && stats.todayDaily != null) {
        _showCompletedDailySheet(stats.todayDaily!, stats.dailyStreak);
        return;
      }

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

  void _showCompletedDailySheet(DailyCompletionRecord record, int streak) {
    final emojiBar = record.roundOutcomes.map((ok) => ok ? '🟢' : '🔴').join();
    final shareText = ScoringService.buildShareSummaryFromEmojis(
      mode: GameMode.daily,
      emojiBar: emojiBar,
      totalPoints: record.totalPoints,
      challengeNumber: record.challengeNumber,
      dailyStreak: streak,
    );

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_rounded, color: AppColors.emerald),
                const SizedBox(width: 8),
                Text(
                  'Günlük Av #${record.challengeNumber} Tamamlandı',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                shareText,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: shareText));
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Skor panoya kopyalandı!')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Kopyala'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Share.share(shareText),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('Paylaş'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amber,
                      foregroundColor: AppColors.background,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
              title: '3. 4 Farklı Mod',
              body:
                  'Günlük Av herkes için aynı 5 ülkeyi sorar. Harita Modu ise kuş uçuşu mesafeye göre puan verir.',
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
                  'İstatistiklerin',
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
                _BigStatTile(label: 'Oynanan Oyun', value: '${stats.totalGamesPlayed}'),
                _BigStatTile(label: 'Doğruluk Oranı', value: '%${stats.accuracyPercent}'),
                _BigStatTile(label: 'En İyi Günlük Seri', value: '🔥 ${stats.bestDailyStreak}'),
                _BigStatTile(label: 'Klasik Rekor', value: '${stats.bestClassicScore} P'),
                _BigStatTile(label: 'Harita Rekor', value: '${stats.bestMapScore} P'),
                _BigStatTile(label: 'Sonsuz Seri', value: '${stats.bestEndlessStreak}'),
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
                  const Icon(Icons.volume_up_rounded, color: AppColors.textSecondary),
                  const SizedBox(width: 10),
                  const Text(
                    'Varsayılan Ses',
                    style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  Text(
                    '%${(volume * 100).round()}',
                    style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              Slider(
                value: volume,
                activeColor: AppColors.amber,
                onChanged: (v) async {
                  setSheetState(() => volume = v);
                  await _storage.saveVolume(v);
                  await _refreshStats();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Titreşim Geri Bildirimi',
                  style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Doğru/yanlış tahminlerde hafif titreşim',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                activeColor: AppColors.amber,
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
                        'Tüm rekorların ve günlük serin silinecek.',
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
                        const SnackBar(content: Text('İstatistikler sıfırlandı.')),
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
                'Radyo Avcısı v1.2.0 • Radio Browser Açık Dizin',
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
  Widget build(BuildContext context) {
    final stats = _stats;
    final challengeNo = DistractorService.dailyChallengeNumber(DateTime.now());
    final dailyDone = stats?.todayDaily != null;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            // Üst araç çubuğu
            Row(
              children: [
                const Text(
                  'RADYO AVCISI',
                  style: TextStyle(
                    color: AppColors.amber,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _showHowToPlaySheet,
                  tooltip: 'Nasıl Oynanır?',
                  icon: const Icon(Icons.help_outline_rounded, color: AppColors.textSecondary),
                ),
                IconButton(
                  onPressed: _showStatsSheet,
                  tooltip: 'İstatistikler',
                  icon: const Icon(Icons.bar_chart_rounded, color: AppColors.textSecondary),
                ),
                IconButton(
                  onPressed: _showSettingsSheet,
                  tooltip: 'Ayarlar',
                  icon: const Icon(Icons.tune_rounded, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Ana Marka ve Özet Kartı
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF17223B), Color(0xFF0F172A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.amber.withAlpha(95)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      BrandLogo(size: 58),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dünyayı Dinle,\nÜlkeyi Bul',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              '60 ülkeden doğrulanmış canlı radyo yayınları',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _MiniStat(
                        label: 'Günlük Seri',
                        value: '🔥 ${stats?.dailyStreak ?? 0}',
                      ),
                      const SizedBox(width: 10),
                      _MiniStat(
                        label: 'Klasik Rekor',
                        value: '${stats?.bestClassicScore ?? 0}',
                      ),
                      const SizedBox(width: 10),
                      _MiniStat(
                        label: 'Doğruluk',
                        value: '%${stats?.accuracyPercent ?? 0}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Oyun Modları',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              title: 'Günlük Av #$challengeNo',
              subtitle: dailyDone
                  ? 'Tamamlandı • ${stats!.todayDaily!.totalPoints} Puan (Paylaşmak için dokun)'
                  : GameMode.daily.subtitleTr,
              icon: Icons.today_rounded,
              accent: dailyDone ? AppColors.emerald : AppColors.amber,
              badge: dailyDone ? 'TAMAMLANDI' : 'ANA MOD',
              onTap: () => _startMode(GameMode.daily),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              title: GameMode.classic.labelTr,
              subtitle: GameMode.classic.subtitleTr,
              icon: Icons.grid_view_rounded,
              accent: AppColors.emerald,
              onTap: () => _startMode(GameMode.classic),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              title: GameMode.map.labelTr,
              subtitle: GameMode.map.subtitleTr,
              icon: Icons.public_rounded,
              accent: AppColors.sky,
              badge: 'GEOGUESSR',
              onTap: () => _startMode(GameMode.map),
            ),
            const SizedBox(height: 12),
            _ModeCard(
              title: GameMode.endless.labelTr,
              subtitle: GameMode.endless.subtitleTr,
              icon: Icons.all_inclusive_rounded,
              accent: AppColors.coral,
              onTap: () => _startMode(GameMode.endless),
            ),
            const SizedBox(height: 18),
            const Text(
              'Yayınlar Radio Browser açık dizininden anlık doğrulanarak çekilir.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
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

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String? badge;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withAlpha(90)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accent.withAlpha(34),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withAlpha(36),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badge!,
                              style: TextStyle(
                                color: accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
