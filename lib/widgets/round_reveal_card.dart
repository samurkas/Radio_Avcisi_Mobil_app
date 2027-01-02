import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../data/language_labels.dart';
import '../models/game_models.dart';
import '../models/station_item.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';

class RoundRevealCard extends StatelessWidget {
  final RoundResult result;
  final bool isLastRound;
  final VoidCallback onNext;
  final LibraryService? library;
  final LeagueService? league;
  final bool signedIn;

  const RoundRevealCard({
    super.key,
    required this.result,
    required this.isLastRound,
    required this.onNext,
    this.library,
    this.league,
    this.signedIn = false,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final bool goodOutcome = result.isCorrect || result.points >= 600;
    final accent = goodOutcome ? z.emerald : z.coral;
    final localizedLang = l.isEn
        ? result.station.language.trim()
        : localizeLanguageTr(result.station.language);
    final stationItem = StationItem.fromVerified(
      result.station,
      countryName: result.correctCountry.nameTr,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: z.surface,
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
                      l.countryName(result.correctCountry),
                      style: TextStyle(
                        color: z.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      result.station.state.isNotEmpty
                          ? '${result.station.state} • ${l.continentLabel(result.correctCountry.continent)}'
                          : l.continentLabel(result.correctCountry.continent),
                      style: TextStyle(color: z.textSecondary, fontSize: 13),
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
                  '+${l.pointsShort(result.points)}',
                  style: TextStyle(
                    color: accent,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: z.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: z.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.radio_rounded, size: 16, color: z.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        result.station.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: z.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (library != null && stationItem.streamUrl.isNotEmpty)
                      ListenableBuilder(
                        listenable: library!,
                        builder: (context, _) {
                          final isFav = library!.isFavorite(
                            stationItem.streamUrl,
                          );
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
                              stationItem,
                              league: league,
                              signedIn: signedIn,
                            ),
                          );
                        },
                      ),
                  ],
                ),
                if (result.distanceKm != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    l.t(
                      'Tahmin mesafesi: ${result.distanceKm!.round()} km',
                      'Distance: ${result.distanceKm!.round()} km',
                    ),
                    style: TextStyle(
                      color: z.amber,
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
                      if (localizedLang.isNotEmpty)
                        l.t('Dil: $localizedLang', 'Language: $localizedLang'),
                      if (result.station.tags.isNotEmpty)
                        l.t(
                          'Etiket: ${result.station.tags.take(3).join(', ')}',
                          'Tags: ${result.station.tags.take(3).join(', ')}',
                        ),
                    ].join('  •  '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: z.textSecondary, fontSize: 12),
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
            label: Text(
              isLastRound
                  ? l.t('Sonuçları Gör', 'View Results')
                  : l.t('Sonraki Frekans', 'Next Frequency'),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: z.amber,
              foregroundColor: z.ink,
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
