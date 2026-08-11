import 'package:flutter/material.dart';

/// Fakt — Design system 3.0
/// Direction : papier ivoire, encre forestière et vert de marque.
/// La mascotte reste expressive ; l'interface autour d'elle devient plus calme,
/// plus lisible et plus éditoriale, avec moins d'effets « dashboard technique ».
abstract final class AppColors {
  // Fonds papier et surfaces : la profondeur vient de contrastes doux, pas du bleu.
  static const canvas = Color(0xFFF7F9F4);
  static const bg = canvas;
  static const canvasSoft = Color(0xFFEEF4EC);
  static const surfaceLow = Color(0xFFF2F6F0);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceHigh = Color(0xFFE8F0E7);
  static const surfaceTop = Color(0xFFDCE9DB);

  // Vert de marque et déclinaisons naturelles.
  static const accent = Color(0xFF0E9F63);
  static const accentMuted = Color(0xFF087A4D);
  static const accent2 = Color(0xFF166B52);
  static const accentSoft = Color(0xFFDDF8EA);

  static const premium = Color(0xFF7C9A32);
  static const premiumDeep = Color(0xFF5F7921);
  static const success = accentMuted;
  static const info = accent2;
  static const warning = Color(0xFFAD751C);
  static const danger = Color(0xFFC75B57);

  // Encre forestière : contraste accessible sur fond clair.
  static const text = Color(0xFF10271B);
  static const textSoft = Color(0xFF40594A);
  static const muted = Color(0xFF6D8173);
  static const muted2 = Color(0xFF91A196);
  static const border = Color(0xFFDCE7DC);
  static const borderStrong = Color(0xFFC2D5C1);
  static const borderSoft = Color(0xFFEAF1E9);
  static const onAccent = Color(0xFF06271A);
  static const onPremium = text;

  static const brandGradient = LinearGradient(
    colors: [accent, accent2],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const premiumGradient = LinearGradient(
    colors: [Color(0xFFA8C85B), premium],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const ambientGradient = LinearGradient(
    colors: [canvasSoft, canvas],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const hairlineMint = Color(0xFF8BDDB4);
  static const aurora = RadialGradient(
    center: Alignment(0, -0.8),
    radius: 1.2,
    colors: [Color(0x261BC982), Color(0x00000000)],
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
    required this.success,
    required this.info,
    required this.warning,
    required this.danger,
    required this.premium,
    required this.onPremium,
  });

  final Color canvas;
  final Color surfaceLow;
  final Color surface;
  final Color surfaceHigh;
  final Color border;
  final Color success;
  final Color info;
  final Color warning;
  final Color danger;
  final Color premium;
  final Color onPremium;

  // Le nom est conservé pour compatibilité avec les écrans existants.
  static const dark = FaktTheme(
    canvas: AppColors.canvas,
    surfaceLow: AppColors.surfaceLow,
    surface: AppColors.surface,
    surfaceHigh: AppColors.surfaceHigh,
    border: AppColors.border,
    success: AppColors.success,
    info: AppColors.info,
    warning: AppColors.warning,
    danger: AppColors.danger,
    premium: AppColors.premium,
    onPremium: AppColors.onPremium,
  );

  @override
  FaktTheme copyWith({
    Color? canvas,
    Color? surfaceLow,
    Color? surface,
    Color? surfaceHigh,
    Color? border,
    Color? success,
    Color? info,
    Color? warning,
    Color? danger,
    Color? premium,
    Color? onPremium,
  }) => FaktTheme(
    canvas: canvas ?? this.canvas,
    surfaceLow: surfaceLow ?? this.surfaceLow,
    surface: surface ?? this.surface,
    surfaceHigh: surfaceHigh ?? this.surfaceHigh,
    border: border ?? this.border,
    success: success ?? this.success,
    info: info ?? this.info,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    premium: premium ?? this.premium,
    onPremium: onPremium ?? this.onPremium,
  );

  @override
  FaktTheme lerp(covariant FaktTheme? other, double t) {
    if (other == null) return this;
    return FaktTheme(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surfaceLow: Color.lerp(surfaceLow, other.surfaceLow, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      info: Color.lerp(info, other.info, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      premium: Color.lerp(premium, other.premium, t)!,
      onPremium: Color.lerp(onPremium, other.onPremium, t)!,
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
  static const double xl = 24;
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
  static List<BoxShadow> get soft => [
    BoxShadow(
      color: Colors.black.withValues(alpha: .09),
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
  ];

  static List<BoxShadow> get subtle => [
    BoxShadow(
      color: Colors.black.withValues(alpha: .06),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get card => [
    BoxShadow(
      color: Colors.black.withValues(alpha: .07),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> glow(Color color, {double strength = .14}) => [
    BoxShadow(
      color: color.withValues(alpha: strength),
      blurRadius: 18,
      offset: const Offset(0, 7),
    ),
  ];

  static List<BoxShadow> float(Color color) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: .10),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];
}

const double kRadius = AppRadius.lg;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.accentMuted,
    onPrimary: Colors.white,
    secondary: AppColors.accent2,
    onSecondary: Colors.white,
    error: AppColors.danger,
    onError: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    surfaceContainerLowest: AppColors.surfaceLow,
    surfaceContainerLow: AppColors.surfaceLow,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.surfaceTop,
    outline: AppColors.borderStrong,
    outlineVariant: AppColors.border,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    extensions: const [FaktTheme.dark],
    scaffoldBackgroundColor: AppColors.canvas,
    canvasColor: AppColors.canvas,
    splashColor: AppColors.accent.withValues(alpha: .10),
    highlightColor: AppColors.accent.withValues(alpha: .06),
    focusColor: AppColors.accent.withValues(alpha: .15),
    textTheme: _textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      toolbarHeight: 64,
      titleTextStyle: TextStyle(
        color: AppColors.text,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -.35,
      ),
      iconTheme: IconThemeData(color: AppColors.text, size: 22),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        disabledBackgroundColor: AppColors.surfaceTop,
        disabledForegroundColor: AppColors.muted,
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
        foregroundColor: AppColors.text,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: const BorderSide(color: AppColors.borderStrong, width: 1.1),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accentMuted,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.textSoft,
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14.5),
      labelStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
      floatingLabelStyle: const TextStyle(
        color: AppColors.accentMuted,
        fontWeight: FontWeight.w800,
        fontSize: 13,
      ),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.accentMuted, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.muted,
      textColor: AppColors.text,
      subtitleTextStyle: TextStyle(
        color: AppColors.muted,
        fontSize: 13,
        height: 1.4,
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      minVerticalPadding: 8,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.white
            : AppColors.surface,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accentMuted
            : AppColors.surfaceTop,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accentMuted,
      linearTrackColor: AppColors.surfaceTop,
      circularTrackColor: AppColors.surfaceTop,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      titleTextStyle: _textTheme.titleLarge,
      contentTextStyle: _textTheme.bodyMedium?.copyWith(
        color: AppColors.textSoft,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.borderStrong,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.text,
      contentTextStyle: const TextStyle(
        color: Colors.white,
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
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.surface,
      dialBackgroundColor: AppColors.surfaceLow,
      hourMinuteColor: AppColors.surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    ),
  );
}

const _textTheme = TextTheme(
  displayLarge: TextStyle(
    color: AppColors.text,
    fontSize: 42,
    height: 1.02,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
  ),
  displaySmall: TextStyle(
    color: AppColors.text,
    fontSize: 32,
    height: 1.06,
    fontWeight: FontWeight.w800,
    letterSpacing: -.8,
  ),
  headlineMedium: TextStyle(
    color: AppColors.text,
    fontSize: 26,
    height: 1.14,
    fontWeight: FontWeight.w800,
    letterSpacing: -.5,
  ),
  headlineSmall: TextStyle(
    color: AppColors.text,
    fontSize: 21,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: -.25,
  ),
  titleLarge: TextStyle(
    color: AppColors.text,
    fontSize: 18,
    height: 1.25,
    fontWeight: FontWeight.w800,
    letterSpacing: -.2,
  ),
  titleMedium: TextStyle(
    color: AppColors.text,
    fontSize: 15,
    height: 1.32,
    fontWeight: FontWeight.w700,
  ),
  titleSmall: TextStyle(
    color: AppColors.textSoft,
    fontSize: 13.5,
    height: 1.32,
    fontWeight: FontWeight.w700,
  ),
  bodyLarge: TextStyle(color: AppColors.textSoft, fontSize: 15.5, height: 1.55),
  bodyMedium: TextStyle(color: AppColors.textSoft, fontSize: 14, height: 1.5),
  bodySmall: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.45),
  labelLarge: TextStyle(
    color: AppColors.text,
    fontSize: 13.5,
    fontWeight: FontWeight.w800,
  ),
  labelMedium: TextStyle(
    color: AppColors.muted,
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
    letterSpacing: .2,
  ),
  labelSmall: TextStyle(
    color: AppColors.muted2,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: .3,
  ),
);
