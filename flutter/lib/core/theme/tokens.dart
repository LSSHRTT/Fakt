import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

/// Tokens de design Fakt — v4 « Grand livre » (2026-09-22).
///
/// Trois principes non négociables :
/// 1. **Une écriture, une échelle.** Chaque espace, rayon et durée vient d'ici.
/// 2. **Le chiffre est sacré.** Rien ne décore un montant : ni gradient, ni
///    ombre, ni illustration.
/// 3. **Le mouvement explique.** Aucune animation décorative en boucle ;
///    seulement des transitions qui révèlent une hiérarchie ou une donnée.
///
/// Accès en instance via `ThemeExtension<FaktTheme>` : `theme.space.md`.
/// Les constructeurs restent `const` pour un usage hors contexte thème.

// ---------------------------------------------------------------------------
// Spacing
// ---------------------------------------------------------------------------

/// Échelle d'espacement sur grille de 4 pt — interfaces aérées.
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
  static const double _defaultLg = 20;
  static const double _defaultXl = 24;
  static const double _defaultXxl = 32;
  static const double _defaultXxxl = 48;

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

  static const double _defaultXs = 2;
  static const double _defaultSm = 3;
  static const double _defaultMd = 4;
  static const double _defaultLg = 6;
  static const double _defaultXl = 8;
  static const double _defaultPill = 999;
  static const double _defaultShellHeight = 68;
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

/// Durées bornées 120–480 ms (cf. `.kiro/steering/finance-visual-language.md`).
@immutable
class FaktMotion {
  const FaktMotion({
    this.fast = _defaultFast,
    this.medium = _defaultMedium,
    this.slow = _defaultSlow,
    this.sheet = _defaultSheet,
  });

  static const Duration _defaultFast = Duration(milliseconds: 160);
  static const Duration _defaultMedium = Duration(milliseconds: 240);
  static const Duration _defaultSlow = Duration(milliseconds: 380);
  static const Duration _defaultSheet = Duration(milliseconds: 320);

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
  static const double _defaultRaisedBlur = 10;
  static const Offset _defaultRaisedOffset = Offset(0, 3);
  static const double _defaultFloatingBlur = 18;
  static const Offset _defaultFloatingOffset = Offset(0, 6);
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
    this.eyebrow = _defaultEyebrow,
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
  static const double _defaultEyebrow = 11;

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
  final double eyebrow;
}

// ---------------------------------------------------------------------------
// Glass
// ---------------------------------------------------------------------------

/// Matériau signature de la barre de navigation et des panneaux flottants.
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
  static const double _defaultBlurSigma = 14.0;
  static const double _defaultDarkSurfaceAlpha = 0.62;
  static const double _defaultLightSurfaceAlpha = 0.72;
  static const double _defaultHairlineAlpha = 0.10;
  static const double _defaultRadius = 999.0;
  static const double _defaultHeight = 68.0;

  final double blurSigma;
  final double darkSurfaceAlpha;
  final double lightSurfaceAlpha;
  final double hairlineAlpha;
  final double radius;
  final double height;
}
