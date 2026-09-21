import 'package:flutter/material.dart';
import 'tokens.dart';
export 'tokens.dart';
import 'package:google_fonts/google_fonts.dart';

/// Fakt — design system v3 (refonte complète blanc/vert moderne).
///
/// Identité : fintech moderne et épurée. Deux modes cohérents :
/// - Clair : blanc pur #FFFFFF, surfaces #F9FAFB, texte #111827,
///   accent vert émeraude #10B981, premium violet #8B5CF6.
/// - Sombre : noir profond #0F172A, surfaces éclaircies, accents lumineux.
///
/// Principes : minimalisme, ombres subtiles, rayons généreux 8-24,
/// typographie Inter, chiffres tabulaires pour données financières.
abstract final class AppColors {
  // ── Palette claire ──────────────────────────────────────────────────
  static const white = Color(0xFFFFFFFF);
  static const gray50 = Color(0xFFF9FAFB);
  static const gray100 = Color(0xFFF3F4F6);
  static const gray200 = Color(0xFFE5E7EB);
  static const gray300 = Color(0xFFD1D5DB);
  static const gray400 = Color(0xFF9CA3AF);
  static const gray500 = Color(0xFF6B7280);
  static const gray600 = Color(0xFF4B5563);
  static const gray700 = Color(0xFF374151);
  static const gray800 = Color(0xFF1F2937);
  static const gray900 = Color(0xFF111827);

  // ── Vert émeraude (principal) ───────────────────────────────────────
  static const emerald50 = Color(0xFFECFDF5);
  static const emerald100 = Color(0xFFD1FAE5);
  static const emerald200 = Color(0xFFA7F3D0);
  static const emerald300 = Color(0xFF6EE7B7);
  static const emerald400 = Color(0xFF34D399);
  static const emerald500 = Color(0xFF10B981);
  static const emerald600 = Color(0xFF059669);
  static const emerald700 = Color(0xFF047857);
  static const emerald800 = Color(0xFF065F46);
  static const emerald900 = Color(0xFF064E3B);

  // ── Violet premium ──────────────────────────────────────────────────
  static const violet50 = Color(0xFFF5F3FF);
  static const violet100 = Color(0xFFEDE9FE);
  static const violet500 = Color(0xFF8B5CF6);
  static const violet600 = Color(0xFF7C3AED);
  static const violet700 = Color(0xFF6D28D9);

  // ── Sémantique ──────────────────────────────────────────────────────
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const info = Color(0xFF3B82F6);

  // ── Palette sombre ──────────────────────────────────────────────────
  static const slate900 = Color(0xFF0F172A);
  static const slate800 = Color(0xFF1E293B);
  static const slate700 = Color(0xFF334155);
  static const slate600 = Color(0xFF475569);
  static const slate500 = Color(0xFF64748B);
  static const slate400 = Color(0xFF94A3B8);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate100 = Color(0xFFF1F5F9);
  static const slate50 = Color(0xFFF8FAFC);

  // ── Alias de compatibilité ──────────────────────────────────────────
  static const canvas = white;
  static const accent = emerald500;
  static const accentDeep = emerald700;
  static const accentSoft = emerald50;
  static const premium = violet500;
  static const premiumDeep = violet700;
  static const onPremium = white;
  static const muted = gray500;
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

  /// Mode sombre — slate profond + accents lumineux.
  static const dark = FaktTheme(
    canvas: Color(0xFF0F172A),
    surfaceLow: Color(0xFF1E293B),
    surface: Color(0xFF334155),
    surfaceHigh: Color(0xFF475569),
    surfaceTop: Color(0xFF64748B),
    border: Color(0xFF475569),
    borderStrong: Color(0xFF64748B),
    text: Color(0xFFF8FAFC),
    textSoft: Color(0xFFE2E8F0),
    muted: Color(0xFF94A3B8),
    muted2: Color(0xFF64748B),
    primary: Color(0xFF10B981),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF10B981),
    info: Color(0xFF3B82F6),
    warning: Color(0xFFF59E0B),
    danger: Color(0xFFEF4444),
    premium: Color(0xFF8B5CF6),
    onPremium: Color(0xFFFFFFFF),
  );

  /// Mode clair — blanc pur, gris neutres, vert émeraude.
  static const light = FaktTheme(
    canvas: Color(0xFFFFFFFF),
    surfaceLow: Color(0xFFF9FAFB),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFF3F4F6),
    surfaceTop: Color(0xFFE5E7EB),
    border: Color(0xFFE5E7EB),
    borderStrong: Color(0xFFD1D5DB),
    text: Color(0xFF111827),
    textSoft: Color(0xFF4B5563),
    muted: Color(0xFF6B7280),
    muted2: Color(0xFF9CA3AF),
    primary: Color(0xFF10B981),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF10B981),
    info: Color(0xFF3B82F6),
    warning: Color(0xFFF59E0B),
    danger: Color(0xFFEF4444),
    premium: Color(0xFF8B5CF6),
    onPremium: Color(0xFFFFFFFF),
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
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;
}

abstract final class AppMotion {
  static const instant = Duration(milliseconds: 100);
  static const fast = Duration(milliseconds: 200);
  static const standard = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 400);
  static const entrance = Duration(milliseconds: 500);
  static const Curve enter = Curves.easeOut;
  static const Curve emphasized = Curves.easeOutCubic;
  static const Curve exit = Curves.easeIn;
}

abstract final class AppShadows {
  static List<BoxShadow> get soft => [
    BoxShadow(
      color: const Color(0xFF000000).withValues(alpha: .05),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
  static List<BoxShadow> get subtle => [
    BoxShadow(
      color: const Color(0xFF000000).withValues(alpha: .03),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
  static List<BoxShadow> get card => subtle;
  static List<BoxShadow> glow(Color color, {double strength = .15}) => [
    BoxShadow(
      color: color.withValues(alpha: strength),
      blurRadius: 16,
      spreadRadius: -4,
      offset: const Offset(0, 4),
    ),
  ];
  static List<BoxShadow> float(Color color) => soft;
}

const double kRadius = AppRadius.lg;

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
      ? Colors.white.withValues(alpha: .04)
      : const Color(0xFF111827).withValues(alpha: .04);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        brightness: brightness,
      ).copyWith(
        primary: primary,
        onPrimary: onPrimary,
        secondary: ref.premium,
        onSecondary: ref.onPremium,
        tertiary: ref.premium,
        onTertiary: ref.onPremium,
        error: ref.danger,
        onError: Color(0xFFFFFFFF),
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
      toolbarHeight: 56,
      titleTextStyle: TextStyle(
        color: text,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -.1,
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        side: BorderSide(color: borderStrong, width: 1),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(36, 36),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: textSoft,
        minimumSize: const Size(36, 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: surface,
      hintStyle: TextStyle(color: muted, fontSize: 14),
      labelStyle: TextStyle(color: muted, fontSize: 13),
      floatingLabelStyle: TextStyle(
        color: primary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: scheme.error, width: 1.4),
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
        side: BorderSide(color: border),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: muted,
      textColor: text,
      subtitleTextStyle: TextStyle(color: muted, fontSize: 12.5, height: 1.35),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
      minVerticalPadding: 6,
      dense: true,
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
        side: BorderSide(color: border),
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
        fontSize: 13,
        height: 1.35,
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.all(12),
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
        side: BorderSide(color: border),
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
  final inter = GoogleFonts.interTextTheme();
  return TextTheme(
    displayLarge: inter.displayLarge?.copyWith(
      color: text,
      fontSize: 56,
      height: 1.0,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.5,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    displayMedium: inter.displayMedium?.copyWith(
      color: text,
      fontSize: 40,
      height: 1.05,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.0,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    displaySmall: inter.displaySmall?.copyWith(
      color: text,
      fontSize: 32,
      height: 1.1,
      fontWeight: FontWeight.w800,
      letterSpacing: -.8,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    headlineMedium: inter.headlineMedium?.copyWith(
      color: text,
      fontSize: 24,
      height: 1.15,
      fontWeight: FontWeight.w700,
      letterSpacing: -.4,
    ),
    headlineSmall: inter.headlineSmall?.copyWith(
      color: text,
      fontSize: 20,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -.2,
    ),
    titleLarge: inter.titleLarge?.copyWith(
      color: text,
      fontSize: 16,
      height: 1.25,
      fontWeight: FontWeight.w700,
      letterSpacing: -.1,
    ),
    titleMedium: inter.titleMedium?.copyWith(
      color: text,
      fontSize: 14,
      height: 1.3,
      fontWeight: FontWeight.w700,
    ),
    titleSmall: inter.titleSmall?.copyWith(
      color: textSoft,
      fontSize: 13,
      height: 1.3,
      fontWeight: FontWeight.w700,
    ),
    bodyLarge: inter.bodyLarge?.copyWith(
      color: textSoft,
      fontSize: 15,
      height: 1.5,
    ),
    bodyMedium: inter.bodyMedium?.copyWith(
      color: textSoft,
      fontSize: 14,
      height: 1.45,
    ),
    bodySmall: inter.bodySmall?.copyWith(
      color: muted,
      fontSize: 12,
      height: 1.4,
    ),
    labelLarge: inter.labelLarge?.copyWith(
      color: text,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    ),
    labelMedium: inter.labelMedium?.copyWith(
      color: muted,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: .5,
    ),
    labelSmall: inter.labelSmall?.copyWith(
      color: muted2,
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: .8,
    ),
  );
}
