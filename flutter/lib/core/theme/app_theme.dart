import 'package:flutter/material.dart';

/// Système de thème Fakt — fintech sombre, vert menthe, chaleureux et net.
/// Palette et composants centralisés ici (single source of truth du design).
class AppColors {
  static const bg = Color(0xFF0B0F14); // fond profond
  static const surface = Color(0xFF151B23); // cartes / champs
  static const surfaceHigh = Color(0xFF1C2530); // éléments surélevés
  static const accent = Color(0xFF34D399); // menthe — action principale
  static const accent2 = Color(0xFF22D3EE); // cyan — secondaire / "bien placé"
  static const premium = Color(0xFFFBBF24); // or — Premium
  static const text = Color(0xFFE7EDF3);
  static const muted = Color(0xFF93A1B0);
  static const border = Color(0xFF232C37);
  static const danger = Color(0xFFF87171);
  static const onAccent = Color(0xFF04130C); // texte sur menthe

  // Dégradés de marque
  static const brandGradient = LinearGradient(
    colors: [accent, accent2],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

const double kRadius = 16;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.dark,
  ).copyWith(
    surface: AppColors.bg,
    surfaceContainerHighest: AppColors.surfaceHigh,
    primary: AppColors.accent,
    secondary: AppColors.accent2,
    error: AppColors.danger,
    onPrimary: AppColors.onAccent,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: _textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle:
          TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w700),
      iconTheme: IconThemeData(color: AppColors.text),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        minimumSize: const Size.fromHeight(54),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: Color(0xFF5D6772)),
      labelStyle: const TextStyle(color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFF1A212A), thickness: 1),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: TextStyle(color: AppColors.text),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

const _textTheme = TextTheme(
  displaySmall:
      TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, letterSpacing: -0.5),
  headlineSmall: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800),
  titleLarge: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
  titleMedium: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
  bodyLarge: TextStyle(color: AppColors.text),
  bodyMedium: TextStyle(color: AppColors.text),
  bodySmall: TextStyle(color: AppColors.muted),
);
