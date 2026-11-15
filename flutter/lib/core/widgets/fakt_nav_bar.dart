import 'dart:ui' show ImageFilter;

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

/// Navigation de Fakt — v6 : **dock flottant** en verre dépoli, quatre
/// destinations, et une pastille de scan qui flotte au-dessus, à droite.
///
/// Le dock est une capsule (rayon 28) séparée des bords : le contenu défile
/// derrière, flouté. L'onglet actif prend l'accent et un point lumineux ; la
/// pastille de scan est l'unique action permanente du produit, avec un anneau
/// qui pulse doucement (désactivé si les animations sont réduites).
///
/// Les écrans réservent [barHeight] en bas pour que rien ne passe dessous.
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

  /// Dock (68) + marge basse (14) + débord de la pastille de scan (≈ 78).
  static const double barHeight = 160;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 14 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _ScanFab(onScan: onScan),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: theme.isDark
                      ? theme.surface.withValues(alpha: .70)
                      : Colors.white.withValues(alpha: .82),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: theme.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withValues(
                        alpha: theme.isDark ? .45 : .10,
                      ),
                      blurRadius: 44,
                      offset: const Offset(0, 20),
                    ),
                  ],
                ),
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
            ),
          ),
        ],
      ),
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
    final color = active ? theme.primary : theme.muted;
    final reduce = context.faktReduceMotion;
    final d = reduce ? Duration.zero : AppMotion.standard;

    return Semantics(
      button: true,
      selected: active,
      label: destination.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 9, bottom: 11),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: active ? 1.06 : 1,
                duration: d,
                curve: AppMotion.enter,
                child: Icon(
                  active ? destination.activeIcon : destination.icon,
                  size: 21,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                destination.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.mono(
                  size: 9.5,
                  weight: FontWeight.w600,
                  color: color,
                  height: 1,
                  letterSpacing: .4,
                ),
              ),
              const SizedBox(height: 4),
              // Point lumineux sous l'onglet actif.
              AnimatedContainer(
                duration: d,
                curve: AppMotion.enter,
                width: active ? 4 : 0,
                height: active ? 4 : 0,
                decoration: BoxDecoration(
                  color: theme.primary,
                  shape: BoxShape.circle,
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: theme.primary.withValues(alpha: .8),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pastille de scan : dégradé menthe, halo coloré, anneau qui respire.
class _ScanFab extends StatefulWidget {
  const _ScanFab({required this.onScan});

  final VoidCallback onScan;

  @override
  State<_ScanFab> createState() => _ScanFabState();
}

class _ScanFabState extends State<_ScanFab>
    with SingleTickerProviderStateMixin {
  /// Trois respirations à l'ouverture, puis l'anneau se repose : aucune boucle
  /// infinie, donc aucune frame inutile et aucun test qui ne se stabilise pas.
  static const _cycles = 3;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  bool _started = false;
  int _done = 0;

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    if (_done >= _cycles) {
      _pulse.value = 0;
      return;
    }
    _done++;
    _pulse.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.faktReduceMotion) return;
    _pulse.addStatusListener(_onStatus);
    _pulse.forward();
  }

  @override
  void dispose() {
    _pulse.removeStatusListener(_onStatus);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Pressable(
      onTap: () {
        HapticFeedback.mediumImpact();
        widget.onScan();
      },
      scale: .92,
      haptic: false,
      borderRadius: BorderRadius.circular(30),
      semanticLabel: 'Scanner une facture',
      child: SizedBox(
        width: 72,
        height: 72,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final t = Curves.easeInOut.transform(_pulse.value);
                // 0 → 1 → 0 : l'anneau gonfle puis s'éteint.
                final wave = t < .5 ? t * 2 : (1 - t) * 2;
                return Opacity(
                  opacity: .5 * (1 - wave),
                  child: Transform.scale(
                    scale: 1 + .12 * wave,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.primary.withValues(alpha: .6),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppGradients.action(theme),
                boxShadow: AppShadows.glow(theme.primary),
              ),
              child: Icon(
                Icons.document_scanner_rounded,
                size: 25,
                color: theme.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
