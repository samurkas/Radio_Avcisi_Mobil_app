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

class AppTheme {
  static ThemeData buildDarkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: 'DM Sans'),
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.amber,
        secondary: AppColors.emerald,
        error: AppColors.coral,
        surface: AppColors.surface,
        onPrimary: Color(0xFF0D1E1B),
        onSurface: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: TextStyle(color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
