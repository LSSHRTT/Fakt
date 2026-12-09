import 'package:flutter/material.dart';

/// Couleurs MyFakt (mêmes que le site myfakt.fr).
class AppColors {
  static const background = Color(0xFF000302);
  static const surface = Color(0xFF07130E);
  static const surfaceHigh = Color(0xFF0E1E17);
  static const border = Color(0xFF1A3328);
  static const green = Color(0xFF19FF8C); // vert aurore
  static const greenLight = Color(0xFF7CFFC4);
  static const greenDark = Color(0xFF10B981);
  static const text = Color(0xFFF2FFF8);
  static const muted = Color(0xFF9DB8AC);
  static const danger = Color(0xFFF87171);
  static const cyan = Color(0xFF2EE6D6);
  static const gold = Color(0xFFFDE68A);
}

class AppGradients {
  static const primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7CFFC4), Color(0xFF19FF8C), Color(0xFF10B981)],
  );

  static const hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B2421), Color(0xFF101614), Color(0xFF0A0D0C)],
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.green,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.green,
    onPrimary: AppColors.background,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    error: AppColors.danger,
  );

  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.border),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    // Sora : géométrique et grasse, la police de la marque (site + app).
    fontFamily: 'Sora',
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -2),
      displayMedium: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -1.6),
      headlineLarge: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -1.2),
      headlineMedium: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -1),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -.6),
      bodyLarge: TextStyle(letterSpacing: -.2),
      bodyMedium: TextStyle(letterSpacing: -.15),
    ),
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.green,
        foregroundColor: AppColors.background,
        minimumSize: const Size.fromHeight(54),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: AppColors.border),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.green, width: 1.5),
      ),
      labelStyle: const TextStyle(color: AppColors.muted),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.green.withValues(alpha: .18),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
