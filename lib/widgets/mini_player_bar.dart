import 'package:flutter/material.dart';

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

  StationItem _toStationItem(NowPlayingStation s) => StationItem(
    stationUuid: StationItem.deriveUuid(s.streamUrl),
    name: s.name,
    streamUrl: s.streamUrl,
    countryName: s.countryLabel,
    isSpoken: s.isSpoken,
  );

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
        final status = controller.status;
        final isPlaying = status == RadioPlaybackStatus.playing;
        final isTuning = status == RadioPlaybackStatus.tuning;
        final isError = status == RadioPlaybackStatus.error;
        final isFav = library?.isFavorite(station.streamUrl) ?? false;
        final subtitle = controller.error ??
            controller.icyTitle ??
            (isTuning
                ? 'Frekansa bağlanıyor…'
                : [station.countryLabel, station.subtitle]
                    .where((e) => e.isNotEmpty)
                    .join(' · '));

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
                      tooltip: isFav ? 'Favorilerden çıkar' : 'Favorilere ekle',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => library!.toggleFavorite(
                        _toStationItem(station),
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
                    tooltip: isPlaying ? 'Duraklat' : 'Oynat',
                    visualDensity: VisualDensity.compact,
                    onPressed: controller.togglePlayPause,
                    icon: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: z.amber,
                      size: 26,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Yayını kapat',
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

  static const List<({String label, Duration? duration})> _sleepOptions = [
    (label: 'Kapalı', duration: null),
    (label: '15 dk', duration: Duration(minutes: 15)),
    (label: '30 dk', duration: Duration(minutes: 30)),
    (label: '45 dk', duration: Duration(minutes: 45)),
    (label: '60 dk', duration: Duration(minutes: 60)),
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
        final isPlaying = controller.isPlaying;
        final isTuning = controller.isTuning;
        final isFav = library?.isFavorite(station.streamUrl) ?? false;

        return Padding(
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
                              ? 'BAĞLANIYOR'
                              : isPlaying
                              ? 'ŞİMDİ ÇALIYOR'
                              : 'DURAKLATILDI',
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
                        if (station.countryLabel.isNotEmpty ||
                            station.subtitle.isNotEmpty)
                          Text(
                            [station.countryLabel, station.subtitle]
                                .where((e) => e.isNotEmpty)
                                .join(' · '),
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
                      tooltip: isFav ? 'Favorilerden çıkar' : 'Favorilere ekle',
                      onPressed: () => library!.toggleFavorite(
                        StationItem(
                          stationUuid: StationItem.deriveUuid(station.streamUrl),
                          name: station.name,
                          streamUrl: station.streamUrl,
                          countryName: station.countryLabel,
                          isSpoken: station.isSpoken,
                        ),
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
              if (controller.icyTitle != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: z.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: z.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.music_note_rounded, size: 18, color: z.amber),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          controller.icyTitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: z.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (controller.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  controller.error!,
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
                    label: const Text('Durdur'),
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
                    label: Text(isPlaying ? 'Duraklat' : 'Oynat'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  IconButton(
                    tooltip: controller.isMuted ? 'Sesi aç' : 'Sessize al',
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
                    '%${((controller.isMuted ? 0.0 : controller.volume) * 100).round()}',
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
                  Icon(Icons.bedtime_outlined, size: 18, color: z.mint),
                  const SizedBox(width: 8),
                  const Text(
                    'Uyku Zamanlayıcısı',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const Spacer(),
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
                      label: Text(option.label),
                      selected: option.duration == null
                          ? controller.sleepRemaining == null
                          : false,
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
