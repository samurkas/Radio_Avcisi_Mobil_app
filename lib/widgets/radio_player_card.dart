import 'package:flutter/material.dart';

import '../core/app_strings.dart';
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
    final z = context.zonara;
    final l = context.l10n;
    final progress = (timeRemaining / totalTime).clamp(0.0, 1.0);
    final timerColor = timeRemaining <= 5
        ? z.coral
        : (timeRemaining <= 10 ? z.amber : z.emerald);
    final showExtend = timeExpired && canInteract && !extendedTime;
    final secs = timeRemaining.ceil();

    return AnimatedBuilder(
      animation: audioController,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: z.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: z.border),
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
                  Icon(Icons.timer_rounded, size: 18, color: timerColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      timeExpired
                          ? (showExtend
                              ? l.t('Süre doldu', "Time's up")
                              : l.t(
                                  'Süre doldu (tahmin yapabilirsin)',
                                  "Time's up (you can still guess)",
                                ))
                          : extendedTime
                          ? l.t('Ek süre: $secs sn', 'Bonus time: ${secs}s')
                          : l.t('$secs sn kaldı', '${secs}s left'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: timerColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  if (showExtend)
                    TextButton.icon(
                      onPressed: onExtendTime,
                      icon: const Icon(Icons.replay_10_rounded, size: 18),
                      label: Text(l.t('+10 sn Dinle', '+10s Listen')),
                      style: TextButton.styleFrom(
                        foregroundColor: z.amber,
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
                  backgroundColor: z.background,
                  valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed:
                        canInteract && !timeExpired ? onTogglePlayPause : null,
                    tooltip: audioController.isPlaying
                        ? l.t('Duraklat', 'Pause')
                        : l.t('Oynat', 'Play'),
                    style: IconButton.styleFrom(
                      backgroundColor: z.surfaceElevated,
                      foregroundColor: z.amber,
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
                    tooltip: audioController.isMuted
                        ? l.t('Sesi aç', 'Unmute')
                        : l.t('Sessize al', 'Mute'),
                    color: z.textSecondary,
                    icon: Icon(
                      audioController.isMuted || audioController.volume == 0
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: audioController.isMuted
                          ? 0.0
                          : audioController.volume,
                      onChanged: (v) => audioController.setVolume(v),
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
                    color: z.amberSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: z.amber.withAlpha(110)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        color: z.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          hintText!,
                          style: TextStyle(
                            color: z.textPrimary,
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
                      icon: const Icon(Icons.tips_and_updates_rounded, size: 17),
                      label: Text(
                        hintUsed
                            ? l.t('İpucu Kullanıldı', 'Hint Used')
                            : l.t('İpucu (-250)', 'Hint (-250)'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: z.amber,
                        side: BorderSide(
                          color: (canInteract && !hintUsed)
                              ? z.amber.withAlpha(140)
                              : z.border,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: canInteract ? onSkipBroken : null,
                      icon: const Icon(Icons.sync_problem_rounded, size: 17),
                      label: Text(
                        l.t('Yayın Değiştir', 'Switch Stream'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: z.textSecondary,
                        side: BorderSide(color: z.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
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
