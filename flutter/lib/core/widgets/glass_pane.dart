import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Bloc de verre de Fakt — la surface de base de la v6.
///
/// Nuit : un voile blanc à 5 % sur l'encre, un hairline, une ombre profonde.
/// Brume : une surface blanche pleine, un hairline, une ombre large et pâle.
/// Dans les deux cas, un reflet en arc (du coin haut-gauche) trace le bord
/// supérieur : c'est ce détail qui fait « verre » plutôt que « carte ».
///
/// `accent` teinte la surface (ambre pour Premium, menthe pour une économie,
/// corail pour une hausse). `shadow` pose l'ombre portée ; `blur` floute ce qui
/// passe derrière (réservé au dock, coûteux sinon).
class GlassPane extends StatelessWidget {
  const GlassPane({
    super.key,
    required this.child,
    this.radius = AppRadius.md,
    this.tint,
    this.accent,
    this.borderColor,
    this.padding = EdgeInsets.zero,
    this.shadow = false,
    this.blur = false,
  });

  final Widget child;
  final double radius;
  final Color? tint;
  final Color? accent;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  /// Ombre portée large et basse.
  final bool shadow;

  /// Floute l'arrière-plan (dock, feuilles). Coûteux : à n'utiliser que là.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final rr = BorderRadius.circular(radius);
    final edge =
        borderColor ??
        (accent != null ? accent!.withValues(alpha: .34) : theme.border);
    final fill = tint ?? theme.glass;

    Widget pane = DecoratedBox(
      decoration: BoxDecoration(
        color: accent == null
            ? fill
            : Color.alphaBlend(
                accent!.withValues(alpha: theme.isDark ? .09 : .05),
                fill,
              ),
        borderRadius: rr,
        border: Border.all(color: edge),
        boxShadow: shadow ? AppShadows.layered(theme) : null,
      ),
      child: Stack(
        children: [
          // Reflet du bord supérieur : un dégradé qui s'éteint en diagonale.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: rr,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: theme.isDark ? .07 : .55),
                      Colors.white.withValues(alpha: 0),
                    ],
                    stops: const [0, .42],
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );

    if (blur) {
      pane = ClipRRect(
        borderRadius: rr,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: pane,
        ),
      );
    }
    return pane;
  }
}
