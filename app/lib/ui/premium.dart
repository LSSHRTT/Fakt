import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'app_icons.dart';

/// Vrai si l'utilisateur a demandé de réduire les animations (iOS).
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Contrôleur en boucle, arrêté quand « Réduire les animations » est actif.
mixin _Looping<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController loop = AnimationController(vsync: this, duration: loopDuration);
  Duration get loopDuration;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      loop.stop();
    } else if (!loop.isAnimating) {
      loop.repeat();
    }
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}

// ───────────────────────────── Reflet qui balaie ─────────────────────────────

/// Un reflet lumineux traverse la surface en diagonale, toutes les [every].
class ShimmerSweep extends StatefulWidget {
  const ShimmerSweep({super.key, required this.child, this.every = const Duration(milliseconds: 4200), this.radius = 28});

  final Widget child;
  final Duration every;
  final double radius;

  @override
  State<ShimmerSweep> createState() => _ShimmerSweepState();
}

class _ShimmerSweepState extends State<ShimmerSweep> with SingleTickerProviderStateMixin, _Looping {
  @override
  Duration get loopDuration => widget.every;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough, // l'enfant garde toute la largeur reçue
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: AnimatedBuilder(
                animation: loop,
                builder: (context, _) {
                  // Le reflet ne passe que pendant le premier quart du cycle.
                  final t = (loop.value / .28).clamp(0.0, 1.0);
                  if (t >= 1 || t <= 0) return const SizedBox.shrink();
                  final x = -1.6 + 3.2 * Curves.easeInOutCubic.transform(t);
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(x - .5, -1),
                        end: Alignment(x + .5, 1),
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: .13),
                          Colors.white.withValues(alpha: 0),
                        ],
                        stops: const [.35, .5, .65],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────── Halos vivants ─────────────────────────────

/// Trois halos colorés qui dérivent lentement derrière un contenu (carte héros).
class LiveBlobs extends StatefulWidget {
  const LiveBlobs({super.key, required this.child, this.colors = const [AppColors.green, AppColors.cyan, AppColors.greenLight]});

  final Widget child;
  final List<Color> colors;

  @override
  State<LiveBlobs> createState() => _LiveBlobsState();
}

class _LiveBlobsState extends State<LiveBlobs> with SingleTickerProviderStateMixin, _Looping {
  @override
  Duration get loopDuration => const Duration(seconds: 14);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough, // l'enfant garde toute la largeur reçue
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: loop,
              builder: (context, _) => CustomPaint(painter: _BlobPainter(loop.value, widget.colors)),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter(this.t, this.colors);
  final double t;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final a = t * 2 * math.pi;
    final centers = [
      Offset(size.width * (.82 + .10 * math.cos(a)), size.height * (.15 + .12 * math.sin(a))),
      Offset(size.width * (.15 + .12 * math.sin(a + 2)), size.height * (.95 + .10 * math.cos(a + 1))),
      Offset(size.width * (.55 + .18 * math.cos(a + 4)), size.height * (.55 + .15 * math.sin(a + 3))),
    ];
    for (var i = 0; i < centers.length; i++) {
      final r = size.shortestSide * (i == 2 ? .55 : .75);
      final paint = Paint()
        ..shader = RadialGradient(colors: [
          colors[i % colors.length].withValues(alpha: i == 2 ? .10 : .22),
          colors[i % colors.length].withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: centers[i], radius: r));
      canvas.drawCircle(centers[i], r, paint);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.t != t;
}

// ───────────────────────────── Rayon de scan ─────────────────────────────

/// Une ligne lumineuse descend et remonte sur la surface (bouton Scanner).
class ScanBeam extends StatefulWidget {
  const ScanBeam({super.key, required this.child, this.radius = 24, this.color = Colors.white});

  final Widget child;
  final double radius;
  final Color color;

  @override
  State<ScanBeam> createState() => _ScanBeamState();
}

class _ScanBeamState extends State<ScanBeam> with SingleTickerProviderStateMixin, _Looping {
  @override
  Duration get loopDuration => const Duration(milliseconds: 2600);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough, // l'enfant garde toute la largeur reçue
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: AnimatedBuilder(
                animation: loop,
                builder: (context, _) {
                  final v = Curves.easeInOutSine.transform(loop.value < .5 ? loop.value * 2 : 2 - loop.value * 2);
                  return Align(
                    alignment: Alignment(0, -1 + 2 * v),
                    child: Container(
                      height: 26,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            widget.color.withValues(alpha: 0),
                            widget.color.withValues(alpha: .28),
                            widget.color.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────── Icône qui change ─────────────────────────────

/// Fait défiler des icônes avec un léger rebond (bouton Chercher : mobile, box, énergie…).
class CyclingIcon extends StatefulWidget {
  const CyclingIcon({super.key, required this.icons, this.size = 21, this.color = AppColors.greenLight});

  final List<AppIconData> icons;
  final double size;
  final Color color;

  @override
  State<CyclingIcon> createState() => _CyclingIconState();
}

class _CyclingIconState extends State<CyclingIcon> {
  int _i = 0;
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  Future<void> _tick() async {
    while (_alive) {
      await Future<void>.delayed(const Duration(milliseconds: 1700));
      if (!_alive || !mounted) return;
      if (reduceMotion(context)) continue;
      setState(() => _i = (_i + 1) % widget.icons.length);
    }
  }

  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: anim,
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: AppIcon(widget.icons[_i], key: ValueKey(_i), size: widget.size, color: widget.color),
    );
  }
}

// ───────────────────────────── Radar de recherche ─────────────────────────────

/// Radar qui balaie pendant la recherche des offres.
class RadarLoader extends StatefulWidget {
  const RadarLoader({super.key, this.size = 180});

  final double size;

  @override
  State<RadarLoader> createState() => _RadarLoaderState();
}

class _RadarLoaderState extends State<RadarLoader> with SingleTickerProviderStateMixin, _Looping {
  @override
  Duration get loopDuration => const Duration(milliseconds: 1800);

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: loop,
        builder: (context, _) => CustomPaint(painter: _RadarPainter(loop.value)),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.green.withValues(alpha: .25);
    for (final f in [.35, .65, 1.0]) {
      canvas.drawCircle(c, r * f, ring);
    }
    final sweep = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: GradientRotation(t * math.pi * 2),
        colors: [
          AppColors.green.withValues(alpha: 0),
          AppColors.green.withValues(alpha: 0),
          AppColors.greenLight.withValues(alpha: .55),
        ],
        stops: const [0, .7, 1],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, sweep);
    // Points « trouvés » qui s'allument au passage du faisceau.
    final rnd = math.Random(7);
    for (var i = 0; i < 7; i++) {
      final ang = rnd.nextDouble() * math.pi * 2;
      final dist = r * (.25 + .7 * rnd.nextDouble());
      final head = (t * math.pi * 2) % (math.pi * 2);
      var diff = (head - ang) % (math.pi * 2);
      if (diff < 0) diff += math.pi * 2;
      final glow = (1 - diff / (math.pi * 1.2)).clamp(0.0, 1.0);
      final p = c + Offset(math.cos(ang), math.sin(ang)) * dist;
      canvas.drawCircle(p, 3 + 3 * glow, Paint()..color = AppColors.greenLight.withValues(alpha: .25 + .75 * glow));
    }
    canvas.drawCircle(c, 5, Paint()..color = AppColors.greenLight);
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t;
}

// ───────────────────────────── Apparition « focus » ─────────────────────────────

/// Apparition premium : le contenu passe du flou au net en montant et en grossissant.
class FocusIn extends StatefulWidget {
  const FocusIn({super.key, required this.child, this.delay = Duration.zero, this.offset = 28});

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<FocusIn> createState() => _FocusInState();
}

class _FocusInState extends State<FocusIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 850));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
      return;
    }
    Future<void>.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final v = Curves.easeOutCubic.transform(_c.value);
        final s = Curves.easeOutBack.transform(_c.value);
        final blur = (1 - v) * 14;
        Widget w = Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, (1 - v) * widget.offset),
            child: Transform.scale(scale: .94 + .06 * s, child: child),
          ),
        );
        if (blur > .3) w = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: w);
        return w;
      },
    );
  }
}

/// Vibration légère de « succès » (résultat trouvé).
void successHaptic() => HapticFeedback.mediumImpact();
