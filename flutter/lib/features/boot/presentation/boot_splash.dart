import 'dart:async';

import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/fakt_ui.dart';

/// Écran de lancement de Fakt.
///
/// Rôle : couvrir le tout premier frame de l'app (le temps que Supabase, les
/// notifications et le thème se posent) et installer l'identité : un
/// **bordereau imprimé en négatif**. En-tête monospace, sceau, mot-symbole en
/// capitales espacées, filet tracé, pied de page.
///
/// Toujours à l'encre, quel que soit le thème : la transition avec l'écran
/// natif (`LaunchScreen`, `launch_background`) est continue, et le papier de
/// l'app apparaît comme une page qu'on tourne.
class FaktSplash extends StatefulWidget {
  const FaktSplash({super.key});

  @override
  State<FaktSplash> createState() => _FaktSplashState();
}

class _FaktSplashState extends State<FaktSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  );
  late final Animation<double> _meta = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, .3, curve: AppMotion.enter),
  );
  late final Animation<double> _seal = CurvedAnimation(
    parent: _c,
    curve: const Interval(.08, .5, curve: AppMotion.enter),
  );
  late final Animation<double> _word = CurvedAnimation(
    parent: _c,
    curve: const Interval(.22, .66, curve: AppMotion.enter),
  );
  late final Animation<double> _rule = CurvedAnimation(
    parent: _c,
    curve: const Interval(.34, .84, curve: AppMotion.emphasized),
  );
  late final Animation<double> _tag = CurvedAnimation(
    parent: _c,
    curve: const Interval(.48, .9, curve: AppMotion.enter),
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
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 26),
                  Opacity(
                    opacity: _meta.value,
                    child: Row(
                      children: [
                        Text(
                          'BORDEREAU',
                          style: context.mono(
                            size: 9,
                            weight: FontWeight.w700,
                            caps: true,
                            color: ink.muted,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'FAKT',
                          style: context.mono(
                            size: 9,
                            weight: FontWeight.w700,
                            caps: true,
                            color: ink.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Opacity(
                    opacity: _seal.value,
                    child: Transform.scale(
                      scale: .9 + .1 * _seal.value,
                      alignment: Alignment.centerLeft,
                      child: FaktStamp(size: 58, color: ink.primary),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Opacity(
                    opacity: _word.value,
                    child: Text.rich(
                      TextSpan(
                        style: context.mono(
                          size: 38,
                          weight: FontWeight.w700,
                          letterSpacing: 38 * .17,
                          color: ink.text,
                          height: 1,
                        ),
                        children: [
                          const TextSpan(text: 'FAKT'),
                          TextSpan(
                            text: '.',
                            style: TextStyle(color: ink.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Filet tracé : l'imprimé se construit sous les yeux.
                  Container(
                    height: 1,
                    width: 240 * _rule.value,
                    color: ink.text.withValues(alpha: .9),
                  ),
                  const SizedBox(height: 13),
                  Opacity(
                    opacity: _tag.value,
                    child: Text(
                      'SCAN · ANALYSE · ÉCONOMIE',
                      style: context.mono(
                        size: 9,
                        weight: FontWeight.w500,
                        caps: true,
                        color: ink.muted,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Opacity(
                    opacity: _meta.value,
                    child: Row(
                      children: [
                        Text(
                          'Bordereau de factures',
                          style: context.mono(
                            size: 8.5,
                            caps: true,
                            color: ink.muted2,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'v4.0',
                          style: context.mono(
                            size: 8.5,
                            caps: true,
                            color: ink.muted2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              );
            },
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
