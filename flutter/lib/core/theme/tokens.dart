import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

/// Échelle d'espacement partagée par tous les écrans Fakt (basée sur 4 dp).
///
/// L'échelle suit une progression géométrique douce : 4, 8, 12, 16, 24, 32, 48.
/// Les valeurs sont des doubles pour composables sans cast (EdgeInsets,
/// SizedBox, padding…).
///
/// Accès en instance : `theme.space.xs` (via `ThemeExtension<FaktTheme>`).
/// Les valeurs par défaut restent disponibles via `const FaktSpacing()`
/// (alias `AppSpace` conservé pour l'accès historique).
@immutable
class FaktSpacing {
  const FaktSpacing({
    this.xxs = _defaultXxs,
    this.xs = _defaultXs,
    this.sm = _defaultSm,
    this.md = _defaultMd,
    this.lg = _defaultLg,
    this.xl = _defaultXl,
    this.xxl = _defaultXxl,
    this.xxxl = _defaultXxxl,
    this.pageGutter = _defaultPageGutter,
    this.controlHeightSm = _defaultControlHeightSm,
    this.controlHeightMd = _defaultControlHeightMd,
    this.controlHeightLg = _defaultControlHeightLg,
  });

  static const double _defaultXxs = 2;
  static const double _defaultXs = 4;
  static const double _defaultSm = 8;
  static const double _defaultMd = 12;
  static const double _defaultLg = 16;
  static const double _defaultXl = 24;
  static const double _defaultXxl = 32;
  static const double _defaultXxxl = 48;

  /// Padding horizontal standard d'une page (`EdgeInsets.fromLTRB(lg, 0, lg, …)`).
  static const double _defaultPageGutter = _defaultLg;

  /// Hauteur cible pour les boutons / chips / pills.
  static const double _defaultControlHeightSm = 36;
  static const double _defaultControlHeightMd = 44;
  static const double _defaultControlHeightLg = 56;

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
/// Accès en instance : `theme.radii.sm` (via `ThemeExtension<FaktTheme>`).
@immutable
class FaktRadii {
  const FaktRadii({
    this.xs = _defaultXs,
    this.sm = _defaultSm,
    this.md = _defaultMd,
    this.lg = _defaultLg,
    this.xl = _defaultXl,
    this.xxl = _defaultXxl,
    this.pill = _defaultPill,
    this.shellHeight = _defaultShellHeight,
    this.fabHeight = _defaultFabHeight,
    this.fabNotchWide = _defaultFabNotchWide,
    this.fabNotchCompact = _defaultFabNotchCompact,
  });

  static const double _defaultXs = 8;
  static const double _defaultSm = 12;
  static const double _defaultMd = 14;
  static const double _defaultLg = 18;
  static const double _defaultXl = 22;
  static const double _defaultXxl = 28;

  /// Demi-hauteur d'un control : bordure arrondie maximale (chips, FAB).
  static const double _defaultPill = 999;

  /// Hauteur d'un BottomAppBar / barre flottante.
  static const double _defaultShellHeight = 64;

  /// Hauteur du FAB central (Scan).
  static const double _defaultFabHeight = 56;

  /// Largeur du notch central pour le FAB.
  static const double _defaultFabNotchWide = 108;
  static const double _defaultFabNotchCompact = 92;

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
/// Accès en instance : `theme.motion.fast` (via `ThemeExtension<FaktTheme>`).
@immutable
class FaktMotion {
  const FaktMotion({
    this.fast = _defaultFast,
    this.medium = _defaultMedium,
    this.slow = _defaultSlow,
    this.sheet = _defaultSheet,
  });

  static const Duration _defaultFast = Duration(milliseconds: 150);
  static const Duration _defaultMedium = Duration(milliseconds: 240);
  static const Duration _defaultSlow = Duration(milliseconds: 380);
  static const Duration _defaultSheet = Duration(milliseconds: 320);

  final Duration fast;
  final Duration medium;
  final Duration slow;
  final Duration sheet;
}

/// Profondeur et ombres. Un seul vocabulaire — plus de `withValues(alpha: .18)`
/// éparpillés.
///
/// Accès en instance : `theme.elevation.peakBlur`
/// (via `ThemeExtension<FaktTheme>`).
@immutable
class FaktElevation {
  const FaktElevation({
    this.flatBlur = _defaultFlatBlur,
    this.flatOffset = _defaultFlatOffset,
    this.raisedBlur = _defaultRaisedBlur,
    this.raisedOffset = _defaultRaisedOffset,
    this.floatingBlur = _defaultFloatingBlur,
    this.floatingOffset = _defaultFloatingOffset,
    this.peakBlur = _defaultPeakBlur,
    this.peakOffset = _defaultPeakOffset,
  });

  /// Surface plate — pas d'ombre, juste un hairline 1 dp.
  static const double _defaultFlatBlur = 0;
  static const Offset _defaultFlatOffset = Offset.zero;

  /// Surface élevée — carte standard, tablette flottante.
  static const double _defaultRaisedBlur = 4;
  static const Offset _defaultRaisedOffset = Offset(0, 1);

  /// Surface très élevée — bottom bar, feuilles modales.
  static const double _defaultFloatingBlur = 24;
  static const Offset _defaultFloatingOffset = Offset(0, 12);

  /// Surface peak — FAB Scan central, get-noticed CTA.
  static const double _defaultPeakBlur = 24;
  static const Offset _defaultPeakOffset = Offset(0, 10);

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
/// Accès en instance : `theme.type.titleLg` (via `ThemeExtension<FaktTheme>`).
@immutable
class FaktTypeScale {
  const FaktTypeScale({
    this.displayLg = _defaultDisplayLg,
    this.displayMd = _defaultDisplayMd,
    this.displaySm = _defaultDisplaySm,
    this.titleLg = _defaultTitleLg,
    this.titleMd = _defaultTitleMd,
    this.titleSm = _defaultTitleSm,
    this.bodyLg = _defaultBodyLg,
    this.bodyMd = _defaultBodyMd,
    this.bodySm = _defaultBodySm,
    this.caption = _defaultCaption,
    this.micro = _defaultMicro,
  });

  static const double _defaultDisplayLg = 96;
  static const double _defaultDisplayMd = 72;
  static const double _defaultDisplaySm = 56;

  static const double _defaultTitleLg = 30;
  static const double _defaultTitleMd = 22;
  static const double _defaultTitleSm = 18;

  static const double _defaultBodyLg = 16;
  static const double _defaultBodyMd = 14;
  static const double _defaultBodySm = 12;

  static const double _defaultCaption = 11;
  static const double _defaultMicro = 10;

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

/// Tokens glassmorphism — nav bar flottante pill, surfaces givrées.
///
/// Valeurs const-friendly pour la nav bar en verre : flou, alphas de surface
/// et de hairline, rayon pill et hauteur cible.
///
/// Accès : instance par défaut `const FaktGlass()` (`FaktGlass.instance`)
/// ou via le thème.
@immutable
class FaktGlass {
  const FaktGlass({
    this.blurSigma = _defaultBlurSigma,
    this.darkSurfaceAlpha = _defaultDarkSurfaceAlpha,
    this.lightSurfaceAlpha = _defaultLightSurfaceAlpha,
    this.hairlineAlpha = _defaultHairlineAlpha,
    this.radius = _defaultRadius,
    this.height = _defaultHeight,
  });

  /// Instance par défaut, const.
  static const FaktGlass instance = FaktGlass();

  /// Intensité du flou d'arrière-plan (BackdropFilter).
  static const double _defaultBlurSigma = 14.0;

  /// Alpha de la surface verre en mode sombre.
  static const double _defaultDarkSurfaceAlpha = 0.55;

  /// Alpha de la surface verre en mode clair.
  static const double _defaultLightSurfaceAlpha = 0.65;

  /// Alpha du hairline (bordure 1 dp) du verre.
  static const double _defaultHairlineAlpha = 0.18;

  /// Rayon pill pour la nav bar et les contrôles flottants.
  static const double _defaultRadius = 999.0;

  /// Hauteur cible de la nav bar flottante.
  static const double _defaultHeight = 64.0;

  final double blurSigma;
  final double darkSurfaceAlpha;
  final double lightSurfaceAlpha;
  final double hairlineAlpha;
  final double radius;
  final double height;
}
