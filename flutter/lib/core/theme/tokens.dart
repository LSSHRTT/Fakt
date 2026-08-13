import 'package:flutter/foundation.dart';

/// Échelle d'espacement partagée par tous les écrans Fakt (basée sur 4 dp).
///
/// L'échelle suit une progression géométrique douce : 4, 8, 12, 16, 24, 32, 48.
/// Les valeurs sont des doubles pour composables sans cast (EdgeInsets,
/// SizedBox, padding…). Les anciennes constantes `AppSpace.*` continuent à
/// fonctionner : elles sont conservées comme alias.
@immutable
class FaktSpacing {
  const FaktSpacing();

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
}

/// Échelle de rayons — un seul vocabulaire pour toutes les surfaces (cards,
/// boutons, hero, sheets). La valeur `pill` est utilisée pour les chips et le
/// FAB. Les anciennes constantes `AppRadius.*` continuent à fonctionner.
@immutable
class FaktRadii {
  const FaktRadii();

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
}

/// Durées d'animation standards. Pas d'animations gadgets : valeurs sobres
/// pour transitions d'écran, hero micro-interactions, et listes staggered.
@immutable
class FaktMotion {
  const FaktMotion();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 380);
  static const Duration sheet = Duration(milliseconds: 320);
}

/// Profondeur et ombres. Un seul vocabulaire — plus de `withValues(alpha: .18)`
/// éparpillés. Tous les chiffres utilisent les `FaktSpacing.*` pour rester
/// dans l'échelle.
@immutable
class FaktElevation {
  const FaktElevation();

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
}

/// Constantes de typographie display (utilisées avec `google_fonts`).
@immutable
class FaktTypeScale {
  const FaktTypeScale();

  /// Chiffres monumentaux (hero d'économie sur Dashboard, page Résultat).
  static const double displayLg = 96;
  static const double displayMd = 72;
  static const double displaySm = 56;

  /// Titres.
  static const double titleLg = 30;
  static const double titleMd = 22;
  static const double titleSm = 18;

  /// Sous-titres, libellés longs.
  static const double bodyLg = 16;
  static const double bodyMd = 14;
  static const double bodySm = 12;

  /// Eyebrows / micro-labels.
  static const double caption = 11;
  static const double micro = 10;
}
