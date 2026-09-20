import 'package:flutter/material.dart';
import 'package:fakt/core/theme/app_theme.dart';

/// Marque Fakt : wordmark typographique + badge glyph « € ».
/// Direction « moderne blanc/vert » (2026-09-20) : aplats francs, un seul
/// accent émeraude, aucune décoration gratuite. La mascotte, les effets de glow
/// et les confettis ont été retirés pour une identité sobre et scalable.

/// Logo Fakt : glyph « € » dans un carré arrondi émeraude.
/// En `filled`, la marque s'affiche en aplat (vert de marque + glyph clair) :
/// une signature franche, lisible à toutes les tailles. Sinon, la tuile reste
/// sobre (surface + hairline) pour les usages en liste.
class FaktLogo extends StatelessWidget {
  final double size;
  final bool filled;
  const FaktLogo({super.key, this.size = 40, this.filled = true});

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final fg = filled ? theme.onPrimary : theme.text;
    final bg = filled ? theme.primary : theme.surfaceHigh;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * .28),
        border: filled ? null : Border.all(color: theme.border),
      ),
      alignment: Alignment.center,
      child: Text(
        '€',
        style: TextStyle(
          color: fg,
          fontSize: size * .52,
          fontWeight: FontWeight.w900,
          height: 1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Mot-symbole « Fakt » avec un point émeraude.
class FaktWordmark extends StatelessWidget {
  final double fontSize;
  final bool alignRight;
  const FaktWordmark({super.key, this.fontSize = 22, this.alignRight = false});
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -.6,
          color: theme.text,
        ),
        children: [
          const TextSpan(text: 'Fakt'),
          TextSpan(
            text: '.',
            style: TextStyle(color: theme.primary),
          ),
        ],
      ),
    );
  }
}

/// En-tête de marque. Logo + wordmark + badge de statut (optionnel) + action
/// à droite (optionnelle, ex. notifications). Cohérent sur tous les écrans.
class FaktBrandHeader extends StatelessWidget {
  const FaktBrandHeader({
    super.key,
    this.onAction,
    this.actionIcon = Icons.account_circle_outlined,
    this.actionTooltip = 'Ouvrir ton espace',
    this.status,
    this.badge = 0,
    this.trailing,
  });

  final VoidCallback? onAction;
  final IconData actionIcon;
  final String actionTooltip;
  final String? status;
  final int badge;

  /// Slot optionnel entre le statut et l'action (ex. badge Premium).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            FaktLogo(size: 36),
            const SizedBox(width: 11),
            FaktWordmark(fontSize: 21),
            if (status != null) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.surfaceHigh,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: theme.border),
                ),
                child: Text(
                  status!,
                  style: TextStyle(
                    color: theme.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .6,
                  ),
                ),
              ),
            ],
            const Spacer(),
            if (trailing != null) ...[trailing!, const SizedBox(width: 8)],
            if (onAction != null)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    tooltip: actionTooltip,
                    onPressed: onAction,
                    icon: Icon(actionIcon, color: theme.textSoft),
                  ),
                  if (badge > 0)
                    Positioned(
                      right: 4,
                      top: 5,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 16),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.danger,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Avatar « € » compact, utilisé dans les listes et notifications.
class FaktGlyphBadge extends StatelessWidget {
  final double size;
  final IconData? icon;
  const FaktGlyphBadge({super.key, this.size = 36, this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .28),
        color: theme.primary.withValues(alpha: .12),
        border: Border.all(color: theme.border),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * .48, color: theme.primary)
          : Text(
              '€',
              style: TextStyle(
                color: theme.primary,
                fontSize: size * .48,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
    );
  }
}
