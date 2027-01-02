import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../theme/app_theme.dart';

const artPath = 'assets/studio/shortwave.webp';
const studioPadding = EdgeInsets.fromLTRB(20, 10, 20, 26);
const heroTitle = TextStyle(
  fontFamily: 'DM Sans',
  fontSize: 32,
  height: 1.12,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.5,
);
const sectionTitle = TextStyle(
  fontFamily: 'DM Sans',
  fontSize: 19,
  height: 1.2,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.2,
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

class LocalizedBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const LocalizedBackButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.t('Geri', 'Back'),
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}

class Kicker extends StatelessWidget {
  final String text;
  final Color? color;
  const Kicker(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: 'DM Sans',
      color: color ?? context.zonara.mint,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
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
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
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
            icon: const Icon(Icons.refresh_rounded),
            label: Text(context.l10n.t('Tekrar dene', 'Try again')),
          ),
      ],
    ),
  );
}

enum StudioTab {
  discover('Keşfet'),
  atlas('Atlas'),
  language('Diller'),
  challenge('Yarışma');

  final String label;
  const StudioTab(this.label);
}

class StudioGlyph extends StatelessWidget {
  final StudioTab tab;
  final Color? color;
  final double size;
  final bool selected;
  const StudioGlyph(
    this.tab, {
    super.key,
    this.color,
    this.size = 24,
    this.selected = false,
  });

  IconData get _icon => switch (tab) {
    StudioTab.discover =>
      selected ? Icons.explore_rounded : Icons.explore_outlined,
    StudioTab.atlas =>
      selected ? Icons.public_rounded : Icons.public_outlined,
    StudioTab.language => Icons.translate_rounded,
    StudioTab.challenge =>
      selected ? Icons.emoji_events_rounded : Icons.emoji_events_outlined,
  };

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Icon(_icon, size: size, color: color ?? context.zonara.mint),
  );
}

class DialRule extends StatelessWidget {
  const DialRule({super.key});
  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    return SizedBox(
      height: 15,
      width: double.infinity,
      child: CustomPaint(
        painter: _Dial(tickColor: z.mint.withAlpha(140), needleColor: z.amber),
      ),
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
