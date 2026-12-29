import 'package:flutter/material.dart';

class AppColors {
  static const ink = Color(0xFF102925);
  static const mint = Color(0xFF9FD6BE);
  static const Color background = Color(0xFF0D1E1B);
  static const Color surface = Color(0xFF162B26);
  static const Color surfaceElevated = Color(0xFF203832);
  static const Color border = Color(0xFF344B41);

  static const Color amber = Color(0xFFFFAB72);
  static const Color amberSoft = Color(0x33FFAB72);
  static const Color emerald = Color(0xFF83D6AA);
  static const Color emeraldSoft = Color(0x2E83D6AA);
  static const Color coral = Color(0xFFFF8779);
  static const Color coralSoft = Color(0x2EFF8779);
  static const Color sky = Color(0xFFA4C8E9);

  static const Color textPrimary = Color(0xFFFAF5E9);
  static const Color textSecondary = Color(0xFFB3C4B9);
}

class ZonaraPalette extends ThemeExtension<ZonaraPalette> {
  final Color ink;
  final Color mint;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color featurePanel;
  final Color border;
  final Color amber;
  final Color amberSoft;
  final Color emerald;
  final Color emeraldSoft;
  final Color coral;
  final Color coralSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color navIndicator;
  final bool isDark;

  const ZonaraPalette({
    required this.ink,
    required this.mint,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.featurePanel,
    required this.border,
    required this.amber,
    required this.amberSoft,
    required this.emerald,
    required this.emeraldSoft,
    required this.coral,
    required this.coralSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.navIndicator,
    required this.isDark,
  });

  static const dark = ZonaraPalette(
    ink: Color(0xFF102925),
    mint: Color(0xFF9FD6BE),
    background: Color(0xFF0D1E1B),
    surface: Color(0xFF162B26),
    surfaceElevated: Color(0xFF203832),
    featurePanel: Color(0xFF264B3E),
    border: Color(0xFF344B41),
    amber: Color(0xFFFFAB72),
    amberSoft: Color(0x33FFAB72),
    emerald: Color(0xFF83D6AA),
    emeraldSoft: Color(0x2E83D6AA),
    coral: Color(0xFFFF8779),
    coralSoft: Color(0x2EFF8779),
    textPrimary: Color(0xFFFAF5E9),
    textSecondary: Color(0xFFB3C4B9),
    navIndicator: Color(0xFF355248),
    isDark: true,
  );

  static const light = ZonaraPalette(
    ink: Color(0xFFFAF5E9),
    mint: Color(0xFF1F6B57),
    background: Color(0xFFF5F2EA),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEAE5D9),
    featurePanel: Color(0xFFE1ECE5),
    border: Color(0xFFD3CEC0),
    amber: Color(0xFFD96B27),
    amberSoft: Color(0x24D96B27),
    emerald: Color(0xFF157A54),
    emeraldSoft: Color(0x1F157A54),
    coral: Color(0xFFC94236),
    coralSoft: Color(0x1FC94236),
    textPrimary: Color(0xFF102925),
    textSecondary: Color(0xFF4D635B),
    navIndicator: Color(0xFFD6E6DD),
    isDark: false,
  );

  @override
  ZonaraPalette copyWith({
    Color? ink,
    Color? mint,
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? featurePanel,
    Color? border,
    Color? amber,
    Color? amberSoft,
    Color? emerald,
    Color? emeraldSoft,
    Color? coral,
    Color? coralSoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? navIndicator,
    bool? isDark,
  }) => ZonaraPalette(
    ink: ink ?? this.ink,
    mint: mint ?? this.mint,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surfaceElevated: surfaceElevated ?? this.surfaceElevated,
    featurePanel: featurePanel ?? this.featurePanel,
    border: border ?? this.border,
    amber: amber ?? this.amber,
    amberSoft: amberSoft ?? this.amberSoft,
    emerald: emerald ?? this.emerald,
    emeraldSoft: emeraldSoft ?? this.emeraldSoft,
    coral: coral ?? this.coral,
    coralSoft: coralSoft ?? this.coralSoft,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    navIndicator: navIndicator ?? this.navIndicator,
    isDark: isDark ?? this.isDark,
  );

  @override
  ZonaraPalette lerp(ThemeExtension<ZonaraPalette>? other, double t) {
    if (other is! ZonaraPalette) return this;
    return ZonaraPalette(
      ink: Color.lerp(ink, other.ink, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      featurePanel: Color.lerp(featurePanel, other.featurePanel, t)!,
      border: Color.lerp(border, other.border, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberSoft: Color.lerp(amberSoft, other.amberSoft, t)!,
      emerald: Color.lerp(emerald, other.emerald, t)!,
      emeraldSoft: Color.lerp(emeraldSoft, other.emeraldSoft, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      coralSoft: Color.lerp(coralSoft, other.coralSoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      navIndicator: Color.lerp(navIndicator, other.navIndicator, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension ZonaraThemeContext on BuildContext {
  ZonaraPalette get zonara =>
      Theme.of(this).extension<ZonaraPalette>() ?? ZonaraPalette.dark;
}

class AppTheme {
  static ThemeData buildDarkTheme() => _build(
    base: ThemeData.dark(useMaterial3: true),
    palette: ZonaraPalette.dark,
    brightness: Brightness.dark,
  );

  static ThemeData buildLightTheme() => _build(
    base: ThemeData.light(useMaterial3: true),
    palette: ZonaraPalette.light,
    brightness: Brightness.light,
  );

  static ThemeData _build({
    required ThemeData base,
    required ZonaraPalette palette,
    required Brightness brightness,
  }) {
    return base.copyWith(
      extensions: [palette],
      textTheme: base.textTheme.apply(
        fontFamily: 'DM Sans',
        bodyColor: palette.textPrimary,
        displayColor: palette.textPrimary,
      ),
      scaffoldBackgroundColor: palette.background,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: palette.amber,
        onPrimary: palette.ink,
        secondary: palette.emerald,
        onSecondary: palette.ink,
        error: palette.coral,
        onError: Colors.white,
        surface: palette.surface,
        onSurface: palette.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'DM Sans',
          color: palette.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surfaceElevated,
        contentTextStyle: TextStyle(color: palette.textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
      dividerColor: palette.border,
    );
  }
}
