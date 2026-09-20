import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Panneau moderne avec effet verre subtil et ombres douces.
/// Design épuré inspiré de Linear/Vercel : translucidité maîtrisée,
/// bordures nettes, ombres colorées subtiles.
///
/// Usage : cartes hero, teasers premium, panneaux flottants.
/// Pour les listes denses, préférer des surfaces opaques.
class GlassPane extends StatelessWidget {
  const GlassPane({
    super.key,
    required this.child,
    this.radius = 16,
    this.tint,
    this.accent,
    this.borderColor,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;
  final Color? tint;
  final Color? accent;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final dark = theme.canvas.computeLuminance() < .35;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final rr = BorderRadius.circular(radius);
    final base = tint ?? theme.surface;

    // Translucidité subtile : 85% opaque en clair, 75% en sombre
    final surfaceAlpha = reduceMotion ? .95 : (dark ? .75 : .85);

    final pane = Container(
      decoration: BoxDecoration(
        color: base.withValues(alpha: surfaceAlpha),
        borderRadius: rr,
        border: Border.all(
          color: borderColor ?? theme.border.withValues(alpha: dark ? .3 : .6),
          width: 1.5,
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
            color: theme.canvas.withValues(alpha: dark ? .25 : .08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          if (accent != null)
            BoxShadow(
              color: accent!.withValues(alpha: .15),
              blurRadius: 24,
              spreadRadius: -4,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: rr,
        child: reduceMotion
            ? pane
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: pane,
              ),
      ),
    );
  }
}
