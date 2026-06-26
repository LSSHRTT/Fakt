import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFF0E1116);
  static const surface = Color(0xFF161B22);
  static const accent = Color(0xFF34D399);
  static const accent2 = Color(0xFF22D3EE);
  static const text = Color(0xFFE7EDF3);
  static const muted = Color(0xFF9AA7B4);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.dark,
  ).copyWith(
    surface: AppColors.bg,
    surfaceContainerHighest: AppColors.surface,
    primary: AppColors.accent,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      centerTitle: true,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: const BorderSide(color: Color(0xFF222A33)),
      ),
    ),
  );
}
