import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Barre d'onglets flottante en verre givré (glassmorphism Apple-style).
///
/// Pipeline : `ClipRRect` (pill) → `BackdropFilter` (flou) → surface
/// translucide + hairline + ombre douce. Un indicateur teinté glisse
/// fluidement entre les onglets (`AnimatedPositioned`, transform-only,
/// 60 fps). Le notch central laisse la place au FAB Scan.
///
/// Performance : `RepaintBoundary` autour des couches animées/flou ; si
/// `MediaQuery.disableAnimationsOf` est vrai, le `BackdropFilter` est
/// remplacé par une surface opaque teintée (alpha plus élevé) et toutes
/// les durées tombent à zéro.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.alertCount,
    required this.notchWidth,
    required this.child,
  });

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final int alertCount;
  final double notchWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    const glass = FaktGlass.instance;
    // Détection sombre/clair INFAILLIBLE : dérivée de la luminance du token
    // `canvas` réellement appliqué (et pas de `Theme.brightness`, qui peut
    // diverger de l'extension de thème — une nav « blanche » en thème sombre
    // venait de cette divergence).
    final dark = theme.canvas.computeLuminance() < .35;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(glass.radius);

    // DIAGNOSTIC + correctif : en thème sombre, AUCUN chemin de blanchiment
    // n'est laissé ouvert — surface pleine, sans flou et sans alpha. Si la
    // barre apparaît encore blanche après ce build, c'est que l'app installée
    // n'exécute pas ce code.
    final surface = Container(
      height: glass.height,
      decoration: BoxDecoration(
        color: dark
            ? theme.surfaceHigh
            : theme.surfaceLow.withValues(alpha: .78),
        borderRadius: radius,
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: .16)
              : Colors.black.withValues(alpha: .1),
        ),
      ),
      child: _GlassNavBarContent(
        selectedIndex: selectedIndex,
        onTabSelected: onTabSelected,
        alertCount: alertCount,
        notchWidth: notchWidth,
        reduceMotion: reduceMotion,
        child: child,
      ),
    );

    if (dark) {
      // Mode sombre : surface pleine, pas de flou, pas d'ombre diffuse.
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: ClipRRect(borderRadius: radius, child: surface),
        ),
      );
    }

    // Liseré supérieur — le « bord de verre » signature, identique aux cartes.
    final sheen = Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 22,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(glass.radius),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: dark ? .08 : .1),
                Colors.white.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: theme.canvas.withValues(alpha: .28),
                  blurRadius: theme.elevation.floatingBlur,
                  offset: theme.elevation.floatingOffset,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  if (reduceMotion)
                    surface
                  else
                    BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: glass.blurSigma,
                        sigmaY: glass.blurSigma,
                      ),
                      child: surface,
                    ),
                  sheen,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Contenu de la barre : indicateur glissant + 4 onglets + notch.
class _GlassNavBarContent extends StatelessWidget {
  const _GlassNavBarContent({
    required this.selectedIndex,
    required this.onTabSelected,
    required this.alertCount,
    required this.notchWidth,
    required this.reduceMotion,
    required this.child,
  });

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final int alertCount;
  final double notchWidth;
  final bool reduceMotion;
  final Widget child;

  double _offset(int index, double itemWidth) =>
      index < 2 ? index * itemWidth : notchWidth + index * itemWidth;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    const glass = FaktGlass.instance;
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - notchWidth) / 4;
        return Stack(
          children: [
            // Indicateur actif : glisse entre les onglets (transform-only).
            RepaintBoundary(
              child: AnimatedPositioned(
                left: _offset(selectedIndex, itemWidth) + 4,
                top: 6,
                bottom: 6,
                width: itemWidth - 8,
                duration:
                    reduceMotion ? Duration.zero : theme.motion.medium,
                curve: AppMotion.enter,
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.primary.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(glass.radius),
                    border: Border.all(
                      color: theme.primary.withValues(alpha: .32),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.primary.withValues(alpha: .22),
                        blurRadius: 16,
                        spreadRadius: -6,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _GlassNavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Accueil',
                    selected: selectedIndex == 0,
                    reduceMotion: reduceMotion,
                    onTap: () => onTabSelected(0),
                  ),
                ),
                Expanded(
                  child: _GlassNavItem(
                    icon: Icons.account_balance_wallet_outlined,
                    activeIcon: Icons.account_balance_wallet_rounded,
                    label: 'Budget',
                    selected: selectedIndex == 1,
                    badge: alertCount,
                    reduceMotion: reduceMotion,
                    onTap: () => onTabSelected(1),
                  ),
                ),
                SizedBox(width: notchWidth, child: child),
                Expanded(
                  child: _GlassNavItem(
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    label: 'Factures',
                    selected: selectedIndex == 2,
                    reduceMotion: reduceMotion,
                    onTap: () => onTabSelected(2),
                  ),
                ),
                Expanded(
                  child: _GlassNavItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Profil',
                    selected: selectedIndex == 3,
                    reduceMotion: reduceMotion,
                    onTap: () => onTabSelected(3),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Onglet en verre : scale 0.96 à la pression (Pressable), swap d'icône
/// animé outlined → filled, badge alertes, Semantics(button/selected).
class _GlassNavItem extends StatelessWidget {
  const _GlassNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.reduceMotion,
    this.badge = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badge;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final color = selected ? theme.primary : theme.muted;
    final duration = reduceMotion ? Duration.zero : theme.motion.fast;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Pressable(
        onTap: onTap,
        scale: 0.96,
        haptic: !reduceMotion,
        borderRadius: BorderRadius.circular(FaktGlass.instance.radius),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: AppMotion.enter,
                    switchOutCurve: AppMotion.exit,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                    ),
                    child: Icon(
                      selected ? activeIcon : icon,
                      key: ValueKey<Object>(selected ? activeIcon : icon),
                      color: color,
                      size: 22,
                    ),
                  ),
                  if (badge > 0)
                    Positioned(
                      right: -9,
                      top: -5,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 16),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.danger,
                          borderRadius:
                              BorderRadius.circular(theme.radii.pill),
                        ),
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: duration,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                  letterSpacing: .1,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
