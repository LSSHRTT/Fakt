import 'package:flutter/material.dart';

/// Design system MyFakt — une identité sombre, calme et rassurante, pensée
/// pour mettre les montants et les décisions utilisateur au premier plan.
abstract final class AppColors {
  static const canvas = Color(0xFF071017);
  static const bg = canvas; // Alias conservé pendant la migration des écrans.
  static const surfaceLow = Color(0xFF0C171F);
  static const surface = Color(0xFF10202A);
  static const surfaceHigh = Color(0xFF172A35);
  static const surfaceTop = Color(0xFF1D3340);

  static const accent = Color(0xFF68E0B5);
  static const accent2 = Color(0xFF65C7F3);
  static const premium = Color(0xFFFFC857);
  static const success = accent;
  static const info = accent2;
  static const warning = Color(0xFFFFB454);
  static const danger = Color(0xFFFF7E87);

  static const text = Color(0xFFF3F7F9);
  static const textSoft = Color(0xFFCBD6DD);
  static const muted = Color(0xFF8DA0AD);
  static const border = Color(0xFF243844);
  static const borderStrong = Color(0xFF34505E);
  static const onAccent = Color(0xFF032018);
  static const onPremium = Color(0xFF241A03);

  static const brandGradient = LinearGradient(
    colors: [accent, accent2],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const premiumGradient = LinearGradient(
    colors: [Color(0xFFFFD66F), premium],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const ambientGradient = LinearGradient(
    colors: [Color(0xFF10222C), canvas, Color(0xFF081118)],
    stops: [0, .48, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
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
  static const double sm = 12;
  static const double md = 18;
  static const double lg = 24;
  static const double xl = 32;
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
}

abstract final class AppMotion {
  static const instant = Duration(milliseconds: 90);
  static const fast = Duration(milliseconds: 160);
  static const standard = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 520);
  static const entrance = Duration(milliseconds: 720);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutBack;
  static const Curve exit = Curves.easeInCubic;
}

abstract final class AppShadows {
  static List<BoxShadow> get soft => [
    BoxShadow(
      color: Colors.black.withValues(alpha: .32),
      blurRadius: 28,
      offset: const Offset(0, 14),
    ),
  ];

  static List<BoxShadow> glow(Color color, {double strength = .28}) => [
    BoxShadow(
      color: color.withValues(alpha: strength),
      blurRadius: 34,
      offset: const Offset(0, 16),
    ),
  ];

  static List<BoxShadow> float(Color color) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: .30),
      blurRadius: 28,
      offset: const Offset(0, 16),
    ),
    BoxShadow(
      color: color.withValues(alpha: .16),
      blurRadius: 30,
      offset: const Offset(0, 10),
    ),
  ];
}

const double kRadius = AppRadius.md;

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        brightness: Brightness.dark,
      ).copyWith(
        primary: AppColors.accent,
        onPrimary: AppColors.onAccent,
        secondary: AppColors.accent2,
        onSecondary: AppColors.canvas,
        error: AppColors.danger,
        onError: AppColors.canvas,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        surfaceContainerLowest: AppColors.surfaceLow,
        surfaceContainerLow: AppColors.surface,
        surfaceContainer: AppColors.surface,
        surfaceContainerHigh: AppColors.surfaceHigh,
        surfaceContainerHighest: AppColors.surfaceTop,
        outline: AppColors.borderStrong,
        outlineVariant: AppColors.border,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    extensions: const [FaktTheme.dark],
    scaffoldBackgroundColor: AppColors.canvas,
    canvasColor: AppColors.canvas,
    splashColor: AppColors.accent.withValues(alpha: .10),
    highlightColor: AppColors.accent.withValues(alpha: .06),
    focusColor: AppColors.accent.withValues(alpha: .14),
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
        letterSpacing: -.2,
      ),
      iconTheme: IconThemeData(color: AppColors.text),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        disabledBackgroundColor: AppColors.surfaceHigh,
        disabledForegroundColor: AppColors.muted,
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        side: const BorderSide(color: AppColors.borderStrong),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.textSoft,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.muted),
      labelStyle: const TextStyle(color: AppColors.muted),
      floatingLabelStyle: const TextStyle(
        color: AppColors.accent,
        fontWeight: FontWeight.w700,
      ),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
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
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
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
      subtitleTextStyle: TextStyle(color: AppColors.muted, fontSize: 13),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      minVerticalPadding: 10,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.onAccent
            : AppColors.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accent
            : AppColors.surfaceHigh,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: AppColors.surfaceHigh,
      circularTrackColor: AppColors.surfaceHigh,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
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
      backgroundColor: AppColors.surfaceTop,
      contentTextStyle: const TextStyle(color: AppColors.text),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.borderStrong),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.surfaceHigh,
      dialBackgroundColor: AppColors.surface,
      hourMinuteColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
  );
}

const _textTheme = TextTheme(
  displayLarge: TextStyle(
    color: AppColors.text,
    fontSize: 48,
    height: 1.02,
    fontWeight: FontWeight.w900,
    letterSpacing: -1.8,
  ),
  displaySmall: TextStyle(
    color: AppColors.text,
    fontSize: 36,
    height: 1.05,
    fontWeight: FontWeight.w900,
    letterSpacing: -1.1,
  ),
  headlineMedium: TextStyle(
    color: AppColors.text,
    fontSize: 28,
    height: 1.12,
    fontWeight: FontWeight.w900,
    letterSpacing: -.7,
  ),
  headlineSmall: TextStyle(
    color: AppColors.text,
    fontSize: 23,
    height: 1.18,
    fontWeight: FontWeight.w800,
    letterSpacing: -.4,
  ),
  titleLarge: TextStyle(
    color: AppColors.text,
    fontSize: 20,
    height: 1.22,
    fontWeight: FontWeight.w800,
    letterSpacing: -.25,
  ),
  titleMedium: TextStyle(
    color: AppColors.text,
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w700,
  ),
  titleSmall: TextStyle(
    color: AppColors.text,
    fontSize: 14,
    height: 1.3,
    fontWeight: FontWeight.w700,
  ),
  bodyLarge: TextStyle(color: AppColors.textSoft, fontSize: 16, height: 1.55),
  bodyMedium: TextStyle(color: AppColors.textSoft, fontSize: 14, height: 1.5),
  bodySmall: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.45),
  labelLarge: TextStyle(
    color: AppColors.text,
    fontSize: 14,
    fontWeight: FontWeight.w800,
  ),
  labelMedium: TextStyle(
    color: AppColors.muted,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  ),
);
