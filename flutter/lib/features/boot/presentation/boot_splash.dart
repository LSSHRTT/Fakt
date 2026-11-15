import 'dart:async';

import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/fakt_brand.dart';

/// Écran de lancement de Fakt — v6 « Nuit ».
///
/// Rôle : couvrir le tout premier frame de l'app (le temps que Supabase, les
/// notifications et le thème se posent) et installer l'identité : le fond encre,
/// trois nappes de couleur, la tuile de marque, le mot-symbole et une barre de
/// progression lumineuse.
///
/// Toujours en Nuit, quel que soit le thème choisi : la transition avec l'écran
/// natif (`LaunchScreen`, `launch_background`) est continue, et les deux
/// directions démarrent depuis la même obscurité.
class FaktSplash extends StatefulWidget {
  const FaktSplash({super.key});

  @override
  State<FaktSplash> createState() => _FaktSplashState();
}

class _FaktSplashState extends State<FaktSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  );
  late final Animation<double> _orbs = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, .55, curve: AppMotion.enter),
  );
  late final Animation<double> _tile = CurvedAnimation(
    parent: _c,
    curve: const Interval(.06, .46, curve: Curves.easeOutBack),
  );
  late final Animation<double> _word = CurvedAnimation(
    parent: _c,
    curve: const Interval(.20, .58, curve: AppMotion.enter),
  );
  late final Animation<double> _tag = CurvedAnimation(
    parent: _c,
    curve: const Interval(.32, .68, curve: AppMotion.enter),
  );
  late final Animation<double> _bar = CurvedAnimation(
    parent: _c,
    curve: const Interval(.24, .92, curve: AppMotion.reel),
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
    const ink = FaktTheme.dark;

    return ColoredBox(
      color: ink.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _orbs,
            builder: (context, _) =>
                Opacity(opacity: _orbs.value, child: const _SplashOrbs()),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Tuile de marque : elle arrive en rebond, puis se pose.
                    Opacity(
                      opacity: _tile.value.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: .84 + .16 * _tile.value,
                        child: const FaktMark(size: 86),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Opacity(
                      opacity: _word.value,
                      child: Transform.translate(
                        offset: Offset(0, 10 * (1 - _word.value)),
                        child: const FaktWordmark(fontSize: 30),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Opacity(
                      opacity: _tag.value,
                      child: Text(
                        'SCAN · ANALYSE · ÉCONOMIE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.2,
                          color: ink.muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 34),
                    Opacity(
                      opacity: _tag.value,
                      child: SizedBox(
                        width: 92,
                        height: 2,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: ColoredBox(
                                  color: Colors.white.withValues(alpha: .12),
                                ),
                              ),
                              FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: _bar.value.clamp(0.0, 1.0),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: AppGradients.action(ink),
                                    boxShadow: AppShadows.glow(ink.primary),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Trois nappes de couleur du lancement : menthe, teal, amande.
class _SplashOrbs extends StatelessWidget {
  const _SplashOrbs();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        _SplashOrb(
          color: AppColors.mint,
          size: 260,
          alignment: Alignment(-1.0, -1.0),
          opacity: .20,
        ),
        _SplashOrb(
          color: AppColors.teal,
          size: 240,
          alignment: Alignment(1.0, 1.0),
          opacity: .16,
        ),
        _SplashOrb(
          color: AppColors.plum,
          size: 200,
          alignment: Alignment(1.1, -.7),
          opacity: .10,
        ),
      ],
    );
  }
}

class _SplashOrb extends StatelessWidget {
  const _SplashOrb({
    required this.color,
    required this.size,
    required this.alignment,
    required this.opacity,
  });

  final Color color;
  final double size;
  final Alignment alignment;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: opacity * .3),
                color.withValues(alpha: 0),
              ],
              stops: const [0, .5, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// Garde de démarrage : affiche [FaktSplash] par-dessus l'application, puis le
/// retire en fondu. L'app est construite dessous dès le premier frame : aucun
/// écran vide n'apparaît quand le lancement s'efface.
class FaktBoot extends StatefulWidget {
  const FaktBoot({
    super.key,
    required this.child,
    this.holdFor = const Duration(milliseconds: 1200),
  });

  final Widget child;

  /// Durée minimale d'affichage (le temps que les services se posent).
  final Duration holdFor;

  @override
  State<FaktBoot> createState() => _FaktBootState();
}

class _FaktBootState extends State<FaktBoot> {
  Timer? _timer;
  bool _scheduled = false;
  bool _visible = true;
  bool _splashMounted = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduled) return;
    _scheduled = true;
    final hold = context.faktReduceMotion
        ? const Duration(milliseconds: 240)
        : widget.holdFor;
    _timer = Timer(hold, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fadeDuration = context.faktReduceMotion
        ? Duration.zero
        : AppMotion.slow;

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_splashMounted)
          AbsorbPointer(
            child: AnimatedOpacity(
              opacity: _visible ? 1 : 0,
              duration: fadeDuration,
              curve: AppMotion.enter,
              onEnd: () {
                if (!_visible && mounted) {
                  setState(() => _splashMounted = false);
                }
              },
              child: const FaktSplash(),
            ),
          ),
      ],
    );
  }
}
