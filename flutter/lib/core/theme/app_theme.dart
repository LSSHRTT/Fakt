import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'tokens.dart';
export 'tokens.dart';
import 'package:google_fonts/google_fonts.dart';

/// Fakt — design system v6 « Nuit / Brume » (2026-09-22).
///
/// Deux directions, une seule structure. **Nuit** : fond encre, trois nappes
/// colorées floutées, surfaces en verre, accent menthe. **Brume** : fond papier
/// froid, surfaces pleines, accent émeraude profond. Même géométrie, même
/// typographie : seule la lumière change.
///
/// Une seule famille, **Manrope** (200 → 800). Le contraste ne vient pas d'un
/// changement de police mais de la graisse et de l'interlettrage négatif : le
/// chiffre monumental est en 200, les titres en 600, le corps en 400–500.
///
/// Sept teintes sémantiques — une teinte = une famille de données. L'accent
/// (menthe la nuit, émeraude le jour) est réservé à l'argent qui bouge et aux
/// actions ; le corail aux hausses, l'ambre à Premium et aux échéances.
abstract final class AppColors {
  // ── Neutres ─────────────────────────────────────────────────────────
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);

  // ── Alias de marque (direction Brume, valeurs lisibles sur blanc) ────
  static const accent = Color(0xFF0C7A5A);
  static const accentDeep = Color(0xFF08563F);
  static const accentSoft = Color(0xFFE1F1EA);
  static const canvas = Color(0xFFF4F7F4);
  static const muted = Color(0xFF7F918A);

  /// Ambre Premium — jamais employé hors monétisation.
  static const premium = Color(0xFFA9762A);
  static const premiumDeep = Color(0xFF7E5620);
  static const onPremium = Color(0xFFFFFFFF);

  // ── Sémantique ──────────────────────────────────────────────────────
  static const success = Color(0xFF0B7A57);
  static const warning = Color(0xFFA9762A);
  static const danger = Color(0xFFB4462F);
  static const info = Color(0xFF2A6E9E);

  // ── Sept teintes (direction Nuit, lumineuses) ────────────────────────
  static const mint = Color(0xFF3BE8A8);
  static const teal = Color(0xFF17B9A8);
  static const lime = Color(0xFFC2E86B);
  static const sky = Color(0xFF79C4F2);
  static const plum = Color(0xFFC6A8F0);
  static const amber = Color(0xFFF3C983);
  static const coral = Color(0xFFFF8B72);
}

/// Dégradés canoniques — réservés aux surfaces d'action (bouton Scan, tuile de
/// marque). Jamais derrière un chiffre.
abstract final class AppGradients {
  /// Voile d'économie : très discret, de l'accent vers le fond.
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

  /// Action principale : menthe → teal la nuit, émeraude → teal le jour.
  /// C'est le seul dégradé coloré de l'interface.
  static LinearGradient action(FaktTheme t) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [t.primary, Color.lerp(t.primary, t.teal, .55)!],
  );

  /// Marque : la tuile du lancement (identité, pas interface).
  static LinearGradient brand() => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8CF3CE), Color(0xFF22B98A), Color(0xFF12A08A)],
    stops: [0, .7, 1],
  );

  /// Premium : l'ambre, en deux temps.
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
    required this.mint,
    required this.teal,
    required this.lime,
    required this.sky,
    required this.plum,
    required this.amber,
    required this.coral,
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

  /// Les sept teintes de données. Une teinte = une famille de factures.
  final Color mint;
  final Color teal;
  final Color lime;
  final Color sky;
  final Color plum;
  final Color amber;
  final Color coral;

  final FaktSpacing space;
  final FaktRadii radii;
  final FaktMotion motion;
  final FaktElevation elevation;
  @override
  final FaktTypeScale type;

  /// Robustesse : on se fie à la luminance du canvas plutôt qu'à
  /// `Theme.brightness`, qui peut diverger d'un `ThemeExtension`.
  bool get isDark => canvas.computeLuminance() < .35;

  /// Les sept teintes dans l'ordre du spectre — pratique pour un donut ou une
  /// pastille de catégorie.
  List<Color> get hues => [mint, teal, lime, sky, plum, amber, coral];

  /// Fond de verre : la surface translucide des docks et des panneaux.
  Color get glass =>
      isDark ? surface.withValues(alpha: .72) : surface.withValues(alpha: .88);

  /// Direction **Nuit** (proposée par défaut).
  static const dark = FaktTheme(
    canvas: Color(0xFF060A09),
    surfaceLow: Color(0xFF08100E),
    surface: Color(0xFF0B1512),
    surfaceHigh: Color(0xFF101C18),
    surfaceTop: Color(0xFF16241F),
    border: Color(0x17FFFFFF),
    borderStrong: Color(0x26FFFFFF),
    text: Color(0xFFF3F8F5),
    textSoft: Color(0xFFAEC0B8),
    muted: Color(0xFF71847C),
    muted2: Color(0xFF5E7069),
    primary: Color(0xFF3BE8A8),
    onPrimary: Color(0xFF04140E),
    success: Color(0xFF3BE8A8),
    info: Color(0xFF79C4F2),
    warning: Color(0xFFF3C983),
    danger: Color(0xFFFF8B72),
    premium: Color(0xFFF3C983),
    onPremium: Color(0xFF1A1204),
    mint: Color(0xFF3BE8A8),
    teal: Color(0xFF17B9A8),
    lime: Color(0xFFC2E86B),
    sky: Color(0xFF79C4F2),
    plum: Color(0xFFC6A8F0),
    amber: Color(0xFFF3C983),
    coral: Color(0xFFFF8B72),
  );

  /// Direction **Brume**.
  static const light = FaktTheme(
    canvas: Color(0xFFF4F7F4),
    surfaceLow: Color(0xFFF1F5F2),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFEAF0EC),
    surfaceTop: Color(0xFFDDE5E1),
    border: Color(0xFFE1E8E4),
    borderStrong: Color(0xFFCFDAD4),
    text: Color(0xFF0A1410),
    textSoft: Color(0xFF4A5C55),
    muted: Color(0xFF7F918A),
    muted2: Color(0xFF93A39C),
    primary: Color(0xFF0C7A5A),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF0B7A57),
    info: Color(0xFF2A6E9E),
    warning: Color(0xFFA9762A),
    danger: Color(0xFFB4462F),
    premium: Color(0xFFA9762A),
    onPremium: Color(0xFFFFFFFF),
    mint: Color(0xFF0B7A57),
    teal: Color(0xFF0E8C7A),
    lime: Color(0xFF62803A),
    sky: Color(0xFF2A6E9E),
    plum: Color(0xFF6A4E9E),
    amber: Color(0xFFA9762A),
    coral: Color(0xFFB4462F),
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
    Color? mint,
    Color? teal,
    Color? lime,
    Color? sky,
    Color? plum,
    Color? amber,
    Color? coral,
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
    mint: mint ?? this.mint,
    teal: teal ?? this.teal,
    lime: lime ?? this.lime,
    sky: sky ?? this.sky,
    plum: plum ?? this.plum,
    amber: amber ?? this.amber,
    coral: coral ?? this.coral,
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
      mint: Color.lerp(mint, other.mint, t)!,
      teal: Color.lerp(teal, other.teal, t)!,
      lime: Color.lerp(lime, other.lime, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      plum: Color.lerp(plum, other.plum, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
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

  bool get faktIsDark => faktTheme.isDark;

  /// Voix « donnée » : chiffres tabulaires, graisses moyennes. C'est ce que
  /// portaient les montants et micro-libellés en monospace avant la v6 — le
  /// monospace a disparu, les chiffres tabulaires sont restés.
  TextStyle mono({
    double size = 12,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double letterSpacing = 0,
    double height = 1.25,
    bool caps = false,
  }) {
    final t = faktTheme;
    return GoogleFonts.manrope(
      fontSize: size,
      fontWeight: weight,
      color: color ?? t.text,
      letterSpacing: caps ? size * .09 : letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Voix « display » : la même famille, très légère, très serrée. Un seul
  /// élément par écran a le droit de s'écrire comme ça.
  TextStyle serif({
    double size = 27,
    FontWeight weight = FontWeight.w200,
    Color? color,
    double letterSpacing = -.04,
    double? height,
    bool italic = false,
  }) {
    final t = faktTheme;
    return GoogleFonts.manrope(
      fontSize: size,
      fontWeight: weight,
      color: color ?? t.text,
      letterSpacing: letterSpacing * size,
      height: height,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Titre de bloc : 600, interlettrage serré. Le ton de voix par défaut.
  TextStyle faktTitle({double size = 17, Color? color}) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: color ?? faktTheme.text,
    letterSpacing: size * -.025,
    height: 1.3,
  );

  /// Micro-libellé : petites capitales espacées, 600. Jamais un paragraphe.
  TextStyle faktLabel({double size = 10.5, Color? color}) => mono(
    size: size,
    weight: FontWeight.w600,
    caps: true,
    color: color ?? faktTheme.muted,
  );
}

/// Rayons v6. `xs` = une ligne, `md` = un bloc, `lg` = une carte,
/// `pill` = une action.
abstract final class AppRadius {
  static const double xs = 14;
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 26;
  static const double xl = 32;
  static const double xxl = 40;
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

  /// Le rouleau de chiffres : longue durée, arrivée très douce.
  static const reelDuration = Duration(milliseconds: 1100);
  static const enter = Curves.easeOutCubic;

  /// Le rouleau de chiffres : départ franc, arrivée très douce.
  static const reel = Cubic(.16, .84, .24, 1);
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

  /// Ombre portée d'un bloc : large, très basse opacité. En Nuit elle est
  /// presque noire et plus profonde, parce que la surface est déjà sombre.
  static List<BoxShadow> layered(FaktTheme t) => [
    BoxShadow(
      color: AppColors.black.withValues(alpha: t.isDark ? .38 : .06),
      blurRadius: t.isDark ? 34 : 24,
      offset: Offset(0, t.isDark ? 16 : 10),
    ),
  ];

  /// Halo coloré sous une action (le seul endroit où l'ombre est teintée).
  static List<BoxShadow> glow(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: .34),
      blurRadius: 26,
      offset: const Offset(0, 12),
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
        fontWeight: FontWeight.w600,
        letterSpacing: -.4,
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
          letterSpacing: -.2,
        ),
        shape: rounded(AppRadius.pill),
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
        shape: rounded(AppRadius.pill),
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
        shape: const CircleBorder(),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: surfaceLow,
      hintStyle: TextStyle(color: muted2, fontSize: 14),
      labelStyle: TextStyle(color: muted, fontSize: 14),
      floatingLabelStyle: TextStyle(
        color: primary,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        borderSide: BorderSide(color: ref.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.xs),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
  final manrope = GoogleFonts.manropeTextTheme();
  return TextTheme(
    // Le chiffre monumental : 200, très serré, tabulaire.
    displayLarge: manrope.displayLarge?.copyWith(
      color: text,
      fontSize: 92,
      height: .92,
      fontWeight: FontWeight.w200,
      letterSpacing: -5,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    displayMedium: manrope.displayMedium?.copyWith(
      color: text,
      fontSize: 56,
      height: 1,
      fontWeight: FontWeight.w200,
      letterSpacing: -2.6,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    displaySmall: manrope.displaySmall?.copyWith(
      color: text,
      fontSize: 40,
      height: 1.05,
      fontWeight: FontWeight.w200,
      letterSpacing: -1.6,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    // Les titres : 600, serrés. C'est la voix de l'app.
    headlineMedium: manrope.headlineMedium?.copyWith(
      color: text,
      fontSize: 26,
      height: 1.18,
      fontWeight: FontWeight.w600,
      letterSpacing: -.9,
    ),
    headlineSmall: manrope.headlineSmall?.copyWith(
      color: text,
      fontSize: 21,
      height: 1.22,
      fontWeight: FontWeight.w600,
      letterSpacing: -.6,
    ),
    titleLarge: manrope.titleLarge?.copyWith(
      color: text,
      fontSize: 18.5,
      height: 1.28,
      fontWeight: FontWeight.w600,
      letterSpacing: -.5,
    ),
    titleMedium: manrope.titleMedium?.copyWith(
      color: text,
      fontSize: 15.5,
      height: 1.32,
      fontWeight: FontWeight.w600,
      letterSpacing: -.2,
    ),
    titleSmall: manrope.titleSmall?.copyWith(
      color: textSoft,
      fontSize: 14,
      height: 1.35,
      fontWeight: FontWeight.w500,
    ),
    bodyLarge: manrope.bodyLarge?.copyWith(
      color: textSoft,
      fontSize: 16,
      height: 1.5,
      fontWeight: FontWeight.w400,
    ),
    bodyMedium: manrope.bodyMedium?.copyWith(
      color: textSoft,
      fontSize: 14.5,
      height: 1.45,
      fontWeight: FontWeight.w400,
    ),
    bodySmall: manrope.bodySmall?.copyWith(
      color: muted,
      fontSize: 13,
      height: 1.4,
      fontWeight: FontWeight.w400,
    ),
    labelLarge: manrope.labelLarge?.copyWith(
      color: text,
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      letterSpacing: -.1,
    ),
    labelMedium: manrope.labelMedium?.copyWith(
      color: muted,
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      letterSpacing: .3,
    ),
    labelSmall: manrope.labelSmall?.copyWith(
      color: muted2,
      fontSize: 10.5,
      fontWeight: FontWeight.w600,
      letterSpacing: .4,
    ),
  );
}
