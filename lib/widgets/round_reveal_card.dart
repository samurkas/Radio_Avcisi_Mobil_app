import 'package:flutter/material.dart';

import '../data/language_labels.dart';
import '../models/game_models.dart';
import '../theme/app_theme.dart';

class RoundRevealCard extends StatelessWidget {
  final RoundResult result;
  final bool isLastRound;
  final VoidCallback onNext;

  const RoundRevealCard({
    super.key,
    required this.result,
    required this.isLastRound,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final bool goodOutcome = result.isCorrect || result.points >= 600;
    final accent = goodOutcome ? AppColors.emerald : AppColors.coral;
    final localizedLang = localizeLanguageTr(result.station.language);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent, width: 1.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                result.correctCountry.flag,
                style: const TextStyle(fontSize: 34),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.correctCountry.nameTr,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      result.station.state.isNotEmpty
                          ? '${result.station.state} • ${result.correctCountry.continent.labelTr}'
                          : result.correctCountry.continent.labelTr,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: accent.withAlpha(36),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '+${result.points} P',
                  style: TextStyle(
                    color: accent,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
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
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        result.station.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                if (result.distanceKm != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Tahmin mesafesi: ${result.distanceKm!.round()} km',
                    style: const TextStyle(
                      color: AppColors.amber,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (localizedLang.isNotEmpty ||
                    result.station.tags.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    [
                      if (localizedLang.isNotEmpty) 'Dil: $localizedLang',
                      if (result.station.tags.isNotEmpty)
                        'Etiket: ${result.station.tags.take(3).join(', ')}',
                    ].join('  •  '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onNext,
            icon: Icon(
              isLastRound
                  ? Icons.emoji_events_rounded
                  : Icons.skip_next_rounded,
            ),
            label: Text(isLastRound ? 'Sonuçları Gör' : 'Sonraki Frekans'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.amber,
              foregroundColor: AppColors.background,
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
