import 'package:flutter/foundation.dart';

/// Échelle d'espacement partagée par tous les écrans Fakt (basée sur 4 dp).
///
/// L'échelle suit une progression géométrique douce : 4, 8, 12, 16, 24, 32, 48.
/// Les valeurs sont des doubles pour composables sans cast (EdgeInsets,
/// SizedBox, padding…).
///
/// **Double accès** :
/// - En static : `FaktSpacing.xs`, `AppSpace.xs` (alias conservé).
/// - En instance : `theme.space.xs` (via `ThemeExtension<FaktTheme>`).
@immutable
class FaktSpacing {
  const FaktSpacing({
    this.xxs = xxs,
    this.xs = xs,
    this.sm = sm,
    this.md = md,
    this.lg = lg,
    this.xl = xl,
    this.xxl = xxl,
    this.xxxl = xxxl,
    this.pageGutter = pageGutter,
    this.controlHeightSm = controlHeightSm,
    this.controlHeightMd = controlHeightMd,
    this.controlHeightLg = controlHeightLg,
  });

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Padding horizontal standard d'une page (`EdgeInsets.fromLTRB(lg, 0, lg, …)`).
  static const double pageGutter = lg;

  /// Hauteur cible pour les boutons / chips / pills.
  static const double controlHeightSm = 36;
  static const double controlHeightMd = 44;
  static const double controlHeightLg = 56;

  final double xxs;
  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xxl;
  final double xxxl;
  final double pageGutter;
  final double controlHeightSm;
  final double controlHeightMd;
  final double controlHeightLg;
}

/// Échelle de rayons — un seul vocabulaire pour toutes les surfaces (cards,
/// boutons, hero, sheets).
///
/// **Double accès** : `FaktRadii.sm` (static) ou `theme.radii.sm` (instance).
@immutable
class FaktRadii {
  const FaktRadii({
    this.xs = xs,
    this.sm = sm,
    this.md = md,
    this.lg = lg,
    this.xl = xl,
    this.xxl = xxl,
    this.pill = pill,
    this.shellHeight = shellHeight,
    this.fabHeight = fabHeight,
    this.fabNotchWide = fabNotchWide,
    this.fabNotchCompact = fabNotchCompact,
  });

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 22;
  static const double xxl = 28;

  /// Demi-hauteur d'un control : bordure arrondie maximale (chips, FAB).
  static const double pill = 999;

  /// Hauteur d'un BottomAppBar / barre flottante.
  static const double shellHeight = 64;

  /// Hauteur du FAB central (Scan).
  static const double fabHeight = 56;

  /// Largeur du notch central pour le FAB.
  static const double fabNotchWide = 108;
  static const double fabNotchCompact = 92;

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xxl;
  final double pill;
  final double shellHeight;
  final double fabHeight;
  final double fabNotchWide;
  final double fabNotchCompact;
}

/// Durées d'animation standards. Pas d'animations gadgets : valeurs sobres
/// pour transitions d'écran, hero micro-interactions, et listes staggered.
///
/// **Double accès** : `FaktMotion.fast` (static) ou `theme.motion.fast` (instance).
@immutable
class FaktMotion {
  const FaktMotion({
    this.fast = fast,
    this.medium = medium,
    this.slow = slow,
    this.sheet = sheet,
  });

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 380);
  static const Duration sheet = Duration(milliseconds: 320);

  final Duration fast;
  final Duration medium;
  final Duration slow;
  final Duration sheet;
}

/// Profondeur et ombres. Un seul vocabulaire — plus de `withValues(alpha: .18)`
/// éparpillés.
///
/// **Double accès** : `FaktElevation.peakBlur` (static) ou
/// `theme.elevation.peakBlur` (instance).
@immutable
class FaktElevation {
  const FaktElevation({
    this.flatBlur = flatBlur,
    this.flatOffset = flatOffset,
    this.raisedBlur = raisedBlur,
    this.raisedOffset = raisedOffset,
    this.floatingBlur = floatingBlur,
    this.floatingOffset = floatingOffset,
    this.peakBlur = peakBlur,
    this.peakOffset = peakOffset,
  });

  /// Surface plate — pas d'ombre, juste un hairline 1 dp.
  static const double flatBlur = 0;
  static const Offset flatOffset = Offset.zero;

  /// Surface élevée — carte standard, tablette flottante.
  static const double raisedBlur = 4;
  static const Offset raisedOffset = Offset(0, 1);

  /// Surface très élevée — bottom bar, feuilles modales.
  static const double floatingBlur = 24;
  static const Offset floatingOffset = Offset(0, 12);

  /// Surface peak — FAB Scan central, get-noticed CTA.
  static const double peakBlur = 24;
  static const Offset peakOffset = Offset(0, 10);

  final double flatBlur;
  final Offset flatOffset;
  final double raisedBlur;
  final Offset raisedOffset;
  final double floatingBlur;
  final Offset floatingOffset;
  final double peakBlur;
  final Offset peakOffset;
}

/// Constantes de typographie display.
///
/// **Double accès** : `FaktTypeScale.titleLg` (static) ou
/// `theme.type.titleLg` (instance).
@immutable
class FaktTypeScale {
  const FaktTypeScale({
    this.displayLg = displayLg,
    this.displayMd = displayMd,
    this.displaySm = displaySm,
    this.titleLg = titleLg,
    this.titleMd = titleMd,
    this.titleSm = titleSm,
    this.bodyLg = bodyLg,
    this.bodyMd = bodyMd,
    this.bodySm = bodySm,
    this.caption = caption,
    this.micro = micro,
  });

  static const double displayLg = 96;
  static const double displayMd = 72;
  static const double displaySm = 56;

  static const double titleLg = 30;
  static const double titleMd = 22;
  static const double titleSm = 18;

  static const double bodyLg = 16;
  static const double bodyMd = 14;
  static const double bodySm = 12;

  static const double caption = 11;
  static const double micro = 10;

  final double displayLg;
  final double displayMd;
  final double displaySm;
  final double titleLg;
  final double titleMd;
  final double titleSm;
  final double bodyLg;
  final double bodyMd;
  final double bodySm;
  final double caption;
  final double micro;
}
