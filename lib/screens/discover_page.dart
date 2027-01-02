import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_strings.dart';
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
import '../utils/solar_terminator.dart';
import '../widgets/studio.dart';

class DiscoverPage extends StatefulWidget {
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

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  SolarBand? _solarFilter;

  Future<void> _play(StationItem item) async {
    if (widget.audioController.activeStation?.streamUrl == item.streamUrl &&
        (widget.audioController.isPlaying || widget.audioController.isTuning)) {
      await widget.audioController.togglePlayPause();
      return;
    }
    await widget.audioController.playListening(item.toNowPlaying());
    await widget.library.recordListening(
      item,
      league: widget.league,
      signedIn: widget.signedIn,
    );
  }

  Future<void> _playSurprise() async {
    final currentUrl = widget.audioController.activeStation?.streamUrl;
    final others = kFallbackStations
        .where((s) => s.streamUrl != currentUrl)
        .toList();
    final undiscovered = others
        .where((s) => !widget.library.isCountryDiscovered(s.countryCode))
        .toList();
    final pool = undiscovered.isNotEmpty
        ? undiscovered
        : (others.isNotEmpty ? others : kFallbackStations);
    final chosen = pool[Random().nextInt(pool.length)];
    await _play(StationItem.fromVerified(chosen));
  }

  @override
  Widget build(BuildContext context) {
    final nowUtc = DateTime.now().toUtc();
    final picks = buildSunFollowingPicks(utcNow: nowUtc, filter: _solarFilter);
    return ListenableBuilder(
      listenable: Listenable.merge([widget.audioController, widget.library]),
      builder: (context, _) {
        final z = context.zonara;
        final l = context.l10n;
        final favorites = widget.library.favorites;
        final recent = widget.library.history;
        final rank = resolveExplorerRank(
          widget.library.discoveredCount,
          isEn: l.isEn,
        );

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
                      Kicker(l.t('CANLI DÜNYA RADYOSU', 'LIVE WORLD RADIO')),
                      const SizedBox(height: 6),
                      Text(
                        l.t('Dünyayı canlı dinle', 'Listen to the world live'),
                        style: heroTitle,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l.t(
                          '${rank.title} · ${widget.library.discoveredCount}/${kCuratedCountries.length} ülke keşfedildi',
                          '${rank.title} · ${widget.library.discoveredCount}/${kCuratedCountries.length} countries discovered',
                        ),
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
                  onTap: widget.onOpenProfile,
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
                          '${widget.library.discoveredCount}/${kCuratedCountries.length}',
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
              label: Text(
                l.t('Sürpriz Frekans', 'Surprise Frequency'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.t('Şimdi Dünyada Canlı', 'Live Around the World'),
                    style: sectionTitle,
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenAtlas,
                  child: Text(l.t('Haritada gör', 'View on map')),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ChoiceChip(
                    label: Text(l.t('Tümü', 'All')),
                    selected: _solarFilter == null,
                    onSelected: (_) => setState(() => _solarFilter = null),
                  ),
                  for (final band in SolarBand.values) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                      avatar: Icon(
                        _solarIcon(band),
                        size: 16,
                        color: _solarFilter == band
                            ? z.amber
                            : z.textSecondary,
                      ),
                      label: Text(l.solarBandLabel(band)),
                      selected: _solarFilter == band,
                      onSelected: (_) => setState(
                        () => _solarFilter = _solarFilter == band ? null : band,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (picks.isEmpty)
              Notice(
                l.t(
                  'Şu an bu gün diliminde öne çıkan küratörlü yayın yok. Diğer zaman dilimlerini keşfet.',
                  'No curated stations are in this time band right now. Try exploring another solar window.',
                ),
                retry: () => setState(() => _solarFilter = null),
              )
            else
              SizedBox(
                height: 188,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: picks.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final pick = picks[index];
                    final isCurrent =
                        widget.audioController.activeStation?.streamUrl ==
                        pick.station.streamUrl;
                    final isPlaying =
                        isCurrent && widget.audioController.isPlaying;
                    final isFav = widget.library.isFavorite(
                      pick.station.streamUrl,
                    );
                    final band = pick.solarBand(nowUtc);
                    final localClock = pick.localTime(nowUtc);
                    final flag =
                        findCountryByCode(pick.station.countryCode)?.flag ?? '';
                    final countryText = l.countryNameByCode(
                      pick.station.countryCode,
                      fallback: pick.station.countryName,
                    );

                    return SizedBox(
                      width: 248,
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
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            pick.moodFor(l.isEn),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: z.amber,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: z.surfaceElevated,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                _solarIcon(band),
                                                size: 12,
                                                color: z.amber,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                localClock,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: z.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    style: IconButton.styleFrom(
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 30,
                                      minHeight: 30,
                                    ),
                                    tooltip: isFav
                                        ? l.t(
                                            'Favorilerden çıkar',
                                            'Remove favorite',
                                          )
                                        : l.t(
                                            'Favorilere ekle',
                                            'Add to favorites',
                                          ),
                                    onPressed: () =>
                                        widget.library.toggleFavorite(
                                          pick.station,
                                          league: widget.league,
                                          signedIn: widget.signedIn,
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
                              const SizedBox(height: 5),
                              Text(
                                pick.titleFor(l.isEn),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: z.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: Text(
                                  pick.descriptionFor(l.isEn),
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
                                      flag.isNotEmpty
                                          ? '$flag $countryText'
                                          : countryText,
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
                  Kicker(l.t('GÜNLÜK MEYDAN OKUMA', 'DAILY CHALLENGE')),
                  const SizedBox(height: 4),
                  Text(
                    l.t("Günün 5'li Keşfi", "Today's 5-Round Hunt"),
                    style: sectionTitle,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    l.t(
                      'Beş kıtadan canlı yayınları 20 saniye dinle, ülkeyi bul ve küresel sıralamaya katıl.',
                      'Listen to live broadcasts from five continents for 20 seconds, guess the country, and climb the global board.',
                    ),
                    style: TextStyle(color: z.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  PrimaryAction(
                    l.t('Yarışmaya Geç', 'Open Challenge'),
                    widget.onOpenChallenge,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l.t('Dil Stüdyosu Hızlı Başlat', 'Language Studio Quick Start'),
              style: sectionTitle,
            ),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: z.amberSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            lang.name.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: z.amber,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(l.studyLanguageLabel(lang)),
                      ],
                    ),
                    backgroundColor: z.surface,
                    side: BorderSide(color: z.border),
                    onPressed: () => widget.onSelectLanguage(lang),
                  );
                },
              ),
            ),
            if (favorites.isNotEmpty) ...[
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.t('Favori İstasyonların', 'Your Favorites'),
                      style: sectionTitle,
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onOpenProfile,
                    child: Text(l.t('Tümü', 'See all')),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final item in favorites.take(3))
                _StationRowTile(
                  item: item,
                  audioController: widget.audioController,
                  library: widget.library,
                  league: widget.league,
                  signedIn: widget.signedIn,
                  onTap: () => _play(item),
                ),
            ],
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                l.t('Son Dinlediklerin', 'Recently Played'),
                style: sectionTitle,
              ),
              const SizedBox(height: 6),
              for (final item in recent.take(3))
                _StationRowTile(
                  item: item,
                  audioController: widget.audioController,
                  library: widget.library,
                  league: widget.league,
                  signedIn: widget.signedIn,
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
    final l = context.l10n;
    final active = audioController.activeStation?.streamUrl == item.streamUrl;
    final playing = active && audioController.isPlaying;
    final fav = library.isFavorite(item.streamUrl);
    final countryLabel = item.countryCode.isNotEmpty
        ? l.countryNameByCode(item.countryCode, fallback: item.countryName)
        : item.countryName;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: active ? z.amberSoft : z.surfaceElevated,
        child: Icon(
          item.isSpoken ? Icons.mic_rounded : Icons.radio_rounded,
          color: active ? z.amber : z.mint,
        ),
      ),
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          if (countryLabel.isNotEmpty) countryLabel,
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
            tooltip: fav
                ? l.t('Favorilerden çıkar', 'Remove favorite')
                : l.t('Favorilere ekle', 'Add to favorites'),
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

IconData _solarIcon(SolarBand band) => switch (band) {
  SolarBand.morning => Icons.wb_sunny_outlined,
  SolarBand.daytime => Icons.wb_sunny_rounded,
  SolarBand.golden => Icons.wb_twilight_rounded,
  SolarBand.night => Icons.dark_mode_rounded,
};

