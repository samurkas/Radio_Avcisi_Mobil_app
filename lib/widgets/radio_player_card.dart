import 'package:flutter/material.dart';

import '../services/radio_audio_controller.dart';
import '../theme/app_theme.dart';
import 'frequency_visualizer.dart';

class RadioPlayerCard extends StatelessWidget {
  final RadioAudioController audioController;
  final double timeRemaining;
  final double totalTime;
  final double dialSeed;
  final bool hintUsed;
  final String? hintText;
  final bool canInteract;
  final bool timeExpired;
  final bool extendedTime;
  final VoidCallback onUseHint;
  final VoidCallback onExtendTime;
  final VoidCallback onSkipBroken;
  final VoidCallback onTogglePlayPause;

  const RadioPlayerCard({
    super.key,
    required this.audioController,
    required this.timeRemaining,
    required this.totalTime,
    required this.dialSeed,
    required this.hintUsed,
    required this.hintText,
    required this.canInteract,
    required this.timeExpired,
    required this.extendedTime,
    required this.onUseHint,
    required this.onExtendTime,
    required this.onSkipBroken,
    required this.onTogglePlayPause,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (timeRemaining / totalTime).clamp(0.0, 1.0);
    final timerColor = timeRemaining <= 5
        ? AppColors.coral
        : (timeRemaining <= 10 ? AppColors.amber : AppColors.emerald);

    return AnimatedBuilder(
      animation: audioController,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FrequencyVisualizer(
                isPlaying: audioController.isPlaying,
                isTuning: audioController.isTuning,
                volume: audioController.isMuted ? 0.0 : audioController.volume,
                dialProgress: dialSeed,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.timer_outlined, size: 18, color: timerColor),
                  const SizedBox(width: 6),
                  Text(
                    timeExpired
                        ? 'Süre doldu (tahmin yapabilirsin)'
                        : extendedTime
                            ? 'Ek süre: ${timeRemaining.ceil()} sn'
                            : '${timeRemaining.ceil()} sn kaldı',
                    style: TextStyle(
                      color: timerColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const Spacer(),
                  if (timeExpired && canInteract && !extendedTime)
                    TextButton.icon(
                      onPressed: onExtendTime,
                      icon: const Icon(Icons.replay_10, size: 18),
                      label: const Text('+10 sn Dinle'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.amber,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: AppColors.background,
                  valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: canInteract && !timeExpired ? onTogglePlayPause : null,
                    tooltip: audioController.isPlaying ? 'Duraklat' : 'Oynat',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceElevated,
                      foregroundColor: AppColors.amber,
                    ),
                    icon: Icon(
                      audioController.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: audioController.toggleMute,
                    tooltip: audioController.isMuted ? 'Sesi Aç' : 'Sessize Al',
                    color: AppColors.textSecondary,
                    icon: Icon(
                      audioController.isMuted || audioController.volume == 0
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.amber,
                        inactiveTrackColor: AppColors.border,
                        thumbColor: AppColors.amber,
                        trackHeight: 4,
                      ),
                      child: Slider(
                        value: audioController.isMuted
                            ? 0.0
                            : audioController.volume,
                        onChanged: (v) => audioController.setVolume(v),
                      ),
                    ),
                  ),
                ],
              ),
              if (hintText != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.amber.withAlpha(110)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        color: AppColors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          hintText!,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (canInteract && !hintUsed) ? onUseHint : null,
                      icon: const Icon(Icons.tips_and_updates_outlined, size: 17),
                      label: Text(
                        hintUsed ? 'İpucu Kullanıldı' : 'İpucu (-250)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.amber,
                        side: BorderSide(
                          color: (canInteract && !hintUsed)
                              ? AppColors.amber.withAlpha(140)
                              : AppColors.border,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: canInteract ? onSkipBroken : null,
                      icon: const Icon(Icons.report_problem_outlined, size: 17),
                      label: const Text(
                        'Yayın Sessiz / Değiştir',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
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
