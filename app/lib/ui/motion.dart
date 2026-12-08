import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'app_icons.dart';

/// Boîte à outils d'animation MyFakt : fond « aurore », boutons qui
/// s'enfoncent, transitions de pages, compteurs, squelettes, confettis.

// ─────────────────────────── Fond aurore ───────────────────────────

/// Aurore boréale : de vrais rideaux de lumière verte, dessinés par le GPU
/// (shaders/aurora.frag, le même dessin que le ciel du site). Si le shader
/// ne se charge pas, on garde l'ancien dessin en voiles flous.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child, this.intensity = 1});

  final Widget child;
  final double intensity;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground> with TickerProviderStateMixin {
  static Future<ui.FragmentProgram?>? _program;

  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier(12);
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) => _time.value = 12 + elapsed.inMilliseconds / 1000);
    _program ??= ui.FragmentProgram.fromAsset('shaders/aurora.frag').then<ui.FragmentProgram?>((p) => p).catchError((_) => null);
    _program!.then((p) {
      if (!mounted || p == null) return;
      setState(() => _shader = p.fragmentShader());
      _syncMotion();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  /// « Réduire les animations » : l'aurore se fige.
  void _syncMotion() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      if (_ticker.isActive) _ticker.stop();
      _controller.stop();
    } else {
      if (_shader != null && !_ticker.isActive) _ticker.start();
      if (_shader == null && !_controller.isAnimating) _controller.repeat();
      if (_shader != null) _controller.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    _shader?.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.background)),
        Positioned.fill(
          child: RepaintBoundary(
            child: shader != null
                ? CustomPaint(painter: _AuroraShaderPainter(shader, _time, widget.intensity))
                : CustomPaint(painter: _AuroraPainter(_controller, widget.intensity)),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AuroraShaderPainter extends CustomPainter {
  _AuroraShaderPainter(this.shader, this.time, this.intensity) : super(repaint: time);

  final ui.FragmentShader shader;
  final ValueNotifier<double> time;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, time.value)
      ..setFloat(3, intensity);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _AuroraShaderPainter old) => old.shader != shader || old.intensity != intensity;
}

/// Aurore boréale : nuit presque noire, voiles verts en diagonale qui
/// ondulent, un soupçon de blanc et des étoiles qui scintillent.
class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.animation, this.intensity) : super(repaint: animation);

  final Animation<double> animation;
  final double intensity;

  static final List<_Star> _stars = () {
    final r = math.Random(7);
    return List.generate(140, (_) => _Star(r));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Ciel : noir, à peine vert vers le milieu.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF010302), Color(0xFF03110A), Color(0xFF010302)],
        ).createShader(rect),
    );

    final t = animation.value * 2 * math.pi;
    final diagonal = math.sqrt(size.width * size.width + size.height * size.height);

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-.55); // les voiles montent du bas-gauche vers le haut-droite

    // Un voile = large bande floue, dégradé transparent → vert → transparent.
    void veil({
      required double y,
      required double thickness,
      required Color color,
      double blur = 70,
      double sway = 0,
    }) {
      final h = size.height * thickness;
      final top = y * size.height + sway - h / 2;
      final band = Rect.fromLTWH(-diagonal, top, diagonal * 2, h);
      canvas.drawRect(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0),
              color.withValues(alpha: (color.a * intensity).clamp(0, 1)),
              color.withValues(alpha: 0),
            ],
          ).createShader(band)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      );
    }

    final s = size.height;
    veil(y: -.12, thickness: .55, color: const Color(0x7A0B7A22), sway: math.sin(t) * s * .04);
    veil(y: .1, thickness: .3, color: const Color(0x9916A034), blur: 50, sway: math.sin(t * 2 + 1) * s * .03);
    veil(y: .26, thickness: .42, color: const Color(0x660E8A2A), sway: math.cos(t) * s * .05);
    // Fins rideaux plus clairs + un voile blanc très léger.
    veil(y: .02, thickness: .06, color: const Color(0x5534D399), blur: 24, sway: math.sin(t * 3) * s * .02);
    veil(y: .18, thickness: .05, color: const Color(0x14FFFFFF), blur: 30, sway: math.cos(t * 2) * s * .02);
    canvas.restore();

    // Vignette : les bords retombent dans le noir.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.1, -.2),
          radius: 1.1,
          colors: [Colors.transparent, Colors.black.withValues(alpha: .65)],
        ).createShader(rect),
    );

    // Étoiles.
    for (final star in _stars) {
      final twinkle = .35 + .65 * (.5 + .5 * math.sin(t * star.speed + star.phase));
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.radius,
        Paint()..color = Colors.white.withValues(alpha: twinkle * star.brightness),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) => oldDelegate.intensity != intensity;
}

class _Star {
  _Star(math.Random r)
      : x = r.nextDouble(),
        y = r.nextDouble(),
        radius = r.nextDouble() < .9 ? .5 + r.nextDouble() * .6 : 1.2 + r.nextDouble() * .6,
        brightness = .35 + r.nextDouble() * .65,
        speed = (1 + r.nextInt(5)).toDouble(),
        phase = r.nextDouble() * 2 * math.pi;

  final double x;
  final double y;
  final double radius;
  final double brightness;
  final double speed; // entier : la boucle de l'animation reste sans saut
  final double phase;
}

// ─────────────────────────── Interactions ───────────────────────────

/// Rend n'importe quel widget « pressable » : il s'enfonce puis rebondit,
/// avec un léger retour haptique.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = .96,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (widget.onTap == null || _down == value) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: Duration(milliseconds: _down ? 90 : 260),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

/// Bouton principal en dégradé, avec reflet qui balaie la surface.
class GradientButton extends StatefulWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.busy = false,
    this.success = false,
  });

  final String label;
  final VoidCallback? onTap;
  final AppIconData? icon;
  final bool busy;

  /// L'action a réussi : le contenu se transforme en coche (retour immédiat).
  final bool success;

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> with SingleTickerProviderStateMixin {
  late final AnimationController _shine =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null && !widget.busy && !widget.success;
    return Pressable(
      onTap: enabled ? widget.onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: widget.onTap == null ? .45 : 1,
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: AppGradients.primary,
            boxShadow: [
              BoxShadow(
                color: AppColors.green.withValues(alpha: .35),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Reflet qui traverse le bouton.
                AnimatedBuilder(
                  animation: _shine,
                  builder: (context, _) {
                    final x = -1.6 + 3.2 * Curves.easeInOut.transform((_shine.value * 1.6).clamp(0, 1));
                    return Positioned.fill(
                      child: Transform.translate(
                        offset: Offset(x * 140, 0),
                        child: Transform.rotate(
                          angle: .35,
                          child: Center(
                            child: Container(
                              width: 36,
                              height: 120,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0),
                                    Colors.white.withValues(alpha: .35),
                                    Colors.white.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.elasticOut,
                  transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                  child: widget.success
                      ? Container(
                          key: const ValueKey('success'),
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(color: AppColors.background, shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: const AppIcon(AppIcons.check, size: 20, color: AppColors.greenLight, strokeWidth: 2.6),
                        )
                      : widget.busy
                      ? const SizedBox(
                          key: ValueKey('busy'),
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.6, color: AppColors.background),
                        )
                      : Row(
                          key: ValueKey(widget.label),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.icon != null) ...[
                              AppIcon(widget.icon!, color: AppColors.background, size: 22),
                              const SizedBox(width: 10),
                            ],
                            Text(
                              widget.label,
                              style: const TextStyle(
                                color: AppColors.background,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.2,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bordure en dégradé qui tourne autour de la carte.
class SpinningBorder extends StatefulWidget {
  const SpinningBorder({super.key, required this.child, this.radius = 28});

  final Widget child;
  final double radius;

  @override
  State<SpinningBorder> createState() => _SpinningBorderState();
}

class _SpinningBorderState extends State<SpinningBorder> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Container(
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: SweepGradient(
            transform: GradientRotation(_controller.value * 2 * math.pi),
            colors: [
              AppColors.green.withValues(alpha: .9),
              AppColors.green.withValues(alpha: .05),
              const Color(0xFF22D3EE).withValues(alpha: .5),
              AppColors.green.withValues(alpha: .05),
              AppColors.green.withValues(alpha: .9),
            ],
          ),
        ),
        child: child,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius - 1.5),
        child: widget.child,
      ),
    );
  }
}

// ─────────────────────────── Transitions ───────────────────────────

/// Transition de page : fondu + légère montée, plus douce que celle d'iOS.
Route<T> smoothRoute<T>(Widget page, {bool fullscreenDialog = false}) {
  return PageRouteBuilder<T>(
    fullscreenDialog: fullscreenDialog,
    transitionDuration: const Duration(milliseconds: 480),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, .06), end: Offset.zero).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: .98, end: 1).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

// ─────────────────────────── Compteurs, squelettes ───────────────────────────

/// Nombre qui défile de 0 jusqu'à sa valeur.
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.duration = const Duration(milliseconds: 1600),
  });

  final double value;
  final String Function(double) format;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (context, v, _) => Text(format(v), style: style),
    );
  }
}

/// Bloc gris animé qui remplace un contenu en cours de chargement.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height = 72, this.width, this.radius = 20});

  final double height;
  final double? width;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final v = _controller.value;
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + 3 * v, 0),
              end: Alignment(-.5 + 3 * v, 0),
              colors: const [AppColors.surface, AppColors.surfaceHigh, AppColors.surface],
            ),
          ),
        );
      },
    );
  }
}

/// Apparition décalée (fondu + montée) — pour les listes et les sections.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.index = 0, this.delay = Duration.zero, this.offset = 24});

  final Widget child;
  final int index;
  final Duration delay;
  final double offset;

  @override
  Widget build(BuildContext context) {
    final start = delay + Duration(milliseconds: 70 * index);
    return _DelayedTween(
      delay: start,
      builder: (t) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(offset: Offset(0, (1 - t) * offset), child: child),
      ),
    );
  }
}

class _DelayedTween extends StatefulWidget {
  const _DelayedTween({required this.delay, required this.builder});

  final Duration delay;
  final Widget Function(double t) builder;

  @override
  State<_DelayedTween> createState() => _DelayedTweenState();
}

class _DelayedTweenState extends State<_DelayedTween> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(animation: _curve, builder: (context, _) => widget.builder(_curve.value));
  }
}

// ─────────────────────────── Effets ───────────────────────────

/// Ondes qui s'élargissent autour d'un élément (bouton scanner).
class PulseRings extends StatefulWidget {
  const PulseRings({super.key, required this.child, this.color = AppColors.green, this.size = 120});

  final Widget child;
  final Color color;
  final double size;

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _RingsPainter(_controller, widget.color)),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final t = (animation.value + i / 3) % 1;
      canvas.drawCircle(
        center,
        size.width * (.28 + .22 * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: (1 - t) * .5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingsPainter oldDelegate) => false;
}

/// Pluie de confettis (une seule fois), pour célébrer une économie.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.play = true});

  final bool play;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  final _rand = math.Random();
  late final List<_Particle> _particles = List.generate(70, (_) => _Particle(_rand));

  @override
  void initState() {
    super.initState();
    if (widget.play) {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_controller, _particles),
        ),
      ),
    );
  }
}

class _Particle {
  _Particle(math.Random r)
      : angle = -math.pi / 2 + (r.nextDouble() - .5) * 2.2,
        speed = .7 + r.nextDouble() * .9,
        spin = (r.nextDouble() - .5) * 14,
        size = 5 + r.nextDouble() * 6,
        color = const [
          Color(0xFF34D399),
          Color(0xFF4ADE80),
          Color(0xFFFDE68A),
          Color(0xFF22D3EE),
          Color(0xFFF4FFF9),
        ][r.nextInt(5)];

  final double angle;
  final double speed;
  final double spin;
  final double size;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.animation, this.particles) : super(repaint: animation);

  final Animation<double> animation;
  final List<_Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;
    final origin = Offset(size.width / 2, size.height * .32);
    for (final p in particles) {
      final distance = p.speed * size.height * .55 * t;
      final gravity = size.height * .9 * t * t;
      final pos = origin + Offset(math.cos(p.angle) * distance, math.sin(p.angle) * distance + gravity);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * .55),
          const Radius.circular(1.5),
        ),
        Paint()..color = p.color.withValues(alpha: (1 - t).clamp(0, 1)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => false;
}

/// Fait flotter doucement un élément de haut en bas (mascotte).
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child, this.amplitude = 8, this.period = const Duration(seconds: 3)});

  final Widget child;
  final double amplitude;
  final Duration period;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.period)..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, (v - .5) * 2 * widget.amplitude),
          child: Transform.rotate(angle: (v - .5) * .06, child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// Secoue horizontalement son enfant à chaque changement de [trigger]
/// (code faux, champ invalide…).
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  @override
  void didUpdateWidget(covariant Shake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) {
      HapticFeedback.heavyImpact();
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final dx = math.sin(t * math.pi * 8) * 12 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
