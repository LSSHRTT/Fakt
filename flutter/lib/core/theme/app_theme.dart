import 'package:flutter/material.dart';

/// Fakt — design system calme et orienté décision.
/// Les écrans utilisent encore AppColors pour préserver la compatibilité, mais
/// MaterialApp fournit désormais une vraie palette claire et sombre.
abstract final class AppColors {
  static const canvas = Color(0xFFF7F9F4);
  static const bg = canvas;
  static const canvasSoft = Color(0xFFEEF4EC);
  static const surfaceLow = Color(0xFFF2F6F0);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceHigh = Color(0xFFE8F0E7);
  static const surfaceTop = Color(0xFFDCE9DB);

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

  static const dark = FaktTheme(
    canvas: Color(0xFF0D1712),
    surfaceLow: Color(0xFF15231B),
    surface: Color(0xFF1A2B21),
    surfaceHigh: const Color(0xFF20382A),
    surfaceTop: const Color(0xFF2A4634),
    border: const Color(0xFF2D4937),
    borderStrong: const Color(0xFF41624C),
    text: const Color(0xFFEAF5EC),
    textSoft: const Color(0xFFB7CDBD),
    muted: const Color(0xFF8DA595),
    muted2: const Color(0xFF678071),
    primary: const Color(0xFF62D69A),
    onPrimary: const Color(0xFF06271A),
    success: const Color(0xFF62D69A),
    info: const Color(0xFF75C9A2),
    warning: const Color(0xFFE9B45D),
    danger: const Color(0xFFFF8D84),
    premium: const Color(0xFFC5E36A),
    onPremium: const Color(0xFF16220F),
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
    BoxShadow(color: Colors.black.withValues(alpha: .09), blurRadius: 28, offset: const Offset(0, 12)),
  ];
  static List<BoxShadow> get subtle => [
    BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 16, offset: const Offset(0, 6)),
  ];
  static List<BoxShadow> get card => [
    BoxShadow(color: Colors.black.withValues(alpha: .07), blurRadius: 20, offset: const Offset(0, 8)),
  ];
  static List<BoxShadow> glow(Color color, {double strength = .14}) => [
    BoxShadow(color: color.withValues(alpha: strength), blurRadius: 18, offset: const Offset(0, 7)),
  ];
  static List<BoxShadow> float(Color color) => [
    BoxShadow(color: Colors.black.withValues(alpha: .10), blurRadius: 24, offset: const Offset(0, 12)),
  ];
}

const double kRadius = AppRadius.lg;

ThemeData buildAppTheme() => _buildTheme(Brightness.light);
ThemeData buildDarkAppTheme() => _buildTheme(Brightness.dark);

ThemeData _buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final canvas = dark ? const Color(0xFF0D1712) : AppColors.canvas;
  final canvasSoft = dark ? const Color(0xFF13231A) : AppColors.canvasSoft;
  final surfaceLow = dark ? const Color(0xFF15231B) : AppColors.surfaceLow;
  final surface = dark ? const Color(0xFF1A2B21) : AppColors.surface;
  final surfaceHigh = dark ? const Color(0xFF20382A) : AppColors.surfaceHigh;
  final surfaceTop = dark ? const Color(0xFF2A4634) : AppColors.surfaceTop;
  final text = dark ? const Color(0xFFEAF5EC) : AppColors.text;
  final textSoft = dark ? const Color(0xFFB7CDBD) : AppColors.textSoft;
  final muted = dark ? const Color(0xFF8DA595) : AppColors.muted;
  final muted2 = dark ? const Color(0xFF678071) : AppColors.muted2;
  final border = dark ? const Color(0xFF2D4937) : AppColors.border;
  final borderStrong = dark ? const Color(0xFF41624C) : AppColors.borderStrong;
  final primary = dark ? const Color(0xFF62D69A) : AppColors.accentMuted;
  final onPrimary = dark ? const Color(0xFF06271A) : Colors.white;

  final scheme = ColorScheme.fromSeed(seedColor: AppColors.accent, brightness: brightness).copyWith(
    primary: primary,
    onPrimary: onPrimary,
    secondary: dark ? const Color(0xFF75C9A2) : AppColors.accent2,
    onSecondary: dark ? const Color(0xFF06271A) : Colors.white,
    error: dark ? const Color(0xFFFF8D84) : AppColors.danger,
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

  final textTheme = _textTheme.apply(bodyColor: textSoft, displayColor: text).copyWith(
    headlineMedium: _textTheme.headlineMedium?.copyWith(color: text),
    headlineSmall: _textTheme.headlineSmall?.copyWith(color: text),
    titleLarge: _textTheme.titleLarge?.copyWith(color: text),
    titleMedium: _textTheme.titleMedium?.copyWith(color: text),
    titleSmall: _textTheme.titleSmall?.copyWith(color: textSoft),
    labelLarge: _textTheme.labelLarge?.copyWith(color: text),
    labelMedium: _textTheme.labelMedium?.copyWith(color: muted),
    labelSmall: _textTheme.labelSmall?.copyWith(color: muted2),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [
      FaktTheme(
        canvas: canvas,
        surfaceLow: surfaceLow,
        surface: surface,
        surfaceHigh: surfaceHigh,
        border: border,
        borderStrong: borderStrong,
        surfaceTop: surfaceTop,
        text: text,
        textSoft: textSoft,
        muted: muted,
        muted2: muted2,
        primary: primary,
        onPrimary: onPrimary,
        success: primary,
        info: dark ? const Color(0xFF75C9A2) : AppColors.info,
        warning: dark ? const Color(0xFFE9B45D) : AppColors.warning,
        danger: dark ? const Color(0xFFFF8D84) : AppColors.danger,
        premium: dark ? const Color(0xFFC5E36A) : AppColors.premium,
        onPremium: dark ? const Color(0xFF16220F) : AppColors.onPremium,
      ),
    ],
    scaffoldBackgroundColor: canvas,
    canvasColor: canvas,
    splashColor: AppColors.accent.withValues(alpha: .10),
    highlightColor: AppColors.accent.withValues(alpha: .06),
    focusColor: AppColors.accent.withValues(alpha: .15),
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      toolbarHeight: 64,
      titleTextStyle: TextStyle(color: text, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.35),
      iconTheme: IconThemeData(color: text, size: 22),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: dark ? const Color(0xFF52C989) : AppColors.accent,
        foregroundColor: dark ? const Color(0xFF06271A) : AppColors.onAccent,
        disabledBackgroundColor: surfaceTop,
        disabledForegroundColor: muted,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: -.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: text,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(color: borderStrong, width: 1.1),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: textSoft, minimumSize: const Size(44, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm))),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      hintStyle: TextStyle(color: muted, fontSize: 14.5),
      labelStyle: TextStyle(color: muted, fontSize: 14),
      floatingLabelStyle: TextStyle(color: primary, fontWeight: FontWeight.w800, fontSize: 13),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide(color: border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide(color: primary, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide(color: scheme.error)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide(color: scheme.error, width: 1.4)),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    cardTheme: CardThemeData(color: surface, surfaceTintColor: Colors.transparent, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg), side: BorderSide(color: border))),
    listTileTheme: ListTileThemeData(iconColor: muted, textColor: text, subtitleTextStyle: TextStyle(color: muted, fontSize: 13, height: 1.4), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2), minVerticalPadding: 8),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Colors.white : surface),
      trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? primary : surfaceTop),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: primary, linearTrackColor: surfaceTop, circularTrackColor: surfaceTop),
    dialogTheme: DialogThemeData(backgroundColor: surface, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)), titleTextStyle: textTheme.titleLarge, contentTextStyle: textTheme.bodyMedium),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface, surfaceTintColor: Colors.transparent, showDragHandle: true, dragHandleColor: borderStrong, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)))),
    snackBarTheme: SnackBarThemeData(backgroundColor: text, contentTextStyle: TextStyle(color: dark ? const Color(0xFF0D1712) : Colors.white, fontSize: 13.5, height: 1.4), behavior: SnackBarBehavior.floating, elevation: 0, insetPadding: const EdgeInsets.all(14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md))),
    popupMenuTheme: PopupMenuThemeData(color: surface, surfaceTintColor: Colors.transparent, elevation: 4, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md), side: BorderSide(color: border))),
    timePickerTheme: TimePickerThemeData(backgroundColor: surface, dialBackgroundColor: surfaceLow, hourMinuteColor: surfaceHigh, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl))),
  );
}

const _textTheme = TextTheme(
  displayLarge: TextStyle(color: AppColors.text, fontSize: 42, height: 1.02, fontWeight: FontWeight.w800, letterSpacing: -1.2),
  displaySmall: TextStyle(color: AppColors.text, fontSize: 32, height: 1.06, fontWeight: FontWeight.w800, letterSpacing: -.8),
  headlineMedium: TextStyle(color: AppColors.text, fontSize: 26, height: 1.14, fontWeight: FontWeight.w800, letterSpacing: -.5),
  headlineSmall: TextStyle(color: AppColors.text, fontSize: 21, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -.25),
  titleLarge: TextStyle(color: AppColors.text, fontSize: 18, height: 1.25, fontWeight: FontWeight.w800, letterSpacing: -.2),
  titleMedium: TextStyle(color: AppColors.text, fontSize: 15, height: 1.32, fontWeight: FontWeight.w700),
  titleSmall: TextStyle(color: AppColors.textSoft, fontSize: 13.5, height: 1.32, fontWeight: FontWeight.w700),
  bodyLarge: TextStyle(color: AppColors.textSoft, fontSize: 15.5, height: 1.55),
  bodyMedium: TextStyle(color: AppColors.textSoft, fontSize: 14, height: 1.5),
  bodySmall: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.45),
  labelLarge: TextStyle(color: AppColors.text, fontSize: 13.5, fontWeight: FontWeight.w800),
  labelMedium: TextStyle(color: AppColors.muted, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: .2),
  labelSmall: TextStyle(color: AppColors.muted2, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .3),
);
