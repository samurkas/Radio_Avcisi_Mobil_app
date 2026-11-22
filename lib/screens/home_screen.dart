import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../services/distractor_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'play_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storage = StorageService();
  PlayerStats? _stats;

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
    final stats = _stats ?? await _storage.loadStats();
    if (!mounted) return;

    if (mode == GameMode.daily && stats.todayDaily != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bugünün Günlük Avı tamamlandı (${stats.todayDaily!.totalPoints} Puan). Yarın yeni 5 ülke seni bekliyor!',
          ),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayScreen(mode: mode, initialStats: stats),
      ),
    );
    await _refreshStats();
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    final challengeNo = DistractorService.dailyChallengeNumber(DateTime.now());
    final dailyDone = stats?.todayDaily != null;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 8),
            // Başlık ve Retro Radyo Kartı
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF172033), Color(0xFF0F172A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.amber.withAlpha(90)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.amberSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.radio_rounded,
                          color: AppColors.amber,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'RADYO AVCISI',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              'Canlı dünya radyolarını dinle, ülkeyi tahmin et',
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
                        label: 'Sonsuz Seri',
                        value: '${stats?.bestEndlessStreak ?? 0}',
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
                  ? 'Bugün tamamlandı • ${stats!.todayDaily!.totalPoints} Puan'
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
              accent: const Color(0xFF38BDF8),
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
    return InkWell(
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
    );
  }
}
