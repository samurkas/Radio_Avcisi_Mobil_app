import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_strings.dart';
import '../models/station_item.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/radio_audio_controller.dart';
import '../theme/app_theme.dart';

String _formatSleep(Duration d) {
  final mins = d.inMinutes;
  final secs = d.inSeconds % 60;
  return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
}

class MiniPlayerBar extends StatelessWidget {
  final GlobalAudioController controller;
  final LibraryService? library;
  final LeagueService? league;
  final bool signedIn;

  const MiniPlayerBar({
    super.key,
    required this.controller,
    this.library,
    this.league,
    this.signedIn = false,
  });

  void _openExpandedSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => _NowPlayingSheet(
        controller: controller,
        library: library,
        league: league,
        signedIn: signedIn,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = library != null
        ? Listenable.merge([controller, library!])
        : controller;
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final station = controller.activeStation;
        if (station == null) return const SizedBox.shrink();

        final z = context.zonara;
        final l = context.l10n;
        final status = controller.status;
        final isPlaying = status == RadioPlaybackStatus.playing;
        final isTuning = status == RadioPlaybackStatus.tuning;
        final isError = status == RadioPlaybackStatus.error;
        final isFav = library?.isFavorite(station.streamUrl) ?? false;
        final countryLabel = station.countryCode.isNotEmpty
            ? l.countryNameByCode(
                station.countryCode,
                fallback: station.countryLabel,
              )
            : station.countryLabel;
        final errorText = controller.errorCode != null
            ? l.audioErrorMessage(controller.errorCode!)
            : controller.error;
        final spokenLabel = station.isSpoken
            ? l.t('Konuşma / haber', 'Talk / news')
            : '';
        final metaSubtitle = [
          countryLabel,
          station.subtitle,
          if (spokenLabel.isNotEmpty &&
              !station.subtitle.toLowerCase().contains(spokenLabel.toLowerCase()))
            spokenLabel,
        ].where((e) => e.isNotEmpty).join(' · ');
        final subtitle = errorText ??
            controller.icyTitle ??
            (isTuning ? l.t('Frekansa bağlanıyor…', 'Tuning in…') : metaSubtitle);

        return Material(
          color: z.surfaceElevated,
          child: InkWell(
            onTap: () => _openExpandedSheet(context),
            child: Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: z.border)),
              ),
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isError
                          ? z.coralSoft
                          : isPlaying
                          ? z.emeraldSoft
                          : z.amberSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: isTuning
                        ? Padding(
                            padding: const EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: z.amber,
                            ),
                          )
                        : Icon(
                            isError
                                ? Icons.error_outline_rounded
                                : isPlaying
                                ? Icons.graphic_eq_rounded
                                : Icons.radio_rounded,
                            color: isError
                                ? z.coral
                                : isPlaying
                                ? z.emerald
                                : z.amber,
                            size: 21,
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                station.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: z.textPrimary,
                                ),
                              ),
                            ),
                            if (controller.sleepRemaining != null) ...[
                              const SizedBox(width: 6),
                              Text(
                                _formatSleep(controller.sleepRemaining!),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: z.mint,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: isError ? z.coral : z.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (library != null)
                    IconButton(
                      tooltip: isFav
                          ? l.t('Favorilerden çıkar', 'Remove favorite')
                          : l.t('Favorilere ekle', 'Add to favorites'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => library!.toggleFavorite(
                        StationItem.fromNowPlaying(station),
                        league: league,
                        signedIn: signedIn,
                      ),
                      icon: Icon(
                        isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFav ? z.coral : z.textSecondary,
                        size: 20,
                      ),
                    ),
                  IconButton(
                    tooltip: isPlaying
                        ? l.t('Duraklat', 'Pause')
                        : l.t('Oynat', 'Play'),
                    visualDensity: VisualDensity.compact,
                    onPressed: controller.togglePlayPause,
                    icon: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: z.amber,
                      size: 26,
                    ),
                  ),
                  IconButton(
                    tooltip: l.t('Yayını kapat', 'Stop stream'),
                    visualDensity: VisualDensity.compact,
                    onPressed: controller.stopListening,
                    icon: Icon(
                      Icons.close_rounded,
                      color: z.textSecondary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NowPlayingSheet extends StatelessWidget {
  final GlobalAudioController controller;
  final LibraryService? library;
  final LeagueService? league;
  final bool signedIn;

  const _NowPlayingSheet({
    required this.controller,
    this.library,
    this.league,
    this.signedIn = false,
  });

  static const List<({String tr, String en, Duration? duration})>
  _sleepOptions = [
    (tr: 'Kapalı', en: 'Off', duration: null),
    (tr: '15 dk', en: '15m', duration: Duration(minutes: 15)),
    (tr: '30 dk', en: '30m', duration: Duration(minutes: 30)),
    (tr: '45 dk', en: '45m', duration: Duration(minutes: 45)),
    (tr: '60 dk', en: '60m', duration: Duration(minutes: 60)),
  ];

  @override
  Widget build(BuildContext context) {
    final listenable = library != null
        ? Listenable.merge([controller, library!])
        : controller;
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final station = controller.activeStation;
        if (station == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Navigator.canPop(context)) Navigator.pop(context);
          });
          return const SizedBox.shrink();
        }

        final z = context.zonara;
        final l = context.l10n;
        final isPlaying = controller.isPlaying;
        final isTuning = controller.isTuning;
        final isFav = library?.isFavorite(station.streamUrl) ?? false;
        final icy = controller.icyTitle?.trim();
        final countryLabel = station.countryCode.isNotEmpty
            ? l.countryNameByCode(
                station.countryCode,
                fallback: station.countryLabel,
              )
            : station.countryLabel;
        final currentTrack = (icy != null && icy.isNotEmpty)
            ? SavedTrack.fromNowPlaying(title: icy, station: station)
            : null;
        final trackSaved = currentTrack != null &&
            (library?.isTrackSaved(currentTrack.title, currentTrack.stationName) ??
                false);

        final errorText = controller.errorCode != null
            ? l.audioErrorMessage(controller.errorCode!)
            : controller.error;
        final spokenLabel = station.isSpoken
            ? l.t('Konuşma / haber', 'Talk / news')
            : '';
        final metaSubtitle = [
          countryLabel,
          station.subtitle,
          if (spokenLabel.isNotEmpty &&
              !station.subtitle.toLowerCase().contains(spokenLabel.toLowerCase()))
            spokenLabel,
        ].where((e) => e.isNotEmpty).join(' · ');

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: z.emeraldSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      station.isSpoken ? Icons.mic_rounded : Icons.radio_rounded,
                      color: z.emerald,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTuning
                              ? l.t('BAĞLANIYOR', 'TUNING IN')
                              : isPlaying
                              ? l.t('ŞİMDİ ÇALIYOR', 'NOW PLAYING')
                              : l.t('DURAKLATILDI', 'PAUSED'),
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: z.mint,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          station.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: z.textPrimary,
                          ),
                        ),
                        if (metaSubtitle.isNotEmpty)
                          Text(
                            metaSubtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: z.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (library != null)
                    IconButton(
                      tooltip: isFav
                          ? l.t('Favorilerden çıkar', 'Remove favorite')
                          : l.t('Favorilere ekle', 'Add to favorites'),
                      onPressed: () => library!.toggleFavorite(
                        StationItem.fromNowPlaying(station),
                        league: league,
                        signedIn: signedIn,
                      ),
                      icon: Icon(
                        isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFav ? z.coral : z.textSecondary,
                      ),
                    ),
                ],
              ),
              if (currentTrack != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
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
                          Icon(
                            Icons.music_note_rounded,
                            size: 18,
                            color: z.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              currentTrack.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: z.textPrimary,
                              ),
                            ),
                          ),
                          if (library != null)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: trackSaved
                                  ? l.t(
                                      'Şarkı defterinden çıkar',
                                      'Remove from Trackbook',
                                    )
                                  : l.t(
                                      'Şarkıyı yakala',
                                      'Save to Trackbook',
                                    ),
                              onPressed: () => library!.toggleSavedTrack(
                                currentTrack,
                                league: league,
                                signedIn: signedIn,
                              ),
                              icon: Icon(
                                trackSaved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                color: trackSaved ? z.amber : z.textSecondary,
                                size: 21,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(
                              Icons.play_circle_outline_rounded,
                              size: 16,
                              color: z.coral,
                            ),
                            label: const Text(
                              'YouTube Music',
                              style: TextStyle(fontSize: 12),
                            ),
                            onPressed: () => launchUrl(
                              currentTrack.youtubeMusicSearchUri,
                              mode: LaunchMode.externalApplication,
                            ),
                          ),
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(
                              Icons.graphic_eq_rounded,
                              size: 16,
                              color: z.emerald,
                            ),
                            label: const Text(
                              'Spotify',
                              style: TextStyle(fontSize: 12),
                            ),
                            onPressed: () => launchUrl(
                              currentTrack.spotifySearchUri,
                              mode: LaunchMode.externalApplication,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  errorText,
                  style: TextStyle(color: z.coral, fontSize: 13),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      controller.stopListening();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(l.t('Durdur', 'Stop')),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: controller.togglePlayPause,
                    style: FilledButton.styleFrom(
                      backgroundColor: z.amber,
                      foregroundColor: z.ink,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    icon: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      isPlaying
                          ? l.t('Duraklat', 'Pause')
                          : l.t('Oynat', 'Play'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  IconButton(
                    tooltip: controller.isMuted
                        ? l.t('Sesi aç', 'Unmute')
                        : l.t('Sessize al', 'Mute'),
                    onPressed: controller.toggleMute,
                    icon: Icon(
                      controller.isMuted || controller.volume == 0
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      color: z.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: controller.isMuted ? 0.0 : controller.volume,
                      activeColor: z.amber,
                      onChanged: (v) => controller.setVolume(v, persist: false),
                      onChangeEnd: (v) => controller.setVolume(v, persist: true),
                    ),
                  ),
                  Text(
                    l.formatPercent(
                      ((controller.isMuted ? 0.0 : controller.volume) * 100)
                          .round(),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: z.amber,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.bedtime_rounded, size: 18, color: z.mint),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.t('Uyku Zamanlayıcısı', 'Sleep Timer'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  if (controller.sleepRemaining != null)
                    Text(
                      _formatSleep(controller.sleepRemaining!),
                      style: TextStyle(
                        color: z.amber,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in _sleepOptions)
                    ChoiceChip(
                      label: Text(l.t(option.tr, option.en)),
                      selected: controller.sleepPreset == option.duration,
                      onSelected: (_) =>
                          controller.setSleepTimer(option.duration),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
