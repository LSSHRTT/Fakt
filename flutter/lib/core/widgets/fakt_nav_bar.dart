import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Destination de la barre de navigation.
@immutable
class FaktNavDestination {
  const FaktNavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Pied de page de Fakt.
///
/// v5 : plus de pilule flottante avec bouton surélevé — c'est la signature de
/// toutes les néobanques. Ici, le pied de page est **imprimé** : un bandeau
/// d'action pleine largeur à l'encre (« Scanner une facture ») et quatre
/// onglets numérotés en monospace, séparés du contenu par un filet.
///
/// Le bandeau est l'unique action permanente du produit : elle ne bouge jamais
/// et ne recouvre rien, puisqu'elle occupe sa propre bande.
class FaktNavBar extends StatelessWidget {
  const FaktNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onScan,
    this.destinations = defaultDestinations,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onScan;
  final List<FaktNavDestination> destinations;

  static const List<FaktNavDestination> defaultDestinations = [
    FaktNavDestination(
      label: 'Accueil',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    FaktNavDestination(
      label: 'Budget',
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
    ),
    FaktNavDestination(
      label: 'Factures',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    FaktNavDestination(
      label: 'Réglages',
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
    ),
  ];

  /// Bandeau (44) + rangée d'onglets (≈ 58).
  static const double barHeight = 102;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final bandColor = theme.isDark ? theme.surfaceHigh : theme.text;
    final bandInk = theme.isDark ? theme.text : theme.canvas;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pressable(
          onTap: () {
            HapticFeedback.mediumImpact();
            onScan();
          },
          scale: 1,
          haptic: false,
          semanticLabel: 'Scanner une facture',
          child: Container(
            height: 44,
            width: double.infinity,
            color: bandColor,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.document_scanner_rounded,
                  size: 15,
                  color: bandInk,
                ),
                const SizedBox(width: 10),
                Text(
                  'SCANNER UNE FACTURE',
                  style: context.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    caps: true,
                    color: bandInk,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '→',
                  style: context.mono(size: 11, color: bandInk),
                ),
              ],
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: theme.canvas,
            border: Border(top: BorderSide(color: theme.border)),
          ),
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _NavItem(
                    destination: destinations[i],
                    active: currentIndex == i,
                    onTap: () {
                      if (currentIndex == i) return;
                      HapticFeedback.selectionClick();
                      onTap(i);
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.active,
    required this.onTap,
  });

  final FaktNavDestination destination;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final color = active ? theme.text : theme.muted2;

    return Semantics(
      button: true,
      selected: active,
      label: destination.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            // Filet d'onglet actif : 2 px vert, en haut de la case.
            border: Border(
              top: BorderSide(
                color: active ? theme.primary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          padding: const EdgeInsets.only(top: 9, bottom: 11),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                active ? destination.activeIcon : destination.icon,
                size: 18,
                color: color,
              ),
              const SizedBox(height: 4),
              Text(
                destination.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.mono(
                  size: 9,
                  weight: FontWeight.w700,
                  caps: true,
                  color: color,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
