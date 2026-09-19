import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

/// Tokens de design Fakt — style fintech utilitaire (Linear / Revolut).
///
/// Philosophie : précision, densité maîtrisée, hiérarchie visuelle par le
/// contraste et l'espacement plutôt que par la décoration. Les valeurs sont
/// optimisées pour des interfaces financières denses (tableaux, listes de
/// transactions, formulaires) tout en restant lisibles sur mobile.
///
/// Accès en instance via `ThemeExtension<FaktTheme>` : `theme.space.md`.
/// Les constructeurs restent `const` pour un usage hors contexte thème.

// ---------------------------------------------------------------------------
// Spacing
// ---------------------------------------------------------------------------

/// Échelle d'espacement 4 dp, resserrée pour la densité fintech.
///
/// Progression : 2, 4, 8, 12, 16, 20, 24, 32.
/// Les contrôles et listes utilisent majoritairement `sm`/`md` ; `lg` et au-delà
/// servent les séparateurs de sections et le padding de page.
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
  static const double _defaultXl = 20;
  static const double _defaultXxl = 24;
  static const double _defaultXxxl = 32;

  /// Padding horizontal standard d'une page.
  static const double _defaultPageGutter = _defaultLg;

  /// Hauteurs de contrôle compactes (boutons, chips, inputs).
  static const double _defaultControlHeightSm = 32;
  static const double _defaultControlHeightMd = 40;
  static const double _defaultControlHeightLg = 48;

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

/// Rayons sobres — priorité aux bordures faiblement arrondies (Linear-style).
///
/// Les surfaces fintech privilégient 6–10 dp ; le pill reste réservé aux chips
/// et tags compacts. Les rayons élevés (22+) sont supprimés pour éviter le look
/// "consumer app" générique.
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

  static const double _defaultXs = 4;
  static const double _defaultSm = 6;
  static const double _defaultMd = 8;
  static const double _defaultLg = 10;
  static const double _defaultXl = 14;

  /// Pill complet pour chips / badges compacts uniquement.
  static const double _defaultPill = 999;

  /// Hauteur BottomAppBar / barre flottante.
  static const double _defaultShellHeight = 56;

  /// Hauteur FAB central (Scan).
  static const double _defaultFabHeight = 48;

  /// Largeur du notch central pour le FAB.
  static const double _defaultFabNotchWide = 96;
  static const double _defaultFabNotchCompact = 80;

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

/// Durées d'animation rapides et discrètes — pas d'effet théâtral.
///
/// Les transitions fintech doivent être instantanées en perception : on favorise
/// 120–200 ms pour les micro-interactions, 280 ms max pour les sheets/modales.
@immutable
class FaktMotion {
  const FaktMotion({
    this.fast = _defaultFast,
    this.medium = _defaultMedium,
    this.slow = _defaultSlow,
    this.sheet = _defaultSheet,
  });

  static const Duration _defaultFast = Duration(milliseconds: 120);
  static const Duration _defaultMedium = Duration(milliseconds: 200);
  static const Duration _defaultSlow = Duration(milliseconds: 280);
  static const Duration _defaultSheet = Duration(milliseconds: 280);

  final Duration fast;
  final Duration medium;
  final Duration slow;
  final Duration sheet;
}

// ---------------------------------------------------------------------------
// Elevation
// ---------------------------------------------------------------------------

/// Profondeur minimale — les surfaces fintech reposent sur les bordures et le
/// fond, pas sur les ombres portées marquées.
///
/// `raised` et `floating` utilisent des flous courts et des offsets faibles
/// pour éviter l'effet "Material lourd". `peak` est réservé au FAB Scan.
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

  /// Surface plate — hairline 1 dp, aucune ombre.
  static const double _defaultFlatBlur = 0;
  static const Offset _defaultFlatOffset = Offset.zero;

  /// Carte standard / panneau élevé — ombre subtile.
  static const double _defaultRaisedBlur = 3;
  static const Offset _defaultRaisedOffset = Offset(0, 1);

  /// Bottom bar / feuille modale — ombre diffuse légère.
  static const double _defaultFloatingBlur = 12;
  static const Offset _defaultFloatingOffset = Offset(0, 4);

  /// FAB Scan central — ombre légèrement plus marquée.
  static const double _defaultPeakBlur = 16;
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

/// Typographie dense et fonctionnelle — tailles réduites pour maximiser
/// l'espace utile sans sacrifier la lisibilité.
///
/// Display réservé aux montants / KPIs hero. Body/caption couvrent 95 % des
/// écrans (listes de transactions, formulaires, tableaux).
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

  static const double _defaultDisplayLg = 64;
  static const double _defaultDisplayMd = 48;
  static const double _defaultDisplaySm = 36;

  static const double _defaultTitleLg = 24;
  static const double _defaultTitleMd = 18;
  static const double _defaultTitleSm = 15;

  static const double _defaultBodyLg = 14;
  static const double _defaultBodyMd = 13;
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

// ---------------------------------------------------------------------------
// Glass
// ---------------------------------------------------------------------------

/// Tokens glassmorphism — nav bar flottante et surfaces givrées.
///
/// Style fintech : alphas plus faibles et flou modéré pour garder le contenu
/// sous-jacent lisible (transactions, graphiques). Le verre est un support
/// discret, pas un effet décoratif.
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
  static const double _defaultBlurSigma = 12.0;

  /// Alpha surface verre en mode sombre.
  static const double _defaultDarkSurfaceAlpha = 0.45;

  /// Alpha surface verre en mode clair.
  static const double _defaultLightSurfaceAlpha = 0.55;

  /// Alpha du hairline (bordure 1 dp).
  static const double _defaultHairlineAlpha = 0.12;

  /// Rayon pill pour la nav bar flottante.
  static const double _defaultRadius = 999.0;

  /// Hauteur cible de la nav bar flottante.
  static const double _defaultHeight = 56.0;

  final double blurSigma;
  final double darkSurfaceAlpha;
  final double lightSurfaceAlpha;
  final double hairlineAlpha;
  final double radius;
  final double height;
}
