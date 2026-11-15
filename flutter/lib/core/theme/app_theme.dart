import 'package:flutter/material.dart';
import 'tokens.dart';
export 'tokens.dart';
import 'package:google_fonts/google_fonts.dart';

/// Fakt — design system v4 « Grand livre » (refonte visuelle du 2026-09-22).
///
/// Direction : un grand livre financier contemporain. Papier clair, encre
/// profonde, un seul vert de signature, un bronze strictement réservé à
/// Premium. Les montants sont écrits en Fraunces (display éditorial), l'UI en
/// Inter. Aucune couleur hors du périmètre sémantique.
///
/// Contraste : toutes les paires texte/fond atteignent au moins 4.5:1 (WCAG AA)
/// — le vert de marque clair a été assombri par rapport à `#10B981` qui
/// plafonnait à 2.56:1 sur blanc (dette relevée dans `UI_GUIDELINES.md`).
abstract final class AppColors {
  // ── Neutres ─────────────────────────────────────────────────────────
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);

  // ── Alias de marque ─────────────────────────────────────────────────
  /// Vert de signature en mode clair (5.3:1 sur blanc).
  static const accent = Color(0xFF0B7A56);
  static const accentDeep = Color(0xFF075C41);
  static const accentSoft = Color(0xFFE3F3EC);
  static const canvas = Color(0xFFF7F9F8);
  static const muted = Color(0xFF5B6A64);

  /// Bronze Premium — jamais employé hors monétisation.
  static const premium = Color(0xFF8A6A2F);
  static const premiumDeep = Color(0xFF6B5123);
  static const onPremium = Color(0xFFFFFFFF);

  // ── Sémantique ──────────────────────────────────────────────────────
  static const success = Color(0xFF0B7A56);
  static const warning = Color(0xFFA15C05);
  static const danger = Color(0xFFB42318);
  static const info = Color(0xFF1B6FA8);
}

/// Dégradés canoniques — réservés aux surfaces d'action (bouton Scan, hero).
/// Jamais derrière un chiffre.
abstract final class AppGradients {
  /// Voile d'économie : très discret, du vert vers le papier.
  static LinearGradient economy(FaktTheme t) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      t.primary.withValues(alpha: t.isDark ? .18 : .10),
      t.primary.withValues(alpha: t.isDark ? .04 : .02),
      t.canvas.withValues(alpha: 0),
    ],
    stops: const [0, .58, 1],
  );

  /// Action principale (bouton Scan, CTA hero).
  static LinearGradient action(FaktTheme t) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [t.primary, Color.lerp(t.primary, t.isDark ? Colors.black : t.primary, .18)!],
  );

  /// Premium : bronze feutré.
  static LinearGradient premium(FaktTheme t) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      t.premium.withValues(alpha: t.isDark ? .22 : .14),
      t.premium.withValues(alpha: .04),
    ],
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
  final FaktSpacing space;
  final FaktRadii radii;
  final FaktMotion motion;
  final FaktElevation elevation;
  @override
  final FaktTypeScale type;

  /// Robustesse : on se fie à la luminance du canvas plutôt qu'à
  /// `Theme.brightness`, qui peut diverger d'un `ThemeExtension`.
  bool get isDark => canvas.computeLuminance() < .35;

  /// Mode sombre — encre verte profonde, accents lumineux.
  static const dark = FaktTheme(
    canvas: Color(0xFF06110D),
    surfaceLow: Color(0xFF0B1B16),
    surface: Color(0xFF10241D),
    surfaceHigh: Color(0xFF16302A),
    surfaceTop: Color(0xFF1E3C33),
    border: Color(0xFF23443A),
    borderStrong: Color(0xFF34584B),
    text: Color(0xFFE9F3EE),
    textSoft: Color(0xFFC0D2C9),
    muted: Color(0xFF93A79E),
    muted2: Color(0xFF7C8F86),
    primary: Color(0xFF34D399),
    onPrimary: Color(0xFF05211A),
    success: Color(0xFF34D399),
    info: Color(0xFF6BB6E8),
    warning: Color(0xFFE5A93C),
    danger: Color(0xFFF27262),
    premium: Color(0xFFE3BE6E),
    onPremium: Color(0xFF251B08),
  );

  /// Mode clair — papier vert très pâle, blocs blancs imprimés.
  static const light = FaktTheme(
    canvas: Color(0xFFF7F9F8),
    surfaceLow: Color(0xFFF1F5F3),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFEAF0ED),
    surfaceTop: Color(0xFFDDE6E1),
    border: Color(0xFFD8E1DC),
    borderStrong: Color(0xFFBFCCC6),
    text: Color(0xFF0C1714),
    textSoft: Color(0xFF3C4B45),
    muted: Color(0xFF5B6A64),
    muted2: Color(0xFF6E7D77),
    primary: Color(0xFF0B7A56),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF0B7A56),
    info: Color(0xFF1B6FA8),
    warning: Color(0xFFA15C05),
    danger: Color(0xFFB42318),
    premium: Color(0xFF8A6A2F),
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

  /// Vrai si l'utilisateur a demandé à réduire les animations (accessibilité).
  bool get faktReduceMotion =>
      MediaQuery.maybeOf(this)?.disableAnimations ?? false;

  /// Monospace du bordereau : montants, références, micro-libellés.
  /// C'est la seconde écriture de la marque — sans elle, l'app redevient
  /// un dashboard générique.
  TextStyle mono({
    double size = 12,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double letterSpacing = .04,
    double height = 1.25,
    bool caps = false,
  }) {
    final t = faktTheme;
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color ?? t.text,
      letterSpacing: caps ? .14 : letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Serif éditorial : titres de document et chiffre monumental.
  TextStyle serif({
    double size = 27,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double letterSpacing = -.02,
    double? height,
    bool italic = false,
  }) {
    final t = faktTheme;
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      color: color ?? t.text,
      letterSpacing: letterSpacing * size,
      height: height,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    );
  }
}

abstract final class AppRadius {
  static const double xs = 2;
  static const double sm = 3;
  static const double md = 4;
  static const double lg = 6;
  static const double xl = 8;
  static const double xxl = 10;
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

/// Durées canoniques. Toute animation de l'app passe par l'une d'elles.
abstract final class AppMotion {
  static const instant = Duration(milliseconds: 90);
  static const fast = Duration(milliseconds: 160);
  static const standard = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 380);
  static const entrance = Duration(milliseconds: 520);
  static const enter = Curves.easeOutCubic;
  static const emphasized = Cubic(0.2, 0, 0, 1);
  static const exit = Curves.easeInCubic;
}

abstract final class AppShadows {
  static List<BoxShadow> get soft => [
    BoxShadow(
      color: AppColors.black.withValues(alpha: .05),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];

  static List<BoxShadow> get subtle => [
    BoxShadow(
      color: AppColors.black.withValues(alpha: .04),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get card => subtle;

  /// Ombre « contact » : un liseré sombre très fin qui ancre la surface.
  static List<BoxShadow> layered(FaktTheme t) => [
    BoxShadow(
      color: AppColors.black.withValues(alpha: t.isDark ? .34 : .05),
      blurRadius: t.isDark ? 24 : 18,
      offset: Offset(0, t.isDark ? 10 : 8),
    ),
  ];
}

const double kRadius = AppRadius.lg;

ThemeData buildAppTheme() => _buildTheme(Brightness.light);
ThemeData buildDarkAppTheme() => _buildTheme(Brightness.dark);

ThemeData _buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ref = dark ? FaktTheme.dark : FaktTheme.light;
  final primary = ref.primary;
  final onPrimary = ref.onPrimary;
  final text = ref.text;
  final textSoft = ref.textSoft;
  final muted = ref.muted;
  final muted2 = ref.muted2;
  final surface = ref.surface;
  final surfaceLow = ref.surfaceLow;
  final surfaceHigh = ref.surfaceHigh;
  final surfaceTop = ref.surfaceTop;
  final border = ref.border;
  final borderStrong = ref.borderStrong;
  final highlight = dark
      ? Colors.white.withValues(alpha: .05)
      : ref.text.withValues(alpha: .04);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
      ).copyWith(
        primary: primary,
        onPrimary: onPrimary,
        secondary: ref.premium,
        onSecondary: ref.onPremium,
        tertiary: ref.premium,
        onTertiary: ref.onPremium,
        error: ref.danger,
        onError: AppColors.white,
        surface: surface,
        onSurface: text,
        onSurfaceVariant: textSoft,
        surfaceContainerLowest: ref.canvas,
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

  RoundedRectangleBorder rounded(double r, [BorderSide? side]) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r),
        side: side ?? BorderSide.none,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [ref],
    scaffoldBackgroundColor: ref.canvas,
    canvasColor: ref.canvas,
    splashColor: primary.withValues(alpha: .08),
    highlightColor: highlight,
    hoverColor: primary.withValues(alpha: .06),
    focusColor: primary.withValues(alpha: .12),
    textTheme: textTheme,
    iconTheme: IconThemeData(color: textSoft, size: 20),
    primaryIconTheme: IconThemeData(color: onPrimary, size: 20),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: ref.canvas,
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      toolbarHeight: 56,
      titleTextStyle: TextStyle(
        color: text,
        fontSize: 17,
        fontWeight: FontWeight.w700,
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
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: -.1,
        ),
        shape: rounded(AppRadius.md),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: text,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(color: borderStrong, width: 1),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        shape: rounded(AppRadius.md),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        shape: rounded(AppRadius.sm),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: textSoft,
        minimumSize: const Size(44, 44),
        shape: rounded(AppRadius.sm),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: surfaceLow,
      hintStyle: TextStyle(color: muted2, fontSize: 14),
      labelStyle: TextStyle(color: muted, fontSize: 14),
      floatingLabelStyle: TextStyle(
        color: primary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      isDense: true,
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
        borderSide: BorderSide(color: ref.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: ref.danger, width: 1.5),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: border.withValues(alpha: .8),
      thickness: 1,
      space: 1,
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: rounded(AppRadius.lg, BorderSide(color: border)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: muted,
      textColor: text,
      subtitleTextStyle: TextStyle(color: muted, fontSize: 13, height: 1.35),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      minVerticalPadding: 8,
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
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: rounded(AppRadius.xl, BorderSide(color: border)),
      titleTextStyle: textTheme.titleLarge,
      contentTextStyle: textTheme.bodyMedium,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: borderStrong,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? surfaceHigh : ref.text,
      contentTextStyle: TextStyle(
        color: dark ? text : AppColors.white,
        fontSize: 14,
        height: 1.35,
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      shape: rounded(AppRadius.md),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shape: rounded(AppRadius.md, BorderSide(color: border)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceLow,
      selectedColor: primary.withValues(alpha: .14),
      side: BorderSide(color: border),
      labelStyle: TextStyle(color: textSoft, fontSize: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: surface,
      dialBackgroundColor: surfaceLow,
      hourMinuteColor: surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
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
  final fraunces = GoogleFonts.frauncesTextTheme();
  return TextTheme(
    displayLarge: fraunces.displayLarge?.copyWith(
      color: text,
      fontSize: 56,
      height: 1.0,
      fontWeight: FontWeight.w500,
      letterSpacing: -2,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    displayMedium: fraunces.displayMedium?.copyWith(
      color: text,
      fontSize: 40,
      height: 1.05,
      fontWeight: FontWeight.w500,
      letterSpacing: -1.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    displaySmall: fraunces.displaySmall?.copyWith(
      color: text,
      fontSize: 32,
      height: 1.1,
      fontWeight: FontWeight.w500,
      letterSpacing: -.8,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    headlineMedium: inter.headlineMedium?.copyWith(
      color: text,
      fontSize: 24,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -.5,
    ),
    headlineSmall: inter.headlineSmall?.copyWith(
      color: text,
      fontSize: 20,
      height: 1.25,
      fontWeight: FontWeight.w700,
      letterSpacing: -.3,
    ),
    titleLarge: inter.titleLarge?.copyWith(
      color: text,
      fontSize: 18,
      height: 1.3,
      fontWeight: FontWeight.w700,
      letterSpacing: -.2,
    ),
    titleMedium: inter.titleMedium?.copyWith(
      color: text,
      fontSize: 15,
      height: 1.35,
      fontWeight: FontWeight.w700,
    ),
    titleSmall: inter.titleSmall?.copyWith(
      color: textSoft,
      fontSize: 14,
      height: 1.35,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: inter.bodyLarge?.copyWith(
      color: textSoft,
      fontSize: 16,
      height: 1.5,
    ),
    bodyMedium: inter.bodyMedium?.copyWith(
      color: textSoft,
      fontSize: 14.5,
      height: 1.45,
    ),
    bodySmall: inter.bodySmall?.copyWith(
      color: muted,
      fontSize: 13,
      height: 1.4,
    ),
    labelLarge: inter.labelLarge?.copyWith(
      color: text,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
    labelMedium: inter.labelMedium?.copyWith(
      color: muted,
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      letterSpacing: .4,
    ),
    labelSmall: inter.labelSmall?.copyWith(
      color: muted2,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: .6,
    ),
  );
}
