import 'package:flutter/material.dart';

import 'tokens.dart';
export 'tokens.dart';

/// Fakt — design system moderne blanc/vert (2026-09-20).
///
/// Identité : moderne, premium, marketing-driven.
/// - Clair : blanc pur #FFFFFF, surfaces grises subtiles, vert émeraude #10B981
/// - Sombre : noir profond #0A0A0A, surfaces grises, vert lumineux
///
/// Principes : clarté absolue, espaces généreux, hiérarchie par contraste,
/// typographie système, zéro effet décoratif gratuit.
abstract final class AppColors {
  // ── Clair (moderne) ──────────────────────────────────────────────────────
  static const white = Color(0xFFFFFFFF);
  static const surfaceLight = Color(0xFFF9FAFB);
  static const surfaceLight2 = Color(0xFFF3F4F6);
  static const borderLight = Color(0xFFE5E7EB);
  static const borderLightStrong = Color(0xFFD1D5DB);

  // ── Accents ──────────────────────────────────────────────────────────────
  static const emerald = Color(0xFF10B981);
  static const emeraldDeep = Color(0xFF059669);
  static const emeraldSoft = Color(0xFFD1FAE5);
  static const gold = Color(0xFFF59E0B);
  static const goldDeep = Color(0xFFD97706);

  // ── Sémantique ───────────────────────────────────────────────────────────
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);

  // ── Sombre (moderne) ─────────────────────────────────────────────────────
  static const black = Color(0xFF0A0A0A);
  static const surfaceDark = Color(0xFF171717);
  static const surfaceDark2 = Color(0xFF262626);
  static const borderDark = Color(0xFF404040);
  static const borderDarkStrong = Color(0xFF525252);

  // ── Texte ────────────────────────────────────────────────────────────────
  static const textDark = Color(0xFF171717);
  static const textDarkSoft = Color(0xFF525252);
  static const textLight = Color(0xFFF9FAFB);
  static const textLightSoft = Color(0xFFA3A3A3);

  // ── Alias de compatibilité ───────────────────────────────────────────────
  static const canvas = white;
  static const accent = emerald;
  static const accentDeep = emeraldDeep;
  static const premium = gold;
  static const premiumDeep = goldDeep;
  static const muted = Color(0xFF737373);
}

@immutable
class FaktTheme extends ThemeExtension<FaktTheme> {
  const FaktTheme({
    required this.canvas,
    required this.surfaceLow,
    required this.surface,
    required this.surfaceHigh,
    required this.border,
    required this.borderStrong,
    required this.surfaceTop,
    required this.text,
    required this.textSoft,
    required this.muted,
    required this.muted2,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.info,
    required this.warning,
    required this.danger,
    required this.premium,
    required this.onPremium,
    this.space = const FaktSpacing(),
    this.radii = const FaktRadii(),
    this.motion = const FaktMotion(),
    this.elevation = const FaktElevation(),
    this.type = const FaktTypeScale(),
  });

  final Color canvas;
  final Color surfaceLow;
  final Color surface;
  final Color surfaceHigh;
  final Color surfaceTop;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textSoft;
  final Color muted;
  final Color muted2;
  final Color primary;
  final Color onPrimary;
  final Color success;
  final Color info;
  final Color warning;
  final Color danger;
  final Color premium;
  final Color onPremium;

  final FaktSpacing space;
  final FaktRadii radii;
  final FaktMotion motion;
  final FaktElevation elevation;
  @override
  final FaktTypeScale type;

  /// Mode sombre — noir profond + vert lumineux.
  static const dark = FaktTheme(
    canvas: AppColors.black,
    surfaceLow: AppColors.surfaceDark,
    surface: AppColors.surfaceDark,
    surfaceHigh: AppColors.surfaceDark2,
    surfaceTop: AppColors.surfaceDark2,
    border: AppColors.borderDark,
    borderStrong: AppColors.borderDarkStrong,
    text: AppColors.textLight,
    textSoft: AppColors.textLightSoft,
    muted: AppColors.textLightSoft,
    muted2: AppColors.textLightSoft,
    primary: Color(0xFF34D399),
    onPrimary: AppColors.black,
    success: Color(0xFF34D399),
    info: Color(0xFF60A5FA),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    premium: Color(0xFFFCD34D),
    onPremium: AppColors.black,
  );

  /// Mode clair — blanc pur + vert émeraude.
  static const light = FaktTheme(
    canvas: AppColors.white,
    surfaceLow: AppColors.surfaceLight,
    surface: AppColors.white,
    surfaceHigh: AppColors.surfaceLight2,
    surfaceTop: AppColors.surfaceLight2,
    border: AppColors.borderLight,
    borderStrong: AppColors.borderLightStrong,
    text: AppColors.textDark,
    textSoft: AppColors.textDarkSoft,
    muted: AppColors.muted,
    muted2: AppColors.muted,
    primary: AppColors.emerald,
    onPrimary: AppColors.white,
    success: AppColors.emerald,
    info: Color(0xFF3B82F6),
    warning: AppColors.warning,
    danger: AppColors.danger,
    premium: AppColors.gold,
    onPremium: AppColors.white,
  );

  @override
  FaktTheme copyWith({
    Color? canvas,
    Color? surfaceLow,
    Color? surface,
    Color? surfaceHigh,
    Color? border,
    Color? borderStrong,
    Color? surfaceTop,
    Color? text,
    Color? textSoft,
    Color? muted,
    Color? muted2,
    Color? primary,
    Color? onPrimary,
    Color? success,
    Color? info,
    Color? warning,
    Color? danger,
    Color? premium,
    Color? onPremium,
    FaktSpacing? space,
    FaktRadii? radii,
    FaktMotion? motion,
    FaktElevation? elevation,
    FaktTypeScale? type,
  }) => FaktTheme(
    canvas: canvas ?? this.canvas,
    surfaceLow: surfaceLow ?? this.surfaceLow,
    surface: surface ?? this.surface,
    surfaceHigh: surfaceHigh ?? this.surfaceHigh,
    surfaceTop: surfaceTop ?? this.surfaceTop,
    border: border ?? this.border,
    borderStrong: borderStrong ?? this.borderStrong,
    text: text ?? this.text,
    textSoft: textSoft ?? this.textSoft,
    muted: muted ?? this.muted,
    muted2: muted2 ?? this.muted2,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    success: success ?? this.success,
    info: info ?? this.info,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    premium: premium ?? this.premium,
    onPremium: onPremium ?? this.onPremium,
    space: space ?? this.space,
    radii: radii ?? this.radii,
    motion: motion ?? this.motion,
    elevation: elevation ?? this.elevation,
    type: type ?? this.type,
  );

  @override
  FaktTheme lerp(covariant FaktTheme? other, double t) {
    if (other == null) return this;
    return FaktTheme(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surfaceLow: Color.lerp(surfaceLow, other.surfaceLow, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      surfaceTop: Color.lerp(surfaceTop, other.surfaceTop, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSoft: Color.lerp(textSoft, other.textSoft, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      muted2: Color.lerp(muted2, other.muted2, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      info: Color.lerp(info, other.info, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      premium: Color.lerp(premium, other.premium, t)!,
      onPremium: Color.lerp(onPremium, other.onPremium, t)!,
      space: other.space,
      radii: other.radii,
      motion: other.motion,
      elevation: other.elevation,
      type: other.type,
    );
  }
}

extension FaktThemeContext on BuildContext {
  FaktTheme get faktTheme =>
      Theme.of(this).extension<FaktTheme>() ?? FaktTheme.light;
}

abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double pill = 999;
}

abstract final class AppSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;
  static const double huge = 96;
}

abstract final class AppMotion {
  static const instant = Duration(milliseconds: 100);
  static const fast = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 350);
  static const entrance = Duration(milliseconds: 500);
  static const Curve enter = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutQuart;
  static const Curve exit = Curves.easeInCubic;
}

abstract final class AppShadows {
  static List<BoxShadow> get soft => [
    BoxShadow(
      color: const Color(0xFF000000).withValues(alpha: .08),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
  static List<BoxShadow> get subtle => [
    BoxShadow(
      color: const Color(0xFF000000).withValues(alpha: .05),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
  static List<BoxShadow> get card => subtle;

  static List<BoxShadow> glow(Color color, {double strength = .15}) => [
    BoxShadow(
      color: color.withValues(alpha: strength),
      blurRadius: 16,
      spreadRadius: -2,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> float(Color color) => soft;
}

const double kRadius = AppRadius.md;

ThemeData buildAppTheme() => _buildTheme(Brightness.light);
ThemeData buildDarkAppTheme() => _buildTheme(Brightness.dark);
ThemeData buildLightAppTheme() => _buildTheme(Brightness.light);

ThemeData _buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ref = dark ? FaktTheme.dark : FaktTheme.light;
  final canvas = ref.canvas;
  final surfaceLow = ref.surfaceLow;
  final surface = ref.surface;
  final surfaceHigh = ref.surfaceHigh;
  final surfaceTop = ref.surfaceTop;
  final text = ref.text;
  final textSoft = ref.textSoft;
  final muted = ref.muted;
  final muted2 = ref.muted2;
  final border = ref.border;
  final borderStrong = ref.borderStrong;
  final primary = ref.primary;
  final onPrimary = ref.onPrimary;
  final highlight = dark
      ? Colors.white.withValues(alpha: .06)
      : const Color(0xFF000000).withValues(alpha: .04);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.emerald,
        brightness: brightness,
      ).copyWith(
        primary: primary,
        onPrimary: onPrimary,
        secondary: ref.premium,
        onSecondary: ref.onPremium,
        tertiary: ref.premium,
        onTertiary: ref.onPremium,
        error: ref.danger,
        onError: dark ? AppColors.black : AppColors.white,
        surface: surface,
        onSurface: text,
        onSurfaceVariant: textSoft,
        surfaceContainerLowest: canvas,
        surfaceContainerLow: surfaceLow,
        surfaceContainer: surface,
        surfaceContainerHigh: surfaceHigh,
        surfaceContainerHighest: surfaceTop,
        outline: borderStrong,
        outlineVariant: border,
      );

  final textTheme = _buildTextTheme(
    text: text,
    textSoft: textSoft,
    muted: muted,
    muted2: muted2,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [ref],
    scaffoldBackgroundColor: canvas,
    canvasColor: canvas,
    splashColor: primary.withValues(alpha: .08),
    highlightColor: highlight,
    hoverColor: primary.withValues(alpha: .06),
    focusColor: primary.withValues(alpha: .12),
    textTheme: textTheme,
    iconTheme: IconThemeData(color: textSoft, size: 20),
    primaryIconTheme: IconThemeData(color: onPrimary, size: 20),
    appBarTheme: AppBarThemeData(
      backgroundColor: canvas,
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 16,
      toolbarHeight: 64,
      titleTextStyle: TextStyle(
        color: text,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -.2,
      ),
      iconTheme: IconThemeData(color: text, size: 20),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        disabledBackgroundColor: surfaceTop,
        disabledForegroundColor: muted,
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: text,
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(color: border, width: 1.5),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(40, 40),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: textSoft,
        minimumSize: const Size(40, 40),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: surface,
      hintStyle: TextStyle(color: muted, fontSize: 15),
      labelStyle: TextStyle(color: muted, fontSize: 14),
      floatingLabelStyle: TextStyle(
        color: primary,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: border, width: 1.5),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: muted,
      textColor: text,
      subtitleTextStyle: TextStyle(color: muted, fontSize: 14, height: 1.4),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      minVerticalPadding: 8,
      dense: false,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? onPrimary : surface,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? primary : surfaceTop,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: surfaceTop,
      circularTrackColor: surfaceTop,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surfaceHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: border, width: 1.5),
      ),
      titleTextStyle: textTheme.titleLarge,
      contentTextStyle: textTheme.bodyMedium,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surfaceHigh,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: borderStrong,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? text : surfaceHigh,
      contentTextStyle: TextStyle(
        color: dark ? canvas : text,
        fontSize: 14,
        height: 1.4,
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surfaceHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: border, width: 1.5),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: surfaceHigh,
      dialBackgroundColor: surfaceLow,
      hourMinuteColor: surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
  );
}

TextTheme _buildTextTheme({
  required Color text,
  required Color textSoft,
  required Color muted,
  required Color muted2,
}) {
  return TextTheme(
    displayLarge: TextStyle(
      color: text,
      fontSize: 56,
      height: 1.0,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.5,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    displayMedium: TextStyle(
      color: text,
      fontSize: 44,
      height: 1.05,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    displaySmall: TextStyle(
      color: text,
      fontSize: 36,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: -.8,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    headlineMedium: TextStyle(
      color: text,
      fontSize: 24,
      height: 1.15,
      fontWeight: FontWeight.w600,
      letterSpacing: -.4,
    ),
    headlineSmall: TextStyle(
      color: text,
      fontSize: 20,
      height: 1.2,
      fontWeight: FontWeight.w600,
      letterSpacing: -.2,
    ),
    titleLarge: TextStyle(
      color: text,
      fontSize: 18,
      height: 1.25,
      fontWeight: FontWeight.w600,
      letterSpacing: -.1,
    ),
    titleMedium: TextStyle(
      color: text,
      fontSize: 16,
      height: 1.3,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: TextStyle(
      color: textSoft,
      fontSize: 15,
      height: 1.3,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(color: textSoft, fontSize: 16, height: 1.5),
    bodyMedium: TextStyle(color: textSoft, fontSize: 15, height: 1.5),
    bodySmall: TextStyle(color: muted, fontSize: 14, height: 1.4),
    labelLarge: TextStyle(
      color: text,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    labelMedium: TextStyle(
      color: muted,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: .3,
    ),
    labelSmall: TextStyle(
      color: muted2,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
    ),
  );
}
