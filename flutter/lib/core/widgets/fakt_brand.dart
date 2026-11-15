import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';

/// Marque Fakt — v6 « Nuit / Brume ».
///
/// La marque est une **tuile** : un « € » dans un carré arrondi, dégradé menthe
/// → teal, halo coloré dessous. Elle apparaît au lancement, en tête de compte et
/// dans les états vides. Le mot-symbole est en Manrope 700, serré, le point en
/// dégradé.

/// Tuile Fakt. `size` = côté. `tone` force une couleur (ambre Premium).
class FaktMark extends StatelessWidget {
  const FaktMark({super.key, this.size = 36, this.tone});

  final double size;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final forced = tone;
    final gradient = forced == null
        ? AppGradients.brand()
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(forced, Colors.white, .32)!, forced],
          );
    final glow = forced ?? theme.mint;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .32),
        gradient: gradient,
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: theme.isDark ? .45 : .30),
            blurRadius: size * .55,
            offset: Offset(0, size * .2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        '€',
        style: context.mono(
          size: size * .46,
          weight: FontWeight.w700,
          color: const Color(0xFF04140E),
          height: 1,
          letterSpacing: -size * .02,
        ),
      ),
    );
  }
}

/// Logo Fakt : la tuile, ou sa variante sobre pour les listes.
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
        borderRadius: BorderRadius.circular(size * .32),
        border: Border.all(color: theme.border),
      ),
      alignment: Alignment.center,
      child: Text(
        '€',
        style: context.mono(
          size: size * .42,
          weight: FontWeight.w600,
          color: theme.muted,
          height: 1,
        ),
      ),
    );
  }
}

/// Mot-symbole « Fakt. » — Manrope 700, serré, point en dégradé.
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
          letterSpacing: fontSize * -.05,
          color: theme.text,
          height: 1,
        ),
        children: [
          const TextSpan(text: 'Fakt'),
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
        borderRadius: BorderRadius.circular(size * .35),
        border: Border.all(color: tint.withValues(alpha: .30)),
        color: tint.withValues(alpha: theme.isDark ? .12 : .08),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * .5, color: tint)
          : Text(
              '€',
              style: context.mono(
                size: size * .46,
                weight: FontWeight.w700,
                color: tint,
                height: 1,
              ),
            ),
    );
  }
}
