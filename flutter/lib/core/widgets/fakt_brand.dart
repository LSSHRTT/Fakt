import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';

/// Marque Fakt — v5 « Bordereau ».
///
/// La marque n'est plus une tuile d'app : c'est un **sceau** — un cercle en
/// pointillés, un « € » gravé. Il apparaît au lancement, sur le relevé et dans
/// les états vides : c'est le tampon du document, pas le logo d'un dashboard.

/// Sceau Fakt. `size` = diamètre. `tone` force une couleur (bronze Premium).
class FaktMark extends StatelessWidget {
  const FaktMark({super.key, this.size = 36, this.tone});

  final double size;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final base = tone ?? theme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: base.withValues(alpha: .75),
          width: size > 48 ? 1.4 : 1.1,
        ),
        color: base.withValues(alpha: theme.isDark ? .12 : .07),
      ),
      alignment: Alignment.center,
      child: Text(
        '€',
        style: TextStyle(
          color: base,
          fontSize: size * .44,
          fontWeight: FontWeight.w700,
          height: 1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Logo Fakt : le sceau, ou sa variante sobre pour les listes.
class FaktLogo extends StatelessWidget {
  const FaktLogo({super.key, this.size = 40, this.filled = true});

  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    if (filled) return FaktMark(size: size);
    final theme = context.faktTheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: theme.border),
      ),
      alignment: Alignment.center,
      child: Text(
        '€',
        style: TextStyle(
          color: theme.muted,
          fontSize: size * .42,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
    );
  }
}

/// Mot-symbole « FAKT. » — capitales monospace très espacées, point vert.
/// C'est l'écriture de l'en-tête imprimé, pas un logo d'application.
class FaktWordmark extends StatelessWidget {
  const FaktWordmark({super.key, this.fontSize = 18, this.alignRight = false});

  final double fontSize;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Text.rich(
      TextSpan(
        style: context.mono(
          size: fontSize,
          weight: FontWeight.w700,
          letterSpacing: fontSize * .17,
          color: theme.text,
          height: 1,
        ),
        children: [
          const TextSpan(text: 'FAKT'),
          TextSpan(
            text: '.',
            style: TextStyle(color: theme.primary),
          ),
        ],
      ),
      textAlign: alignRight ? TextAlign.right : TextAlign.left,
    );
  }
}

/// Pastille-glyphe : marqueur de catégorie ou d'action (avatar de ligne).
class FaktGlyphBadge extends StatelessWidget {
  const FaktGlyphBadge({
    super.key,
    this.size = 36,
    this.icon,
    this.color,
  });

  final double size;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final tint = color ?? theme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: tint.withValues(alpha: .38)),
        color: tint.withValues(alpha: theme.isDark ? .10 : .05),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * .5, color: tint)
          : Text(
              '€',
              style: TextStyle(
                color: tint,
                fontSize: size * .46,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
    );
  }
}
