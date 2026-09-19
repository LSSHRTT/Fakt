import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Panneau de verre dépoli (« frosted glass » iOS) partagé : [BackdropFilter]
/// + surface FORTEMENT translucide (le fond passe à travers) + hairline
/// lumineuse + liseré supérieur (le « bord de verre » signature iOS) +
/// ombre douce. Option [accent] : un blob flouté de la couleur d'accent est
/// posé SOUS le verre — à haute intensité, il colore tout le panneau comme
/// les panneaux teintés d'iOS.
///
/// L'app étant iOS-only, c'est le matériau de référence des cartes signature
/// (hero, teasers, réglages) : l'aura du [FaktBackground] reste visible à
/// travers. À réserver aux surfaces héros — répéter le flou sur chaque ligne
/// d'une longue liste coûterait du GPU pour rien.
///
/// Accessibilité : si `disableAnimations` / reduce-motion, le flou est
/// remplacé par une surface quasi opaque (même hiérarchie, aucun coût GPU).
class GlassPane extends StatelessWidget {
  const GlassPane({
    super.key,
    required this.child,
    this.radius = 24,
    this.tint,
    this.accent,
    this.borderColor,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;

  /// Teinte posée SUR le flou (défaut : `surface` du thème).
  final Color? tint;

  /// Couleur des blobs d'accent floutés sous le verre (optionnel).
  final Color? accent;

  /// Hairline spécifique (défaut : hairline blanche du verre).
  final Color? borderColor;

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    // Détection sombre/clair INFAILLIBLE : dérivée de la luminance du token
    // `canvas` réellement appliqué (et pas de `Theme.brightness`, qui peut
    // diverger de l'extension de thème).
    final dark = theme.canvas.computeLuminance() < .35;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final rr = BorderRadius.circular(radius);
    final base = tint ?? theme.surface;
    // Très translucide en verre, quasi opaque seulement en repli reduce-motion.
    final surfaceAlpha = reduceMotion ? (dark ? .92 : .95) : (dark ? .38 : .5);

    final pane = Container(
      decoration: BoxDecoration(
        color: base.withValues(alpha: surfaceAlpha),
        borderRadius: rr,
        border: Border.all(
          // Hairline blanche en sombre, encre en clair : sinon aucune
          // définition sur surface pâle (cartes « tout blanches »).
          color:
              borderColor ??
              (dark
                  ? Colors.white.withValues(alpha: .16)
                  : Colors.black.withValues(alpha: .07)),
        ),
      ),
      padding: padding,
      child: child,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: rr,
        boxShadow: [
          BoxShadow(
            color: theme.canvas.withValues(alpha: dark ? .35 : .12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: rr,
        child: Stack(
          children: [
            // Blobs d'accent sous le verre : grands et intenses — ils colorent
            // le panneau entier à travers le flou.
            if (accent != null)
              Positioned(
                top: -60,
                right: -40,
                child: _GlassBlob(color: accent!, size: 220, dark: dark),
              ),
            if (accent != null)
              Positioned(
                bottom: -70,
                left: -50,
                child: _GlassBlob(
                  color: accent!,
                  size: 190,
                  dark: dark,
                  alphaScale: .55,
                ),
              ),
            if (reduceMotion)
              pane
            else
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: pane,
              ),
            // Liseré supérieur : le bord de verre qui rend l'effet visible.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: radius + 22,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(radius),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: dark ? .09 : .14),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassBlob extends StatelessWidget {
  const _GlassBlob({
    required this.color,
    required this.size,
    required this.dark,
    this.alphaScale = 1,
  });

  final Color color;
  final double size;
  final bool dark;
  final double alphaScale;

  @override
  Widget build(BuildContext context) {
    final alpha = (dark ? .55 : .35) * alphaScale;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
        child: SizedBox.square(dimension: size),
      ),
    );
  }
}
