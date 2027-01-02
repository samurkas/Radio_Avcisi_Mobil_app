import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../theme/app_theme.dart';

class FrequencyVisualizer extends StatefulWidget {
  final bool isPlaying;
  final bool isTuning;
  final double volume;
  final double dialProgress;

  const FrequencyVisualizer({
    super.key,
    required this.isPlaying,
    required this.isTuning,
    required this.volume,
    required this.dialProgress,
  });

  @override
  State<FrequencyVisualizer> createState() => _FrequencyVisualizerState();
}

class _FrequencyVisualizerState extends State<FrequencyVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool get _shouldAnimate => widget.isPlaying || widget.isTuning;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (_shouldAnimate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant FrequencyVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!_shouldAnimate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final freqMhz = (87.5 + widget.dialProgress.clamp(0.0, 1.0) * 20.5)
        .toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: z.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: z.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _LiveIndicator(
                isPlaying: widget.isPlaying,
                isTuning: widget.isTuning,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.isTuning
                      ? l.t('FREKANS ARANIYOR…', 'TUNING IN…')
                      : l.t('$freqMhz MHz • GİZLİ', '$freqMhz MHz • HIDDEN'),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: z.amber,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 62,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _EqualizerPainter(
                    phase: _controller.value * 2 * pi,
                    isPlaying: widget.isPlaying,
                    isTuning: widget.isTuning,
                    energy: widget.isPlaying
                        ? (0.35 + 0.65 * widget.volume)
                        : (widget.isTuning ? 0.3 : 0.08),
                    amber: z.amber,
                    emerald: z.emerald,
                    border: z.border,
                  ),
                  size: const Size(double.infinity, 62),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 22,
            child: CustomPaint(
              painter: _DialTicksPainter(
                needlePosition: widget.dialProgress,
                border: z.border,
                amber: z.amber,
              ),
              size: const Size(double.infinity, 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveIndicator extends StatelessWidget {
  final bool isPlaying;
  final bool isTuning;

  const _LiveIndicator({required this.isPlaying, required this.isTuning});

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final Color dotColor = isPlaying
        ? z.emerald
        : (isTuning ? z.amber : z.textSecondary);
    final String label = isPlaying
        ? l.t('CANLI', 'LIVE')
        : (isTuning
            ? l.t('BAĞLANIYOR', 'TUNING')
            : l.t('DURAKLATILDI', 'PAUSED'));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dotColor.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dotColor.withAlpha(110)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: dotColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _EqualizerPainter extends CustomPainter {
  final double phase;
  final bool isPlaying;
  final bool isTuning;
  final double energy;
  final Color amber;
  final Color emerald;
  final Color border;

  const _EqualizerPainter({
    required this.phase,
    required this.isPlaying,
    required this.isTuning,
    required this.energy,
    required this.amber,
    required this.emerald,
    required this.border,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const int barCount = 28;
    const double gap = 4.0;
    final double barWidth = (size.width - (barCount - 1) * gap) / barCount;
    final double centerY = size.height / 2;

    for (int i = 0; i < barCount; i++) {
      final double norm = i / (barCount - 1);
      final double envelope = sin(norm * pi);
      final double wave = isTuning
          ? (0.5 + 0.5 * sin(phase * 3 + i * 0.65))
          : (0.45 +
              0.35 * sin(phase * 2 + i * 0.55) +
              0.2 * cos(phase * 3 - i * 0.9));

      final double height =
          max(6.0, size.height * energy * (0.25 + 0.75 * envelope) * wave);

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(i * (barWidth + gap) + barWidth / 2, centerY),
          width: barWidth,
          height: height,
        ),
        const Radius.circular(4),
      );

      final paint = Paint()
        ..color = isPlaying
            ? Color.lerp(amber, emerald, norm * 0.45)!
            : (isTuning ? amber.withAlpha(150) : border);

      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EqualizerPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.isPlaying != isPlaying ||
      oldDelegate.isTuning != isTuning ||
      oldDelegate.energy != energy ||
      oldDelegate.amber != amber ||
      oldDelegate.emerald != emerald ||
      oldDelegate.border != border;
}

class _DialTicksPainter extends CustomPainter {
  final double needlePosition;
  final Color border;
  final Color amber;

  const _DialTicksPainter({
    required this.needlePosition,
    required this.border,
    required this.amber,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final tickPaint = Paint()
      ..color = border
      ..strokeWidth = 1.4;

    const int tickCount = 36;
    for (int i = 0; i <= tickCount; i++) {
      final x = (size.width / tickCount) * i;
      final isMajor = i % 6 == 0;
      final top = isMajor ? 2.0 : 8.0;
      canvas.drawLine(
        Offset(x, top),
        Offset(x, size.height - 2),
        tickPaint,
      );
    }

    final clamped = needlePosition.clamp(0.05, 0.95);
    final needleX = size.width * clamped;
    final needlePaint = Paint()
      ..color = amber
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(needleX, 0),
      Offset(needleX, size.height),
      needlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DialTicksPainter oldDelegate) =>
      oldDelegate.needlePosition != needlePosition ||
      oldDelegate.border != border ||
      oldDelegate.amber != amber;
}
