import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'app_icons.dart';
import 'fete.dart';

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

  /// Le ciel bouge lentement : 30 images/s suffisent, même sur un écran 120 Hz.
  static const _frameEvery = Duration(milliseconds: 33);

  /// Le ciel se fige pendant un défilement, puis repart 150 ms après.
  static const _scrollRest = Duration(milliseconds: 150);

  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(seconds: 40))
    ..repeat();
  late final Ticker _ticker;
  final _AuroraFrames _frames = _AuroraFrames();
  ui.FragmentShader? _shader;

  Size _size = Size.zero;
  double _clock = 12; // secondes de ciel écoulées
  final _neige = ValueNotifier<double>(12); // la même horloge, pour la neige des fêtes
  Duration _prev = Duration.zero;
  Duration _sinceFrame = Duration.zero;
  Duration _scrollAt = const Duration(days: -1);
  bool _framePending = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _program ??= ui.FragmentProgram.fromAsset(
      'shaders/aurora.frag',
    ).then<ui.FragmentProgram?>((p) => p).catchError((_) => null);
    _program!.then((p) {
      if (!mounted || p == null) return;
      setState(() => _shader = p.fragmentShader());
      _syncMotion();
      _requestFrame();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  /// « Réduire les animations » : l'aurore se fige (une seule image).
  void _syncMotion() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      if (_ticker.isActive) _ticker.stop();
      _controller.stop();
    } else {
      if (_shader != null && !_ticker.isActive) {
        _prev = Duration.zero;
        _ticker.start();
      }
      if (_shader == null && !_controller.isAnimating) _controller.repeat();
      if (_shader != null) _controller.stop();
    }
  }

  void _tick(Duration elapsed) {
    final dt = elapsed - _prev;
    _prev = elapsed;
    if (elapsed - _scrollAt < _scrollRest) return; // on défile : le GPU sert la liste
    _clock += dt.inMicroseconds / 1e6;
    _sinceFrame += dt;
    if (_sinceFrame < _frameEvery) return;
    _sinceFrame = Duration.zero;
    _render();
  }

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollUpdateNotification || n is OverscrollNotification) _scrollAt = _prev;
    return false;
  }

  /// Première image dès que la taille est connue (ou après un changement).
  void _requestFrame() {
    if (_framePending) return;
    _framePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _framePending = false;
      if (mounted) _render();
    });
  }

  /// Le shader est calculé à la résolution logique (environ 9 fois moins de
  /// pixels qu'à la résolution de l'écran), puis étiré : le ciel est flou de
  /// nature, la différence ne se voit pas.
  void _render() {
    final shader = _shader;
    if (shader == null || _size.isEmpty) return;
    final w = _size.width.ceil(), h = _size.height.ceil();
    shader
      ..setFloat(0, w.toDouble())
      ..setFloat(1, h.toDouble())
      ..setFloat(2, _clock)
      ..setFloat(3, widget.intensity);
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..shader = shader);
    final picture = recorder.endRecording();
    _frames.show(picture.toImageSync(w, h));
    _neige.value = _clock;
    picture.dispose();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    _shader?.dispose();
    _frames.dispose();
    _neige.dispose();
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
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (shader != null)
                  LayoutBuilder(
                    builder: (context, box) {
                      if (box.biggest != _size) {
                        _size = box.biggest;
                        _requestFrame();
                      }
                      return CustomPaint(painter: _AuroraImagePainter(_frames));
                    },
                  )
                else
                  CustomPaint(painter: _AuroraPainter(_controller, widget.intensity)),
                if (Fete.actuelle != null) Neige(temps: _neige),
              ],
            ),
          ),
        ),
        // Les verres de l'écran partagent une seule lecture du fond.
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: BackdropGroup(child: widget.child),
        ),
      ],
    );
  }
}

/// Dernière image du ciel calculée par le shader.
class _AuroraFrames extends ChangeNotifier {
  ui.Image? image;

  void show(ui.Image next) {
    image?.dispose();
    image = next;
    notifyListeners();
  }

  @override
  void dispose() {
    image?.dispose();
    image = null;
    super.dispose();
  }
}

class _AuroraImagePainter extends CustomPainter {
  _AuroraImagePainter(this.frames) : super(repaint: frames);

  final _AuroraFrames frames;

  @override
  void paint(Canvas canvas, Size size) {
    final img = frames.image;
    if (img == null) return;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraImagePainter old) => old.frames != frames;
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
    return RepaintBoundary(
      child: Pressable(
      onTap: enabled ? widget.onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: widget.onTap == null ? .45 : 1,
        child: Container(
          // Hauteur minimale : le bouton grandit avec la taille du texte.
          constraints: const BoxConstraints(minHeight: 58),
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  child: AnimatedSwitcher(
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
                            Flexible(
                              child: Text(
                                widget.label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.background,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.2,
                                ),
                              ),
                            ),
                          ],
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
    return RepaintBoundary(
      child: AnimatedBuilder(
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
    ),
    );
  }
}

// ─────────────────────────── Transitions ───────────────────────────

/// Transition de page native d'iOS : glissement latéral, retour d'un glissé
/// du doigt depuis le bord gauche. Pas de fondu plein écran : un fondu
/// obligerait à recomposer l'aurore et tous les verres à chaque image.
Route<T> smoothRoute<T>(Widget page, {bool fullscreenDialog = false}) {
  return CupertinoPageRoute<T>(builder: (_) => page, fullscreenDialog: fullscreenDialog);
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
    return RepaintBoundary(
      child: AnimatedBuilder(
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
    ),
    );
  }
}

/// Apparition décalée (fondu + montée) — pour les listes et les sections.
///
/// Ne se rejoue pas quand une ligne revient à l'écran pendant un défilement
/// (sinon la liste « clignote ») et reste immobile si « Réduire les
/// animations » est activé.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.index = 0, this.delay = Duration.zero, this.offset = 24});

  final Widget child;
  final int index;
  final Duration delay;
  final double offset;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 760));
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final scrolling = Scrollable.maybeOf(context)?.position.isScrollingNotifier.value ?? false;
    if (still || scrolling) {
      _controller.value = 1;
      return;
    }
    final start = widget.delay + Duration(milliseconds: 70 * widget.index);
    Future<void>.delayed(start, () {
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
    // FadeTransition + Transform : seul le calque bouge, le contenu n'est
    // jamais reconstruit pendant l'animation.
    // Le contenu passe du flou au net en montant et en grossissant légèrement.
    return FadeTransition(
      opacity: _curve,
      child: AnimatedBuilder(
        animation: _curve,
        child: widget.child,
        builder: (context, child) {
          final v = _curve.value;
          final w = Transform.translate(
            offset: Offset(0, (1 - v) * widget.offset),
            child: Transform.scale(scale: .965 + .035 * v, child: child),
          );
          final blur = (1 - v) * 10;
          return blur > .3 ? ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: w) : w;
        },
      ),
    );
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
    return RepaintBoundary(
      child: SizedBox(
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
    return RepaintBoundary(
      child: AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, (v - .5) * 2 * widget.amplitude),
          child: Transform.rotate(angle: (v - .5) * .06, child: child),
        );
      },
      child: widget.child,
    ),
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
