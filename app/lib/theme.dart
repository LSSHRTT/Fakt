import 'package:flutter/material.dart';

/// Couleurs MyFakt — mêmes que le site myfakt.fr (direction « Rayons X »).
class AppColors {
  static const background = Color(0xFF040706);
  static const surface = Color(0xFF0B1512);
  static const surfaceHigh = Color(0xFF12201B);
  static const border = Color(0xFF1C2D27);
  static const green = Color(0xFF34D399);
  static const greenLight = Color(0xFF4ADE80);
  static const greenDark = Color(0xFF059669);
  static const lime = Color(0xFFB9F46B);
  static const teal = Color(0xFF2DD4BF);
  static const rose = Color(0xFFFB7185);
  static const paper = Color(0xFFF4F1EA);
  static const paperInk = Color(0xFF1A1F1C);
  static const text = Color(0xFFEEF7F2);
  static const muted = Color(0xFF93A79E);
  static const faint = Color(0xFF5E7169);
  static const danger = Color(0xFFF87171);
}

/// Les trois écritures de la marque.
class AppType {
  static const serif = 'Fraunces';
  static const mono = 'JetBrainsMono';

  /// Titre éditorial (serif). [weight] suit l'axe variable de Fraunces.
  static TextStyle display(
    double size, {
    double weight = 360,
    Color color = AppColors.text,
    bool italic = false,
    double height = 1.0,
  }) => TextStyle(
    fontFamily: serif,
    fontSize: size,
    height: height,
    color: color,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    letterSpacing: -size * .035,
    fontVariations: [FontVariation('wght', weight), FontVariation('opsz', size.clamp(9, 144).toDouble())],
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Micro-libellé technique (mono, capitales espacées).
  static TextStyle label({double size = 11, Color color = AppColors.muted, double weight = 500}) => TextStyle(
    fontFamily: mono,
    fontSize: size,
    color: color,
    letterSpacing: size * .16,
    fontVariations: [FontVariation('wght', weight)],
  );

  /// Montant ou donnée (mono, chiffres tabulaires).
  static TextStyle data({double size = 14, Color color = AppColors.text, double weight = 600}) => TextStyle(
    fontFamily: mono,
    fontSize: size,
    color: color,
    fontVariations: [FontVariation('wght', weight)],
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.green, brightness: Brightness.dark).copyWith(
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
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.text,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: AppType.display(22, weight: 420),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface.withValues(alpha: .72),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.text,
        foregroundColor: AppColors.background,
        disabledBackgroundColor: AppColors.surfaceHigh,
        minimumSize: const Size.fromHeight(56),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size.fromHeight(56),
        side: const BorderSide(color: AppColors.border),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.green, minimumSize: const Size(44, 44)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.green, width: 1.5)),
      labelStyle: const TextStyle(color: AppColors.muted),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.background.withValues(alpha: .92),
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.green.withValues(alpha: .16),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? AppColors.green : AppColors.muted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => AppType.label(size: 10, color: s.contains(WidgetState.selected) ? AppColors.text : AppColors.muted),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.green),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
