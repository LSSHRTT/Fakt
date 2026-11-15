import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';

/// Placeholder de chargement.
///
/// Un seul passage de brillance (700 ms) plutôt qu'une boucle permanente :
/// c'est plus calme, et cela évite de maintenir un ticker actif sur un écran
/// qui attend le réseau. Désactivé si les animations sont réduites.
class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius,
  });

  /// Raccourci pour un bloc arrondi (carte).
  const Skeleton.block({
    super.key,
    this.height = 90,
    this.width = double.infinity,
  }) : borderRadius = null;

  final double width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.faktReduceMotion) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppRadius.sm);
    final base = theme.surfaceHigh;

    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = Curves.easeInOut.transform(_c.value);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment(-1.4 + 2.8 * t, 0),
              end: Alignment(-0.4 + 2.8 * t, 0),
              colors: [
                base,
                Color.lerp(base, theme.canvas, theme.isDark ? .35 : .55)!,
                base,
              ],
              stops: const [0, .5, 1],
            ),
          ),
        );
      },
    );
  }
}
