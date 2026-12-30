import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../theme/app_theme.dart';

const artPath = 'assets/studio/shortwave.webp';
const studioPadding = EdgeInsets.fromLTRB(20, 10, 20, 26);
const heroTitle = TextStyle(
  fontSize: 36,
  height: 1.04,
  fontWeight: FontWeight.w800,
  letterSpacing: -1.5,
);
const sectionTitle = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w700,
  letterSpacing: -.5,
);

String trDate(String day) {
  final d = DateTime.tryParse(day);
  if (d == null) return day;
  const months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];
  const days = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  return '${d.day} ${months[d.month - 1]} · ${days[d.weekday - 1]}';
}

class Kicker extends StatelessWidget {
  final String text;
  final Color? color;
  const Kicker(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: color ?? context.zonara.mint,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.3,
    ),
  );
}

class StudioPanel extends StatelessWidget {
  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  const StudioPanel({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(17),
  });
  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: color ?? z.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: z.border),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class PrimaryAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  const PrimaryAction(
    this.label,
    this.onPressed, {
    super.key,
    this.icon = Icons.arrow_forward_rounded,
  });
  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: z.amber,
        foregroundColor: z.ink,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'DM Sans',
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: Text(label, textAlign: TextAlign.center)),
          const SizedBox(width: 9),
          Icon(icon, size: 20),
        ],
      ),
    );
  }
}

class Notice extends StatelessWidget {
  final String text;
  final VoidCallback? retry;
  const Notice(this.text, {super.key, this.retry});
  @override
  Widget build(BuildContext context) => StudioPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: TextStyle(height: 1.5, color: context.zonara.textSecondary),
        ),
        if (retry != null)
          TextButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: Text(context.l10n.t('Tekrar dene', 'Try again')),
          ),
      ],
    ),
  );
}

enum StudioTab {
  discover('Keşfet'),
  atlas('Atlas'),
  language('Dil Stüdyosu'),
  challenge('Meydan Okuma');

  final String label;
  const StudioTab(this.label);
}

class StudioGlyph extends StatelessWidget {
  final StudioTab tab;
  final Color? color;
  final double size;
  const StudioGlyph(
    this.tab, {
    super.key,
    this.color,
    this.size = 25,
  });
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _Glyph(tab, color ?? context.zonara.mint),
    ),
  );
}

class _Glyph extends CustomPainter {
  final StudioTab tab;
  final Color color;
  _Glyph(this.tab, this.color);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 28);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(double x, double y, double xx, double yy) =>
        c.drawLine(Offset(x, y), Offset(xx, yy), p);
    switch (tab) {
      case StudioTab.discover:
        c.drawCircle(const Offset(14, 14), 10.5, p);
        c.drawPath(
          Path()
            ..moveTo(10, 18)
            ..lineTo(12.2, 12.2)
            ..lineTo(18, 10)
            ..lineTo(15.8, 15.8)
            ..close(),
          p,
        );
      case StudioTab.atlas:
        c.drawCircle(const Offset(14, 14), 10.5, p);
        c.drawOval(Rect.fromCenter(center: const Offset(14, 14), width: 9.5, height: 21), p);
        line(3.8, 14, 24.2, 14);
        line(6.0, 8.2, 22.0, 8.2);
        line(6.0, 19.8, 22.0, 19.8);
      case StudioTab.language:
        c.drawPath(
          Path()
            ..moveTo(8, 21)
            ..lineTo(4, 25)
            ..lineTo(4, 8)
            ..quadraticBezierTo(4, 4, 8, 4)
            ..lineTo(20, 4)
            ..quadraticBezierTo(24, 4, 24, 8)
            ..lineTo(24, 17)
            ..quadraticBezierTo(24, 21, 20, 21)
            ..close(),
          p,
        );
        line(9, 12, 9, 14);
        line(14, 9, 14, 16);
        line(19, 11, 19, 14);
      case StudioTab.challenge:
        c.drawCircle(const Offset(14, 14), 4.0, p);
        for (int i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          line(
            14 + math.cos(a) * 7.2,
            14 + math.sin(a) * 7.2,
            14 + math.cos(a) * 10.8,
            14 + math.sin(a) * 10.8,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_Glyph old) => tab != old.tab || color != old.color;
}

class DialRule extends StatelessWidget {
  const DialRule({super.key});
  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return SizedBox(
      height: 15,
      width: double.infinity,
      child: CustomPaint(painter: _Dial(tickColor: z.mint.withAlpha(140), needleColor: z.amber)),
    );
  }
}

class _Dial extends CustomPainter {
  final Color tickColor;
  final Color needleColor;
  _Dial({required this.tickColor, required this.needleColor});
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = tickColor
      ..strokeWidth = 1;
    for (double x = 1; x < s.width; x += 6) {
      final h = ((x - 1) ~/ 6) % 5 == 0 ? 11.0 : 5.0;
      c.drawLine(Offset(x, 0), Offset(x, h), p);
    }
    c.drawLine(
      Offset(s.width * .71, 0),
      Offset(s.width * .71, 14),
      Paint()
        ..color = needleColor
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Dial old) =>
      old.tickColor != tickColor || old.needleColor != needleColor;
}
