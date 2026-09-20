import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

/// Tokens de design Fakt — moderne, blanc/vert, marketing-driven (2026-09-20).
///
/// Philosophie : clarté absolue, espaces généreux, hiérarchie par le contraste.
/// Design moderne inspiré de Vercel/Linear mais avec une identité verte distinctive.
/// Zéro effet décoratif gratuit — chaque pixel sert l'utilisateur.
///
/// Accès en instance via `ThemeExtension<FaktTheme>` : `theme.space.md`.
/// Les constructeurs restent `const` pour un usage hors contexte thème.

// ---------------------------------------------------------------------------
// Spacing
// ---------------------------------------------------------------------------

/// Échelle d'espacement généreuse — interfaces aérées et respirantes.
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

  static const double _defaultXxs = 4;
  static const double _defaultXs = 8;
  static const double _defaultSm = 12;
  static const double _defaultMd = 16;
  static const double _defaultLg = 24;
  static const double _defaultXl = 32;
  static const double _defaultXxl = 48;
  static const double _defaultXxxl = 64;

  static const double _defaultPageGutter = 20;

  static const double _defaultControlHeightSm = 36;
  static const double _defaultControlHeightMd = 44;
  static const double _defaultControlHeightLg = 52;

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

// ---------------------------------------------------------------------------
// Radii
// ---------------------------------------------------------------------------

@immutable
class FaktRadii {
  const FaktRadii({
    this.xs = _defaultXs,
    this.sm = _defaultSm,
    this.md = _defaultMd,
    this.lg = _defaultLg,
    this.xl = _defaultXl,
    this.pill = _defaultPill,
    this.shellHeight = _defaultShellHeight,
    this.fabHeight = _defaultFabHeight,
    this.fabNotchWide = _defaultFabNotchWide,
    this.fabNotchCompact = _defaultFabNotchCompact,
  });

  static const double _defaultXs = 6;
  static const double _defaultSm = 8;
  static const double _defaultMd = 12;
  static const double _defaultLg = 16;
  static const double _defaultXl = 20;
  static const double _defaultPill = 999;
  static const double _defaultShellHeight = 64;
  static const double _defaultFabHeight = 56;
  static const double _defaultFabNotchWide = 104;
  static const double _defaultFabNotchCompact = 88;

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double pill;
  final double shellHeight;
  final double fabHeight;
  final double fabNotchWide;
  final double fabNotchCompact;
}

// ---------------------------------------------------------------------------
// Motion
// ---------------------------------------------------------------------------

@immutable
class FaktMotion {
  const FaktMotion({
    this.fast = _defaultFast,
    this.medium = _defaultMedium,
    this.slow = _defaultSlow,
    this.sheet = _defaultSheet,
  });

  static const Duration _defaultFast = Duration(milliseconds: 150);
  static const Duration _defaultMedium = Duration(milliseconds: 250);
  static const Duration _defaultSlow = Duration(milliseconds: 350);
  static const Duration _defaultSheet = Duration(milliseconds: 350);

  final Duration fast;
  final Duration medium;
  final Duration slow;
  final Duration sheet;
}

// ---------------------------------------------------------------------------
// Elevation
// ---------------------------------------------------------------------------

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

  static const double _defaultFlatBlur = 0;
  static const Offset _defaultFlatOffset = Offset.zero;
  static const double _defaultRaisedBlur = 8;
  static const Offset _defaultRaisedOffset = Offset(0, 2);
  static const double _defaultFloatingBlur = 16;
  static const Offset _defaultFloatingOffset = Offset(0, 4);
  static const double _defaultPeakBlur = 20;
  static const Offset _defaultPeakOffset = Offset(0, 6);

  final double flatBlur;
  final Offset flatOffset;
  final double raisedBlur;
  final Offset raisedOffset;
  final double floatingBlur;
  final Offset floatingOffset;
  final double peakBlur;
  final Offset peakOffset;
}

// ---------------------------------------------------------------------------
// Type scale
// ---------------------------------------------------------------------------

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

  static const double _defaultDisplayLg = 56;
  static const double _defaultDisplayMd = 44;
  static const double _defaultDisplaySm = 36;
  static const double _defaultTitleLg = 22;
  static const double _defaultTitleMd = 17;
  static const double _defaultTitleSm = 15;
  static const double _defaultBodyLg = 16;
  static const double _defaultBodyMd = 15;
  static const double _defaultBodySm = 14;
  static const double _defaultCaption = 13;
  static const double _defaultMicro = 12;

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

// ---------------------------------------------------------------------------
// Glass
// ---------------------------------------------------------------------------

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

  static const FaktGlass instance = FaktGlass();
  static const double _defaultBlurSigma = 16.0;
  static const double _defaultDarkSurfaceAlpha = 0.60;
  static const double _defaultLightSurfaceAlpha = 0.75;
  static const double _defaultHairlineAlpha = 0.08;
  static const double _defaultRadius = 999.0;
  static const double _defaultHeight = 64.0;

  final double blurSigma;
  final double darkSurfaceAlpha;
  final double lightSurfaceAlpha;
  final double hairlineAlpha;
  final double radius;
  final double height;
}
