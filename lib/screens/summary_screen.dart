import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_strings.dart';
import '../models/game_models.dart';
import '../models/station_item.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/scoring_service.dart';
import '../theme/app_theme.dart';

class SummaryScreen extends StatelessWidget {
  final GameMode mode;
  final List<RoundResult> results;
  final int totalPoints;
  final PlayerStats updatedStats;
  final LibraryService? library;
  final LeagueService? league;
  final bool signedIn;

  const SummaryScreen({
    super.key,
    required this.mode,
    required this.results,
    required this.totalPoints,
    required this.updatedStats,
    this.library,
    this.league,
    this.signedIn = false,
  });

  String _buildShareText(bool isEn) {
    return ScoringService.buildShareSummary(
      mode: mode,
      results: results,
      totalPoints: totalPoints,
      challengeNumber: mode == GameMode.daily
          ? updatedStats.todayDaily?.challengeNumber
          : null,
      dailyStreak: updatedStats.dailyStreak,
      isEn: isEn,
    );
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final correctCount = results.where((r) => r.isCorrect).length;
    final shareText = _buildShareText(l.isEn);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('Av Tamamlandı', 'Session Complete')),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: z.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: z.amber.withAlpha(110)),
              ),
              child: Column(
                children: [
                  Text(
                    l.gameModeLabel(mode).toUpperCase(),
                    style: TextStyle(
                      color: z.amber,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$totalPoints',
                    style: TextStyle(
                      color: z.textPrimary,
                      fontSize: 48,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    l.t('TOPLAM PUAN', 'TOTAL POINTS'),
                    style: TextStyle(
                      color: z.textSecondary,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _StatPill(
                          label: l.t('Doğru', 'Correct'),
                          value: '$correctCount / ${results.length}',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: mode == GameMode.daily
                            ? _StatPill(
                                label: l.t('Günlük Seri', 'Daily Streak'),
                                value: '${updatedStats.dailyStreak}',
                                icon: Icons.local_fire_department_rounded,
                              )
                            : _StatPill(
                                label: l.t('Rekor', 'Best'),
                                value: mode == GameMode.endless
                                    ? '${updatedStats.bestEndlessStreak}'
                                    : '${mode == GameMode.map ? updatedStats.bestMapScore : updatedStats.bestClassicScore}',
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: z.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: z.border),
              ),
              child: Text(
                shareText,
                style: TextStyle(
                  color: z.textPrimary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: shareText));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              l.t(
                                'Skor kartı panoya kopyalandı!',
                                'Score card copied to clipboard!',
                              ),
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(
                      l.t('Kopyala', 'Copy'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: z.textPrimary,
                      side: BorderSide(color: z.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Share.share(shareText),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: Text(
                      l.t('Skoru Paylaş', 'Share Score'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: z.amber,
                      foregroundColor: z.ink,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              l.t('Tur Özeti', 'Round Summary'),
              style: TextStyle(
                color: z.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            for (final r in results)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: z.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: z.border),
                ),
                child: Row(
                  children: [
                    Text(
                      r.correctCountry.flag,
                      style: const TextStyle(fontSize: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r.roundNumber}. ${l.countryName(r.correctCountry)}',
                            style: TextStyle(
                              color: z.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            r.station.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: z.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (library != null && r.station.streamUrl.isNotEmpty)
                      ListenableBuilder(
                        listenable: library!,
                        builder: (context, _) {
                          final item = StationItem.fromVerified(
                            r.station,
                            countryName: r.correctCountry.nameTr,
                          );
                          final isFav = library!.isFavorite(item.streamUrl);
                          return IconButton(
                            tooltip: isFav
                                ? l.t('Favorilerden çıkar', 'Remove favorite')
                                : l.t('Favorilere ekle', 'Add to favorites'),
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              isFav
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: isFav ? z.coral : z.textSecondary,
                              size: 20,
                            ),
                            onPressed: () => library!.toggleFavorite(
                              item,
                              league: league,
                              signedIn: signedIn,
                            ),
                          );
                        },
                      ),
                    Text(
                      '+${r.points}',
                      style: TextStyle(
                        color: r.isCorrect || r.points >= 600
                            ? z.emerald
                            : z.coral,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              icon: const Icon(Icons.home_rounded),
              label: Text(l.t('Ana Menüye Dön', 'Back to Home')),
              style: FilledButton.styleFrom(
                backgroundColor: z.surfaceElevated,
                foregroundColor: z.textPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;

  const _StatPill({required this.label, required this.value, this.icon});

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: z.amber, size: 19),
                const SizedBox(width: 4),
              ],
              Text(
                value,
                style: TextStyle(
                  color: z.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: z.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
