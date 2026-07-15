import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum FaktSceneTone { brand, premium, calm, danger }

/// Toile graphique signature de MyFakt : orbites, connexions et points de
/// vigilance racontent visuellement le passage d'une facture isolée à une vue
/// claire du budget. L'animation est courte, décorative et supprimée lorsque
/// l'utilisateur réduit les animations.
class FaktScene extends StatefulWidget {
  const FaktScene({
    super.key,
    required this.child,
    this.tone = FaktSceneTone.brand,
    this.padding = const EdgeInsets.all(AppSpace.xl),
    this.minHeight = 180,
    this.radius = AppRadius.xl,
    this.semanticLabel,
  });

  final Widget child;
  final FaktSceneTone tone;
  final EdgeInsetsGeometry padding;
  final double minHeight;
  final double radius;
  final String? semanticLabel;

  @override
  State<FaktScene> createState() => _FaktSceneState();
}

class _FaktSceneState extends State<FaktScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.entrance,
  );
  late final Animation<double> _animation = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.enter,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.value = 1;
      _controller.stop();
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _ScenePalette.fromTone(widget.tone);
    return Semantics(
      container: widget.semanticLabel != null,
      label: widget.semanticLabel,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) => Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: AppShadows.float(palette.primary),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: palette.background,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: palette.primary.withValues(alpha: .3),
                  ),
                  borderRadius: BorderRadius.circular(widget.radius),
                ),
                child: CustomPaint(
                  painter: _FaktScenePainter(
                    palette: palette,
                    progress: _animation.value,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: widget.minHeight),
                    child: Padding(padding: widget.padding, child: child),
                  ),
                ),
              ),
            ),
          ),
          child: widget.semanticLabel == null
              ? widget.child
              : ExcludeSemantics(child: widget.child),
        ),
      ),
    );
  }
}

class _ScenePalette {
  const _ScenePalette({
    required this.primary,
    required this.secondary,
    required this.background,
  });

  final Color primary;
  final Color secondary;
  final List<Color> background;

  factory _ScenePalette.fromTone(FaktSceneTone tone) => switch (tone) {
    FaktSceneTone.brand => const _ScenePalette(
      primary: AppColors.accent,
      secondary: AppColors.accent2,
      background: [Color(0xFF153229), Color(0xFF102633), Color(0xFF0B1921)],
    ),
    FaktSceneTone.premium => const _ScenePalette(
      primary: AppColors.premium,
      secondary: Color(0xFFFF9D5C),
      background: [Color(0xFF392D13), Color(0xFF202519), Color(0xFF101B20)],
    ),
    FaktSceneTone.calm => const _ScenePalette(
      primary: AppColors.accent2,
      secondary: Color(0xFF9B8CF6),
      background: [Color(0xFF172B3C), Color(0xFF131F31), Color(0xFF0C1820)],
    ),
    FaktSceneTone.danger => const _ScenePalette(
      primary: AppColors.danger,
      secondary: AppColors.warning,
      background: [Color(0xFF382026), Color(0xFF251B22), Color(0xFF111920)],
    ),
  };
}

class _FaktScenePainter extends CustomPainter {
  const _FaktScenePainter({required this.palette, required this.progress});

  final _ScenePalette palette;
  final double progress;

  static const _nodes = <Offset>[
    Offset(.08, .24),
    Offset(.28, .12),
    Offset(.44, .38),
    Offset(.67, .18),
    Offset(.88, .34),
    Offset(.77, .76),
    Offset(.52, .67),
    Offset(.22, .81),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final center = Offset(size.width * .72, size.height * .42);
    final maxRadius = math.min(size.width, size.height) * .72;

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.primary.withValues(alpha: .16 * p),
          palette.primary.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    canvas.drawCircle(center, maxRadius, glow);

    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .035 * p)
      ..strokeWidth = 1;
    const step = 34.0;
    for (double x = -size.height; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), grid);
    }

    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = palette.primary.withValues(alpha: .16 * p);
    for (var i = 0; i < 4; i++) {
      final radius = maxRadius * (.28 + i * .19) * p;
      final rect = Rect.fromCenter(
        center: center,
        width: radius * 2,
        height: radius * (1.05 + i * .08),
      );
      canvas.drawArc(
        rect,
        -math.pi * (.92 - i * .08),
        math.pi * (1.2 + i * .13) * p,
        false,
        orbit,
      );
    }

    final connection = Paint()
      ..strokeWidth = 1
      ..color = palette.secondary.withValues(alpha: .14 * p);
    for (var i = 0; i < _nodes.length - 1; i++) {
      final start = _scaled(_nodes[i], size);
      final end = _scaled(_nodes[i + 1], size);
      canvas.drawLine(start, Offset.lerp(start, end, p)!, connection);
    }

    for (var i = 0; i < _nodes.length; i++) {
      final node = _scaled(_nodes[i], size);
      final color = i.isEven ? palette.primary : palette.secondary;
      canvas.drawCircle(
        node,
        8 * p,
        Paint()..color = color.withValues(alpha: .08 * p),
      );
      canvas.drawCircle(
        node,
        (i % 3 == 0 ? 2.8 : 1.8) * p,
        Paint()..color = color.withValues(alpha: .82 * p),
      );
    }
  }

  Offset _scaled(Offset point, Size size) =>
      Offset(point.dx * size.width, point.dy * size.height);

  @override
  bool shouldRepaint(covariant _FaktScenePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.palette != palette;
}

/// En-tête éditorial posé dans une [FaktScene]. Il garde une hiérarchie forte
/// sans imposer une hauteur fixe, donc reste compatible avec le texte agrandi.
class FaktPageHero extends StatelessWidget {
  const FaktPageHero({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.tone = FaktSceneTone.brand,
    this.trailing,
    this.footer,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final FaktSceneTone tone;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final palette = _ScenePalette.fromTone(tone);
    return FaktScene(
      tone: tone,
      minHeight: 190,
      semanticLabel: '$eyebrow. $title. $subtitle',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OrbitIcon(icon: icon, color: palette.primary),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          ExcludeSemantics(
            child: Text(
              eyebrow.toUpperCase(),
              style: TextStyle(
                color: palette.primary,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          ExcludeSemantics(
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          ExcludeSemantics(
            child: Text(
              subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSoft),
            ),
          ),
          if (footer != null) ...[const SizedBox(height: AppSpace.lg), footer!],
        ],
      ),
    );
  }
}

class _OrbitIcon extends StatelessWidget {
  const _OrbitIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 62,
      child: CustomPaint(
        painter: _OrbitIconPainter(color),
        child: Center(
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .16),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: .38)),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}

class _OrbitIconPainter extends CustomPainter {
  const _OrbitIconPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: size.width - 2,
        height: size.height * .58,
      ),
      Paint()
        ..color = color.withValues(alpha: .34)
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      Offset(size.width * .84, size.height * .5),
      2.4,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Composition responsive utilisée par l'authentification et l'onboarding :
/// immersive sur grand écran, linéaire et compacte sur téléphone.
class FaktSplitLayout extends StatelessWidget {
  const FaktSplitLayout({
    super.key,
    required this.leading,
    required this.content,
    this.breakpoint = 760,
    this.gap = AppSpace.xl,
  });

  final Widget leading;
  final Widget content;
  final double breakpoint;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 6, child: leading),
              SizedBox(width: gap),
              Expanded(flex: 5, child: content),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            leading,
            SizedBox(height: gap),
            content,
          ],
        );
      },
    );
  }
}

/// Radar de vigilance, utilisable dans les états vides ou les pages de veille.
class FaktRadarVisual extends StatelessWidget {
  const FaktRadarVisual({
    super.key,
    this.size = 126,
    this.color = AppColors.accent2,
    this.alert = false,
  });

  final double size;
  final Color color;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: alert ? 'Signal de hausse détecté' : 'Surveillance active',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RadarPainter(color: color, alert: alert),
          child: Center(
            child: Icon(
              alert ? Icons.trending_up_rounded : Icons.shield_rounded,
              color: alert ? AppColors.danger : color,
              size: size * .25,
            ),
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter({required this.color, required this.alert});

  final Color color;
  final bool alert;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 3;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: .22);
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(center, radius * i / 3, ring);
    }
    canvas.drawLine(
      Offset(center.dx, 3),
      Offset(center.dx, size.height - 3),
      ring,
    );
    canvas.drawLine(
      Offset(3, center.dy),
      Offset(size.width - 3, center.dy),
      ring,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * .72,
      true,
      Paint()
        ..shader = SweepGradient(
          colors: [color.withValues(alpha: 0), color.withValues(alpha: .16)],
          startAngle: 0,
          endAngle: math.pi * .72,
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    final signal = alert ? AppColors.danger : color;
    final point = Offset(size.width * .72, size.height * .3);
    canvas.drawCircle(point, 8, Paint()..color = signal.withValues(alpha: .12));
    canvas.drawCircle(point, 3, Paint()..color = signal);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.alert != alert;
}

/// Miniature documentaire dessinée en code : évoque le PDF produit sans asset
/// décoratif et s'adapte naturellement à la palette de l'écran.
class FaktDocumentVisual extends StatelessWidget {
  const FaktDocumentVisual({
    super.key,
    this.width = 118,
    this.height = 146,
    this.color = AppColors.accent,
    this.label = 'PDF',
  });

  final double width;
  final double height;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Aperçu du document $label',
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _DocumentPainter(color),
          child: Align(
            alignment: const Alignment(.35, .58),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.onAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DocumentPainter extends CustomPainter {
  const _DocumentPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, 3, size.width - 16, size.height - 8),
      const Radius.circular(16),
    );
    canvas.drawRRect(rect, Paint()..color = AppColors.surfaceHigh);
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color.withValues(alpha: .38),
    );
    final line = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3
      ..color = AppColors.textSoft.withValues(alpha: .22);
    for (var i = 0; i < 5; i++) {
      final y = 30.0 + i * 15;
      canvas.drawLine(
        Offset(25, y),
        Offset(size.width - (i.isEven ? 27 : 42), y),
        line,
      );
    }
    canvas.drawCircle(
      Offset(size.width * .72, size.height * .74),
      24,
      Paint()..color = color.withValues(alpha: .08),
    );
  }

  @override
  bool shouldRepaint(covariant _DocumentPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Rail de signaux pour raconter une continuité (factures, étapes, alertes).
class FaktSignalRail extends StatelessWidget {
  const FaktSignalRail({
    super.key,
    required this.labels,
    this.active = 0,
    this.color = AppColors.accent,
  });

  final List<String> labels;
  final int active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();
    final selected = active.clamp(0, labels.length - 1).toInt();
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      label: '${labels[selected]}, étape ${selected + 1} sur ${labels.length}',
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final vertical = constraints.maxWidth < 300 || textScale > 1.35;
            if (vertical) {
              return Column(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Row(
                      children: [
                        Container(
                          width: i == selected ? 13 : 9,
                          height: i == selected ? 13 : 9,
                          decoration: BoxDecoration(
                            color: i <= selected ? color : AppColors.surfaceTop,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: i <= selected
                                  ? color
                                  : AppColors.borderStrong,
                            ),
                            boxShadow: i == selected
                                ? AppShadows.glow(color, strength: .26)
                                : const [],
                          ),
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Text(
                              labels[i],
                              style: TextStyle(
                                color: i == selected
                                    ? AppColors.text
                                    : AppColors.muted,
                                fontSize: 11.5,
                                fontWeight: i == selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              );
            }

            return Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            if (i > 0)
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: i <= selected
                                      ? color.withValues(alpha: .55)
                                      : AppColors.border,
                                ),
                              ),
                            Container(
                              width: i == selected ? 13 : 8,
                              height: i == selected ? 13 : 8,
                              decoration: BoxDecoration(
                                color: i <= selected
                                    ? color
                                    : AppColors.surfaceTop,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: i <= selected
                                      ? color
                                      : AppColors.borderStrong,
                                ),
                                boxShadow: i == selected
                                    ? AppShadows.glow(color, strength: .26)
                                    : const [],
                              ),
                            ),
                            if (i < labels.length - 1)
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: i < selected
                                      ? color.withValues(alpha: .55)
                                      : AppColors.border,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          labels[i],
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: TextStyle(
                            color: i == selected
                                ? AppColors.text
                                : AppColors.muted,
                            fontSize: 10,
                            height: 1.15,
                            fontWeight: i == selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
