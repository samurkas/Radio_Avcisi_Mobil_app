import 'dart:math';

import 'package:flutter/material.dart';

import '../data/countries.dart';
import '../data/curated_picks.dart';
import '../data/fallback_stations.dart';
import '../data/passport_badges.dart';
import '../models/language_station.dart';
import '../models/station_item.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';

class DiscoverPage extends StatelessWidget {
  final GlobalAudioController audioController;
  final LibraryService library;
  final LeagueService? league;
  final bool signedIn;
  final VoidCallback onOpenChallenge;
  final VoidCallback onOpenProfile;
  final ValueChanged<StudyLanguage> onSelectLanguage;
  final VoidCallback onOpenAtlas;

  const DiscoverPage({
    super.key,
    required this.audioController,
    required this.library,
    this.league,
    this.signedIn = false,
    required this.onOpenChallenge,
    required this.onOpenProfile,
    required this.onSelectLanguage,
    required this.onOpenAtlas,
  });

  Future<void> _play(StationItem item) async {
    if (audioController.activeStation?.streamUrl == item.streamUrl &&
        (audioController.isPlaying || audioController.isTuning)) {
      await audioController.togglePlayPause();
      return;
    }
    await audioController.playListening(item.toNowPlaying());
    await library.recordListening(item);
  }

  Future<void> _playSurprise() async {
    final currentUrl = audioController.activeStation?.streamUrl;
    final others = kFallbackStations
        .where((s) => s.streamUrl != currentUrl)
        .toList();
    final undiscovered = others
        .where((s) => !library.isCountryDiscovered(s.countryCode))
        .toList();
    final pool = undiscovered.isNotEmpty
        ? undiscovered
        : (others.isNotEmpty ? others : kFallbackStations);
    final chosen = pool[Random().nextInt(pool.length)];
    await _play(StationItem.fromVerified(chosen));
  }

  @override
  Widget build(BuildContext context) {
    final picks = buildCuratedPicks();
    return ListenableBuilder(
      listenable: Listenable.merge([audioController, library]),
      builder: (context, _) {
        final z = context.zonara;
        final favorites = library.favorites;
        final recent = library.history;
        final rank = resolveExplorerRank(library.discoveredCount);

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Kicker('ZONARA STÜDYO'),
                      const SizedBox(height: 6),
                      const Text('Dünyayı canlı dinle', style: heroTitle),
                      const SizedBox(height: 6),
                      Text(
                        '${rank.title} · ${library.discoveredCount}/${kCuratedCountries.length} ülke keşfedildi',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: z.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: onOpenProfile,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: z.emeraldSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: z.emerald.withAlpha(110)),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.public_rounded, color: z.emerald, size: 18),
                        const SizedBox(height: 2),
                        Text(
                          '${library.discoveredCount}/${kCuratedCountries.length}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: z.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _playSurprise,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                backgroundColor: z.surface,
                foregroundColor: z.amber,
                side: BorderSide(color: z.amber.withAlpha(120)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.shuffle_rounded, size: 19),
              label: const Text(
                'Sürpriz Frekans',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(
                  child: Text('Şimdi Dünyada Canlı', style: sectionTitle),
                ),
                TextButton(
                  onPressed: onOpenAtlas,
                  child: const Text('Haritada gör'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 162,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: picks.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final pick = picks[index];
                  final isCurrent =
                      audioController.activeStation?.streamUrl ==
                      pick.station.streamUrl;
                  final isPlaying = isCurrent && audioController.isPlaying;
                  final isFav = library.isFavorite(pick.station.streamUrl);

                  return SizedBox(
                    width: 224,
                    child: StudioPanel(
                      color: isCurrent ? z.featurePanel : z.surface,
                      padding: const EdgeInsets.all(14),
                      child: InkWell(
                        onTap: () => _play(pick.station),
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Kicker(pick.moodLabel, color: z.amber),
                                const Spacer(),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  tooltip: isFav
                                      ? 'Favorilerden çıkar'
                                      : 'Favorilere ekle',
                                  onPressed: () => library.toggleFavorite(
                                    pick.station,
                                    league: league,
                                    signedIn: signedIn,
                                  ),
                                  icon: Icon(
                                    isFav
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    size: 19,
                                    color: isFav ? z.coral : z.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              pick.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: z.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Expanded(
                              child: Text(
                                pick.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: z.textSecondary,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    pick.station.countryName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: z.mint,
                                    ),
                                  ),
                                ),
                                Icon(
                                  isPlaying
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_filled_rounded,
                                  color: z.amber,
                                  size: 28,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            StudioPanel(
              color: z.featurePanel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DialRule(),
                  const SizedBox(height: 8),
                  const Kicker('GÜNLÜK MEYDAN OKUMA'),
                  const SizedBox(height: 4),
                  const Text("Günün 5'li Keşfi", style: sectionTitle),
                  const SizedBox(height: 5),
                  Text(
                    'Beş kıtadan canlı yayınları 20 saniye dinle, ülkeyi bul ve küresel sıralamaya katıl.',
                    style: TextStyle(color: z.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  PrimaryAction('Meydan Okumaya Geç', onOpenChallenge),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Dil Stüdyosu Hızlı Başlat', style: sectionTitle),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: StudyLanguage.values.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final lang = StudyLanguage.values[index];
                  return ActionChip(
                    avatar: Text(
                      lang.name.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: z.amber,
                      ),
                    ),
                    label: Text(lang.label),
                    backgroundColor: z.surface,
                    side: BorderSide(color: z.border),
                    onPressed: () => onSelectLanguage(lang),
                  );
                },
              ),
            ),
            if (favorites.isNotEmpty) ...[
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text('Favori İstasyonların', style: sectionTitle),
                  ),
                  TextButton(
                    onPressed: onOpenProfile,
                    child: const Text('Tümü'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final item in favorites.take(3))
                _StationRowTile(
                  item: item,
                  audioController: audioController,
                  library: library,
                  league: league,
                  signedIn: signedIn,
                  onTap: () => _play(item),
                ),
            ],
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Son Dinlediklerin', style: sectionTitle),
              const SizedBox(height: 6),
              for (final item in recent.take(3))
                _StationRowTile(
                  item: item,
                  audioController: audioController,
                  library: library,
                  league: league,
                  signedIn: signedIn,
                  onTap: () => _play(item),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _StationRowTile extends StatelessWidget {
  final StationItem item;
  final GlobalAudioController audioController;
  final LibraryService library;
  final LeagueService? league;
  final bool signedIn;
  final VoidCallback onTap;

  const _StationRowTile({
    required this.item,
    required this.audioController,
    required this.library,
    this.league,
    required this.signedIn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final active = audioController.activeStation?.streamUrl == item.streamUrl;
    final playing = active && audioController.isPlaying;
    final fav = library.isFavorite(item.streamUrl);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: active ? z.amberSoft : z.surfaceElevated,
        child: Icon(
          item.isSpoken ? Icons.mic_none_rounded : Icons.radio_outlined,
          color: active ? z.amber : z.mint,
        ),
      ),
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          if (item.countryName.isNotEmpty) item.countryName,
          if (item.state.isNotEmpty) item.state,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: z.textSecondary, fontSize: 12.5),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: fav ? 'Favorilerden çıkar' : 'Favorilere ekle',
            onPressed: () => library.toggleFavorite(
              item,
              league: league,
              signedIn: signedIn,
            ),
            icon: Icon(
              fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: fav ? z.coral : z.textSecondary,
              size: 19,
            ),
          ),
          Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: active ? z.amber : z.textSecondary,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}
