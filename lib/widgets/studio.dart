import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

const artPath = 'assets/studio/shortwave.webp';
const studioPadding = EdgeInsets.fromLTRB(20, 10, 20, 26);
const heroTitle = TextStyle(
  fontSize: 39,
  height: 1.02,
  fontWeight: FontWeight.w800,
  letterSpacing: -1.7,
);
const sectionTitle = TextStyle(
  fontSize: 21,
  fontWeight: FontWeight.w700,
  letterSpacing: -.6,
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
  final Color color;
  const Kicker(this.text, {super.key, this.color = AppColors.mint});
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: color,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.3,
    ),
  );
}

class StudioPanel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  const StudioPanel({
    super.key,
    required this.child,
    this.color = AppColors.surface,
    this.padding = const EdgeInsets.all(17),
  });
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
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
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.amber,
      foregroundColor: AppColors.ink,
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
          style: const TextStyle(height: 1.5, color: AppColors.textSecondary),
        ),
        if (retry != null)
          TextButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Tekrar dene'),
          ),
      ],
    ),
  );
}

enum StudioTab {
  daily('Günlük'),
  random('Rastgele'),
  language('Dil Atölyesi'),
  boards('Sıralama');

  final String label;
  const StudioTab(this.label);
}

class StudioGlyph extends StatelessWidget {
  final StudioTab tab;
  final Color color;
  final double size;
  const StudioGlyph(
    this.tab, {
    super.key,
    this.color = AppColors.mint,
    this.size = 25,
  });
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _Glyph(tab, color)),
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
      case StudioTab.daily:
        c.drawCircle(const Offset(14, 14), 5.2, p);
        for (int i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          line(
            14 + math.cos(a) * 8.4,
            14 + math.sin(a) * 8.4,
            14 + math.cos(a) * 11,
            14 + math.sin(a) * 11,
          );
        }
      case StudioTab.random:
        c.drawPath(
          Path()
            ..moveTo(3, 7.5)
            ..lineTo(6.5, 7.5)
            ..cubicTo(12, 7.5, 14, 20, 20, 20)
            ..lineTo(25, 20)
            ..moveTo(21, 16)
            ..lineTo(25, 20)
            ..lineTo(21, 24),
          p,
        );
        c.drawPath(
          Path()
            ..moveTo(3, 20)
            ..lineTo(6, 20)
            ..quadraticBezierTo(9, 20, 11, 16.8)
            ..moveTo(15.5, 10.5)
            ..quadraticBezierTo(18, 7.5, 20, 7.5)
            ..lineTo(25, 7.5)
            ..moveTo(21, 3.5)
            ..lineTo(25, 7.5)
            ..lineTo(21, 11.5),
          p,
        );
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
      case StudioTab.boards:
        c.drawPath(
          Path()
            ..moveTo(3, 24)
            ..lineTo(3, 14)
            ..lineTo(10, 14)
            ..lineTo(10, 6)
            ..lineTo(17, 6)
            ..lineTo(17, 11)
            ..lineTo(24, 11)
            ..lineTo(24, 24)
            ..close(),
          p,
        );
        line(10, 18, 10, 24);
        line(17, 15, 17, 24);
    }
  }

  @override
  bool shouldRepaint(_Glyph old) => tab != old.tab || color != old.color;
}

class DialRule extends StatelessWidget {
  const DialRule({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 15,
    width: double.infinity,
    child: CustomPaint(painter: _Dial()),
  );
}

class _Dial extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = AppColors.mint.withAlpha(140)
      ..strokeWidth = 1;
    for (double x = 1; x < s.width; x += 6) {
      final h = ((x - 1) ~/ 6) % 5 == 0 ? 11.0 : 5.0;
      c.drawLine(Offset(x, 0), Offset(x, h), p);
    }
    c.drawLine(
      Offset(s.width * .71, 0),
      Offset(s.width * .71, 14),
      Paint()
        ..color = AppColors.amber
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Dial old) => false;
}
