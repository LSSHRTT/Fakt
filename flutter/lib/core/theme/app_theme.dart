import 'package:flutter/material.dart';

import 'tokens.dart';

export 'tokens.dart';
import 'package:google_fonts/google_fonts.dart';

/// Fakt — design system "vert vibrant / conversion".
/// Base ardoise neutre (presque sans teinte) : l'émeraude et l'or ne parlent
/// que pour l'action et la valeur — plus tout n'est vert, plus le vert compte.
/// MaterialApp propose une vraie palette claire et sombre cohérente ;
/// `AppColors` reste la source de vérité des valeurs historiques.
abstract final class AppColors {
  // Fond : encre neutre avec un sous-ton vert à peine perceptible, jamais
  // noir pur. La teinte de marque vit dans les accents, pas dans le décor.
  static const canvas = Color(0xFF0B0E10);
  static const bg = canvas;
  static const canvasSoft = Color(0xFF0F1316);
  static const surfaceLow = Color(0xFF12171A);
  static const surface = Color(0xFF161C20);
  static const surfaceHigh = Color(0xFF1D2429);
  static const surfaceTop = Color(0xFF262F36);

  // Émeraude vibrante (signature conversion), variantes hover/anciennes réf.
  static const accent = Color(0xFF10B981);
  static const accentMuted = Color(0xFF0E9F6E);
  static const accent2 = Color(0xFF34D399);
  static const accentSoft = Color(0x3310B981);

  // Or (premium).
  static const premium = Color(0xFFF5C842);
  static const premiumDeep = Color(0xFFD97706);

  static const success = accentMuted;
  static const info = Color(0xFF38BDF8);
  static const warning = Color(0xFFFBBF24);
  static const danger = Color(0xFFF87171);

  static const text = Color(0xFFECFDF5);
  static const textSoft = Color(0xFFC6E6D3);
  static const muted = Color(0xFF8FBFA6);
  static const muted2 = Color(0xFF5E8873);
  static const border = Color(0xFF232C32);
  static const borderStrong = Color(0xFF37434C);
  static const borderSoft = Color(0xFF1A2227);
  static const onAccent = Color(0xFF03150D);
  static const onPremium = Color(0xFF231905);

  static const brandGradient = LinearGradient(
    colors: [accent2, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const premiumGradient = LinearGradient(
    colors: [Color(0xFFFFE08A), premium, premiumDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const ambientGradient = LinearGradient(
    colors: [canvas, canvasSoft],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const hairlineMint = Color(0xFF34D399);
  // Aurore radiale émeraude — sert d'ambiance sur les écrans principaux.
  static const aurora = RadialGradient(
    center: Alignment(0, -0.6),
    radius: 1.1,
    colors: [Color(0x3310B981), Color(0x00000000)],
  );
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

  /// Tokens structurels — accessibles via `context.faktTheme.space.md`, etc.
  final FaktSpacing space;
  final FaktRadii radii;
  final FaktMotion motion;
  final FaktElevation elevation;
  @override
  final FaktTypeScale type;

  /// Mode sombre — ardoise neutre + émeraude de sens.
  /// Le fond est volontairement presque neutre : l'émeraude (économies,
  /// actions) et l'or (Premium) gardent toute leur portée.
  static const dark = FaktTheme(
    canvas: Color(0xFF0B0E10),
    surfaceLow: Color(0xFF12171A),
    surface: Color(0xFF161C20),
    surfaceHigh: Color(0xFF1D2429),
    surfaceTop: Color(0xFF262F36),
    border: Color(0xFF232C32),
    borderStrong: Color(0xFF37434C),
    text: Color(0xFFECFDF5),
    textSoft: Color(0xFFC6E0D8),
    muted: Color(0xFF91A29D),
    muted2: Color(0xFF63716D),
    primary: Color(0xFF10B981),
    onPrimary: Color(0xFF03150D),
    success: Color(0xFF34D399),
    info: Color(0xFF38BDF8),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    premium: Color(0xFFEABF52),
    onPremium: Color(0xFF231905),
  );

  /// Mode clair — papier menthe / émeraude vibrante / or.
  static const light = FaktTheme(
    canvas: Color(0xFFF4FBF6),
    surfaceLow: Color(0xFFE9F5ED),
    surface: Color(0xFFFBFDFB),
    surfaceHigh: Color(0xFFFFFFFF),
    surfaceTop: Color(0xFFEFF7F1),
    border: Color(0xFFD9E9DD),
    borderStrong: Color(0xFFC4DCCE),
    text: Color(0xFF0B1F16),
    textSoft: Color(0xFF33523F),
    muted: Color(0xFF4C6B58),
    muted2: Color(0xFF7C9486),
    primary: Color(0xFF0E9F6E),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF10B981),
    info: Color(0xFF0284C7),
    warning: Color(0xFFB45309),
    danger: Color(0xFFDC2626),
    premium: Color(0xFFB5894A),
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
      Theme.of(this).extension<FaktTheme>() ?? FaktTheme.dark;
}

abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 22;
  static const double xxl = 28;
  static const double pill = 999;
}

abstract final class AppSpace {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;
}

abstract final class AppMotion {
  static const instant = Duration(milliseconds: 90);
  static const fast = Duration(milliseconds: 160);
  static const standard = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 480);
  static const entrance = Duration(milliseconds: 640);
  static const Curve enter = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutQuart;
  static const Curve exit = Curves.easeInCubic;
}

abstract final class AppShadows {
  // Profondeur par glow (les surfaces sombres n'aiment pas les ombres noires
  // marquées). Les ombres servent uniquement aux éléments flottants : toasts,
  // bottom-sheet, modales transitoires.
  static List<BoxShadow> get soft => [
    BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 24, offset: const Offset(0, 12)),
  ];
  static List<BoxShadow> get subtle => [
    BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 14, offset: const Offset(0, 6)),
  ];
  static List<BoxShadow> get card => subtle;

  /// Halo coloré pour boutons / chiffres clés.
  static List<BoxShadow> glow(Color color, {double strength = .45}) => [
    BoxShadow(color: color.withValues(alpha: strength), blurRadius: 22, spreadRadius: -2, offset: const Offset(0, 4)),
    BoxShadow(color: color.withValues(alpha: strength * .5), blurRadius: 44, spreadRadius: 4, offset: const Offset(0, 0)),
  ];

  static List<BoxShadow> float(Color color) => soft;
}

const double kRadius = AppRadius.lg;

/// Theme par défaut : clair (MaterialApp `theme:`), le sombre passe par
/// `buildDarkAppTheme()`.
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
      : Colors.white.withValues(alpha: .5);

  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: brightness,
  ).copyWith(
    primary: primary,
    onPrimary: onPrimary,
    // accent2 (dark) / accentMuted (light) : famille émeraude, cohérent
    // avec la nouvelle palette vibrant green.
    secondary: dark ? AppColors.accent2 : AppColors.accentMuted,
    onSecondary: onPrimary,
    tertiary: ref.premium,
    onTertiary: ref.onPremium,
    error: ref.danger,
    onError: Colors.white,
    surface: surface,
    onSurface: text,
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
    splashColor: primary.withValues(alpha: .10),
    highlightColor: highlight,
    hoverColor: primary.withValues(alpha: .08),
    focusColor: primary.withValues(alpha: .15),
    textTheme: textTheme,
    iconTheme: IconThemeData(color: textSoft, size: 22),
    primaryIconTheme: IconThemeData(color: onPrimary, size: 22),
    appBarTheme: AppBarThemeData(
      backgroundColor: Colors.transparent,
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      toolbarHeight: 64,
      titleTextStyle: TextStyle(
        color: text,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -.15,
      ),
      iconTheme: IconThemeData(color: text, size: 22),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        disabledBackgroundColor: surfaceTop,
        disabledForegroundColor: muted,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          letterSpacing: -.1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: text,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(color: borderStrong, width: 1),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: textSoft,
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: surface,
      hintStyle: TextStyle(color: muted, fontSize: 14.5),
      labelStyle: TextStyle(color: muted, fontSize: 14),
      floatingLabelStyle: TextStyle(
        color: primary,
        fontWeight: FontWeight.w800,
        fontSize: 13,
      ),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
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
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: border),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: muted,
      textColor: text,
      subtitleTextStyle: TextStyle(color: muted, fontSize: 13, height: 1.4),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      minVerticalPadding: 8,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? onPrimary : surface,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? primary : surfaceTop,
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
        borderRadius: BorderRadius.circular(AppRadius.xl),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? text : surfaceHigh,
      contentTextStyle: TextStyle(
        color: dark ? canvas : text,
        fontSize: 13.5,
        height: 1.4,
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.all(14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surfaceHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 24,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: border),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: surfaceHigh,
      dialBackgroundColor: surfaceLow,
      hourMinuteColor: surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    ),
  );
}

// Design system premium v2 : Fraunces pour les display/headline/titleLarge
// (chiffres éditoriaux), Inter pour le reste (UI grotesk moderne).
TextTheme _buildTextTheme({
  required Color text,
  required Color textSoft,
  required Color muted,
  required Color muted2,
}) {
  final inter = GoogleFonts.interTextTheme();
  return TextTheme(
    // Display : serif éditiorial monumental (chiffres, dates).
    displayLarge: GoogleFonts.fraunces(
      color: text,
      fontSize: 124,
      height: 0.9,
      fontWeight: FontWeight.w500,
      letterSpacing: -2.5,
    ),
    displayMedium: GoogleFonts.fraunces(
      color: text,
      fontSize: 88,
      height: 0.95,
      fontWeight: FontWeight.w500,
      letterSpacing: -1.8,
    ),
    displaySmall: GoogleFonts.fraunces(
      color: text,
      fontSize: 56,
      height: 1.0,
      fontWeight: FontWeight.w500,
      letterSpacing: -1.2,
    ),
    headlineMedium: GoogleFonts.fraunces(
      color: text,
      fontSize: 32,
      height: 1.1,
      fontWeight: FontWeight.w500,
      letterSpacing: -.6,
    ),
    headlineSmall: GoogleFonts.fraunces(
      color: text,
      fontSize: 22,
      height: 1.2,
      fontWeight: FontWeight.w500,
      letterSpacing: -.3,
    ),
    titleLarge: GoogleFonts.fraunces(
      color: text,
      fontSize: 19,
      height: 1.25,
      fontWeight: FontWeight.w500,
      letterSpacing: -.2,
    ),
    // UI : Inter grotesk pour le reste.
    titleMedium: inter.titleMedium?.copyWith(
      color: text,
      fontSize: 15,
      height: 1.32,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: inter.titleSmall?.copyWith(
      color: textSoft,
      fontSize: 13.5,
      height: 1.32,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: inter.bodyLarge?.copyWith(
      color: textSoft,
      fontSize: 15.5,
      height: 1.55,
    ),
    bodyMedium: inter.bodyMedium?.copyWith(
      color: textSoft,
      fontSize: 14,
      height: 1.5,
    ),
    bodySmall: inter.bodySmall?.copyWith(
      color: muted,
      fontSize: 12.5,
      height: 1.45,
    ),
    labelLarge: inter.labelLarge?.copyWith(
      color: text,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
    ),
    labelMedium: inter.labelMedium?.copyWith(
      color: muted,
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      letterSpacing: .8,
    ),
    labelSmall: inter.labelSmall?.copyWith(
      color: muted2,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
    ),
  );
}
