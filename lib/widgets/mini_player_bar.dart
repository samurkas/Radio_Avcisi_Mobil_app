import 'package:flutter/material.dart';

import '../services/global_audio_service.dart';
import '../services/radio_audio_controller.dart';
import '../theme/app_theme.dart';

String _formatSleep(Duration d) {
  final mins = d.inMinutes;
  final secs = d.inSeconds % 60;
  return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
}

class MiniPlayerBar extends StatelessWidget {
  final GlobalAudioController controller;

  const MiniPlayerBar({super.key, required this.controller});

  void _openExpandedSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => _NowPlayingSheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final station = controller.activeStation;
        if (station == null) return const SizedBox.shrink();

        final status = controller.status;
        final isPlaying = status == RadioPlaybackStatus.playing;
        final isTuning = status == RadioPlaybackStatus.tuning;
        final isError = status == RadioPlaybackStatus.error;
        final subtitle = controller.error ??
            controller.icyTitle ??
            (isTuning
                ? 'Frekansa bağlanıyor…'
                : [station.countryLabel, station.subtitle]
                    .where((e) => e.isNotEmpty)
                    .join(' · '));

        return Material(
          color: AppColors.surfaceElevated,
          child: InkWell(
            onTap: () => _openExpandedSheet(context),
            child: Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isError
                          ? AppColors.coralSoft
                          : isPlaying
                          ? AppColors.emeraldSoft
                          : AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: isTuning
                        ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.amber,
                            ),
                          )
                        : Icon(
                            isError
                                ? Icons.error_outline_rounded
                                : isPlaying
                                ? Icons.graphic_eq_rounded
                                : Icons.radio_rounded,
                            color: isError
                                ? AppColors.coral
                                : isPlaying
                                ? AppColors.emerald
                                : AppColors.amber,
                            size: 21,
                          ),
                  ),
                  const SizedBox(width: 11),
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (controller.sleepRemaining != null) ...[
                              const SizedBox(width: 6),
                              Text(
                                _formatSleep(controller.sleepRemaining!),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.mint,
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
                              color: isError
                                  ? AppColors.coral
                                  : AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isPlaying ? 'Duraklat' : 'Oynat',
                    onPressed: controller.togglePlayPause,
                    icon: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: AppColors.amber,
                      size: 26,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Yayını kapat',
                    onPressed: controller.stopListening,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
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

  const _NowPlayingSheet({required this.controller});

  static const List<({String label, Duration? duration})> _sleepOptions = [
    (label: 'Kapalı', duration: null),
    (label: '15 dk', duration: Duration(minutes: 15)),
    (label: '30 dk', duration: Duration(minutes: 30)),
    (label: '45 dk', duration: Duration(minutes: 45)),
    (label: '60 dk', duration: Duration(minutes: 60)),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final station = controller.activeStation;
        if (station == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Navigator.canPop(context)) Navigator.pop(context);
          });
          return const SizedBox.shrink();
        }

        final isPlaying = controller.isPlaying;
        final isTuning = controller.isTuning;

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
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      station.isSpoken
                          ? Icons.mic_rounded
                          : Icons.radio_rounded,
                      color: AppColors.emerald,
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
                          style: const TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: AppColors.mint,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          station.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (station.countryLabel.isNotEmpty ||
                            station.subtitle.isNotEmpty)
                          Text(
                            [station.countryLabel, station.subtitle]
                                .where((e) => e.isNotEmpty)
                                .join(' · '),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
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
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.music_note_rounded,
                        size: 18,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          controller.icyTitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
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
                  style: const TextStyle(color: AppColors.coral, fontSize: 13),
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
                      backgroundColor: AppColors.amber,
                      foregroundColor: AppColors.ink,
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
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: controller.isMuted ? 0.0 : controller.volume,
                      activeColor: AppColors.amber,
                      onChanged: (v) => controller.setVolume(v, persist: false),
                      onChangeEnd: (v) => controller.setVolume(v, persist: true),
                    ),
                  ),
                  Text(
                    '%${((controller.isMuted ? 0.0 : controller.volume) * 100).round()}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.amber,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.bedtime_outlined,
                    size: 18,
                    color: AppColors.mint,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Uyku Zamanlayıcısı',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const Spacer(),
                  if (controller.sleepRemaining != null)
                    Text(
                      _formatSleep(controller.sleepRemaining!),
                      style: const TextStyle(
                        color: AppColors.amber,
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
