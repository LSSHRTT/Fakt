import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Barre d'onglets flottante en verre (réécriture complète).
///
/// Pipeline simple et auditable : SafeArea → Padding → ClipRRect →
/// BackdropFilter → surface teintée sombre (quasi opaque en sombre, verre
/// menthe translucide en clair) + hairline + ombre. Indicateur glissant
/// transform-only (`AnimatedPositioned`), icônes swap animées, badge
/// d'alertes sur Budget. Le notch central laisse la place au FAB Scan.
///
/// Les couleurs proviennent des tokens `FaktTheme` (`context.faktTheme`) :
/// surfaceHigh en sombre, surfaceLow en clair — aucune couleur « blanche »
/// fixe codée en dur sur la surface.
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

  static const double _height = 64;
  static const double _radius = 999;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    // Détection sombre/clair par luminance du token réel (pas de dépendance
    // au `Theme.brightness` natif).
    final dark = theme.canvas.computeLuminance() < .35;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(_radius);

    // Surface : ardoise quasi pleine en sombre (aucun chemin de blanchiment),
    // menthe translucide en clair.
    final surfaceColor = dark
        ? theme.surfaceHigh.withValues(alpha: .95)
        : theme.surfaceLow.withValues(alpha: .78);
    final borderColor = dark
        ? Colors.white.withValues(alpha: .16)
        : Colors.black.withValues(alpha: .1);

    final surface = Container(
      height: _height,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: radius,
        border: Border.all(color: borderColor),
      ),
      child: _NavContent(
        selectedIndex: selectedIndex,
        onTabSelected: onTabSelected,
        alertCount: alertCount,
        notchWidth: notchWidth,
        reduceMotion: reduceMotion,
        child: child,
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
                  color: theme.canvas.withValues(alpha: dark ? .4 : .14),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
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
                      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: surface,
                    ),
                  // Liseré supérieur — le « bord de verre » signature,
                  // cohérent avec les cartes GlassPane.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 20,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: dark ? .08 : .14),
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
          ),
        ),
      ),
    );
  }
}

/// Contenu de la barre : indicateur glissant + 4 onglets + notch scan.
class _NavContent extends StatelessWidget {
  const _NavContent({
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - notchWidth) / 4;
        return Stack(
          children: [
            // Indicateur actif (glisse entre les onglets, transform-only).
            AnimatedPositioned(
              left: _offset(selectedIndex, itemWidth) + 4,
              top: 6,
              bottom: 6,
              width: itemWidth - 8,
              duration: reduceMotion ? Duration.zero : AppMotion.standard,
              curve: AppMotion.enter,
              child: Container(
                decoration: BoxDecoration(
                  // Indicateur actif : glass-chips émeraude — tinte, hairline,
                  // halo doux et micro-liseré en haut pour le relief.
                  color: theme.primary.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(GlassNavBar._radius),
                  border: Border.all(
                    color: theme.primary.withValues(alpha: .35),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.primary.withValues(alpha: .22),
                      blurRadius: 14,
                      spreadRadius: -6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          theme.primary.withValues(alpha: .55),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Accueil',
                    selected: selectedIndex == 0,
                    reduceMotion: reduceMotion,
                    onTap: () => onTabSelected(0),
                  ),
                ),
                Expanded(
                  child: _NavItem(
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
                  child: _NavItem(
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    label: 'Factures',
                    selected: selectedIndex == 2,
                    reduceMotion: reduceMotion,
                    onTap: () => onTabSelected(2),
                  ),
                ),
                Expanded(
                  child: _NavItem(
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

/// Onglet : icône swap animée + libellé + badge, ping haptique via Pressable.
class _NavItem extends StatelessWidget {
  const _NavItem({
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
    final duration = reduceMotion ? Duration.zero : AppMotion.fast;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Pressable(
        onTap: onTap,
        scale: 0.96,
        haptic: !reduceMotion,
        borderRadius: BorderRadius.circular(GlassNavBar._radius),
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
                      child: FadeTransition(opacity: animation, child: child),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.danger,
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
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
