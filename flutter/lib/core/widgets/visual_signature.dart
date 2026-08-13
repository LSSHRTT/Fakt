import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum FaktSceneTone { brand, premium, calm, danger }

/// Surface éditoriale : courbes monotones sur fond sombre, utilisées comme
/// « signature visuelle » sur les écrans principaux (PA, paywall, onboarding).
class FaktScene extends StatefulWidget {
  const FaktScene({
    super.key,
    required this.child,
    this.tone = FaktSceneTone.brand,
    this.showVisual = true,
    this.padding = const EdgeInsets.all(AppSpace.xl),
    this.minHeight = 180,
    this.radius = AppRadius.xxl,
    this.semanticLabel,
  });

  final Widget child;
  final FaktSceneTone tone;
  final bool showVisual;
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
    if (!widget.showVisual) {
      final theme = context.faktTheme;
      return Semantics(
        container: widget.semanticLabel != null,
        label: widget.semanticLabel,
        child: Container(
          constraints: BoxConstraints(minHeight: widget.minHeight),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: theme.border),
          ),
          child: widget.child,
        ),
      );
    }
    final palette = _ScenePalette.fromTone(widget.tone, context.faktTheme);
    return Semantics(
      container: widget.semanticLabel != null,
      label: widget.semanticLabel,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) => LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              final compactVisual =
                  constraints.maxWidth < 520 || textScale > 1.2;
              final visualOpacity = compactVisual ? .34 : .48;
              final plotStartFactor = compactVisual ? .62 : .56;

              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: Border.all(
                    color: palette.primary.withValues(alpha: .28),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.primary.withValues(alpha: .12),
                      blurRadius: 40,
                      spreadRadius: -10,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.radius - 1),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: palette.background,
                      ),
                    ),
                    child: CustomPaint(
                      painter: _FaktScenePainter(
                        palette: palette,
                        progress: _animation.value,
                        visualOpacity: visualOpacity,
                        plotStartFactor: plotStartFactor,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: widget.minHeight,
                        ),
                        child: Padding(
                          padding: widget.padding,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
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
    required this.ink,
    required this.inkSoft,
  });

  final Color primary;
  final Color secondary;
  final List<Color> background;
  final Color ink;
  final Color inkSoft;

  factory _ScenePalette.fromTone(FaktSceneTone tone, FaktTheme theme) =>
      switch (tone) {
        FaktSceneTone.brand => _ScenePalette(
          primary: theme.primary,
          secondary: theme.info,
          background: [
            theme.surfaceHigh,
            theme.surface,
            theme.surfaceLow,
          ],
          ink: theme.text,
          inkSoft: theme.textSoft,
        ),
        FaktSceneTone.premium => _ScenePalette(
          primary: theme.premium,
          secondary: theme.primary,
          background: [
            theme.surfaceHigh,
            theme.surface,
            theme.surfaceLow,
          ],
          ink: theme.text,
          inkSoft: theme.textSoft,
        ),
        FaktSceneTone.calm => _ScenePalette(
          primary: theme.info,
          secondary: theme.primary,
          background: [
            theme.surface,
            theme.surfaceLow,
            theme.surfaceHigh,
          ],
          ink: theme.text,
          inkSoft: theme.textSoft,
        ),
        FaktSceneTone.danger => _ScenePalette(
          primary: theme.danger,
          secondary: theme.warning,
          background: [
            theme.surfaceHigh,
            theme.surface,
            theme.surfaceLow,
          ],
          ink: theme.text,
          inkSoft: theme.textSoft,
        ),
      };
}

class _FaktScenePainter extends CustomPainter {
  const _FaktScenePainter({
    required this.palette,
    required this.progress,
    required this.visualOpacity,
    required this.plotStartFactor,
  });

  final _ScenePalette palette;
  final double progress;
  final double visualOpacity;
  final double plotStartFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final opacity = visualOpacity.clamp(0.0, 1.0);
    final glowCenter = Offset(size.width * .82, size.height * .36);
    final glowRadius = size.longestSide * .62;

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.primary.withValues(alpha: .28 * p * opacity),
          palette.primary.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius));
    canvas.drawCircle(glowCenter, glowRadius, glow);

    final plot = Rect.fromLTRB(
      size.width * plotStartFactor,
      size.height * .18,
      size.width * .94,
      size.height * .82,
    );
    final grid = Paint()
      ..color = palette.inkSoft.withValues(alpha: .08 * p * opacity)
      ..strokeWidth = 1;

    for (var row = 0; row <= 4; row++) {
      final y = plot.top + plot.height * row / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
    }
    for (var column = 0; column <= 6; column++) {
      final x = plot.left + plot.width * column / 6;
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), grid);
    }

    const budgetLevels = <double>[.28, .46, .38, .61, .52, .74];
    final slot = plot.width / budgetLevels.length;
    final barWidth = slot * .32;
    for (var i = 0; i < budgetLevels.length; i++) {
      final barHeight = plot.height * budgetLevels[i] * p;
      final left = plot.left + slot * i + slot * .34;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, plot.bottom - barHeight, barWidth, barHeight),
        const Radius.circular(3),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = (i == budgetLevels.length - 1
                  ? palette.primary
                  : palette.secondary)
              .withValues(
                alpha: (i == budgetLevels.length - 1 ? .55 : .18) * opacity,
              ),
      );
    }

    final trend = Path()
      ..moveTo(plot.left, plot.bottom - plot.height * .22)
      ..cubicTo(
        plot.left + plot.width * .14,
        plot.bottom - plot.height * .29,
        plot.left + plot.width * .2,
        plot.bottom - plot.height * .42,
        plot.left + plot.width * .34,
        plot.bottom - plot.height * .39,
      )
      ..cubicTo(
        plot.left + plot.width * .5,
        plot.bottom - plot.height * .36,
        plot.left + plot.width * .57,
        plot.bottom - plot.height * .64,
        plot.left + plot.width * .72,
        plot.bottom - plot.height * .58,
      )
      ..cubicTo(
        plot.left + plot.width * .84,
        plot.bottom - plot.height * .53,
        plot.left + plot.width * .9,
        plot.bottom - plot.height * .76,
        plot.right,
        plot.bottom - plot.height * .72,
      );

    final area = Path.from(trend)
      ..lineTo(plot.right, plot.bottom)
      ..lineTo(plot.left, plot.bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.primary.withValues(alpha: .26 * p * opacity),
            palette.primary.withValues(alpha: .02 * p * opacity),
          ],
        ).createShader(plot),
    );

    final metric = trend.computeMetrics().first;
    final revealedTrend = metric.extractPath(0, metric.length * p);
    canvas.drawPath(
      revealedTrend,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            palette.secondary.withValues(alpha: opacity),
            palette.primary.withValues(alpha: opacity),
          ],
        ).createShader(plot),
    );

    // Anneau € subtil à l'arrière-plan.
    final unit = TextPainter(
      text: TextSpan(
        text: '€',
        style: TextStyle(
          color: palette.primary.withValues(alpha: .10 * p * opacity),
          fontSize: size.shortestSide * .28,
          fontWeight: FontWeight.w900,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    unit.paint(
      canvas,
      Offset(size.width - unit.width - 22, size.height * .08),
    );
  }

  @override
  bool shouldRepaint(covariant _FaktScenePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.palette != palette ||
      oldDelegate.visualOpacity != visualOpacity ||
      oldDelegate.plotStartFactor != plotStartFactor;
}

/// Hero editorial posé dans une FaktScene.
class FaktPageHero extends StatelessWidget {
  const FaktPageHero({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.tone = FaktSceneTone.brand,
    this.showVisual = true,
    this.trailing,
    this.footer,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final FaktSceneTone tone;
  final bool showVisual;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final palette = _ScenePalette.fromTone(tone, context.faktTheme);

    Widget editorial({required bool compact}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Text(
            eyebrow.toUpperCase(),
            style: TextStyle(
              color: palette.primary,
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.6,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        ExcludeSemantics(
          child: Text(
            title,
            style: compact
                ? Theme.of(context).textTheme.titleLarge
                : Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        ExcludeSemantics(
          child: Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.faktTheme.textSoft),
          ),
        ),
        if (footer != null) ...[
          const SizedBox(height: AppSpace.lg),
          footer!,
        ],
      ],
    );

    Widget constrainedTrailing({required bool compact}) => SizedBox(
      width: compact ? 72 : 96,
      height: compact ? 72 : 96,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topRight,
        child: trailing,
      ),
    );

    return Semantics(
      container: true,
      label: '$eyebrow. $title. $subtitle',
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SizedBox(
            width: double.infinity,
            child: FaktScene(
              tone: tone,
              showVisual: showVisual,
              minHeight: 0,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(1);
                  final compact =
                      constraints.maxWidth < 540 || textScale > 1.15;
                  final badge = ExcludeSemantics(
                    child: _FinanceIconBadge(
                      icon: icon,
                      color: palette.primary,
                    ),
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            badge,
                            if (trailing != null) ...[
                              const Spacer(),
                              constrainedTrailing(compact: true),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpace.md),
                        editorial(compact: true),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      badge,
                      const SizedBox(width: AppSpace.lg),
                      Expanded(child: editorial(compact: false)),
                      if (trailing != null) ...[
                        const SizedBox(width: AppSpace.lg),
                        constrainedTrailing(compact: false),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FinanceIconBadge extends StatelessWidget {
  const _FinanceIconBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 62,
      child: CustomPaint(
        painter: _FinanceIconBadgePainter(color),
        child: Align(
          alignment: const Alignment(-.45, -.4),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: color.withValues(alpha: .45)),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
        ),
      ),
    );
  }
}

class _FinanceIconBadgePainter extends CustomPainter {
  const _FinanceIconBadgePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(17),
    );
    canvas.drawRRect(frame, Paint()..color = color.withValues(alpha: .06));
    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: .28),
    );

    const heights = <double>[7, 12, 18];
    for (var i = 0; i < heights.length; i++) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(38 + i * 6, 49 - heights[i], 3.5, heights[i]),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = color.withValues(alpha: .55 + i * .14),
      );
    }
    canvas.drawLine(
      const Offset(36, 50),
      const Offset(57, 50),
      Paint()
        ..strokeWidth = 1
        ..color = color.withValues(alpha: .38),
    );
  }

  @override
  bool shouldRepaint(covariant _FinanceIconBadgePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Layout responsive : immersif sur grand écran, linéaire sur téléphone.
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
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final scaleFactor = textScale.clamp(1.0, 1.5);
        final effectiveBreakpoint = breakpoint * scaleFactor;
        if (constraints.maxWidth >= effectiveBreakpoint) {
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

/// Graphique de marche des prix : relevé + tendance.
class FaktMarketPulseVisual extends StatelessWidget {
  const FaktMarketPulseVisual({
    super.key,
    this.size = 126,
    this.color,
    this.alert = false,
  });

  final double size;
  final Color? color;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final signal = alert
        ? context.faktTheme.danger
        : (color ?? context.faktTheme.info);
    return Semantics(
      image: true,
      label: alert
          ? 'Illustration d\'une hausse de prix'
          : 'Illustration du suivi des prix',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _MarketPulsePainter(color: signal, alert: alert),
          child: Align(
            alignment: const Alignment(-.66, -.66),
            child: Container(
              width: size * .28,
              height: size * .28,
              decoration: BoxDecoration(
                color: signal.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(size * .08),
                border: Border.all(color: signal.withValues(alpha: .4)),
              ),
              child: Icon(
                alert ? Icons.trending_up_rounded : Icons.euro_rounded,
                color: signal,
                size: size * .16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MarketPulsePainter extends CustomPainter {
  const _MarketPulsePainter({required this.color, required this.alert});

  final Color color;
  final bool alert;

  @override
  void paint(Canvas canvas, Size size) {
    final signal = color;
    final frame = RRect.fromRectAndRadius(
      Rect.fromLTWH(2, 2, size.width - 4, size.height - 4),
      Radius.circular(size.shortestSide * .18),
    );
    canvas.drawRRect(frame, Paint()..color = signal.withValues(alpha: .045));
    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = signal.withValues(alpha: .25),
    );

    final plot = Rect.fromLTRB(
      size.width * .13,
      size.height * .3,
      size.width * .88,
      size.height * .82,
    );
    final grid = Paint()
      ..strokeWidth = 1
      ..color = color.withValues(alpha: .18);
    for (var row = 0; row <= 2; row++) {
      final y = plot.top + plot.height * row / 2;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
    }

    const bars = <double>[.34, .5, .42, .63, .54];
    final slot = plot.width / bars.length;
    for (var i = 0; i < bars.length; i++) {
      final barHeight = plot.height * bars[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            plot.left + slot * i + slot * .3,
            plot.bottom - barHeight,
            slot * .3,
            barHeight,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = signal.withValues(alpha: .14),
      );
    }

    final levels = alert
        ? const <double>[.7, .63, .58, .54, .18]
        : const <double>[.72, .61, .65, .46, .39];
    final trend = Path();
    for (var i = 0; i < levels.length; i++) {
      final point = Offset(
        plot.left + plot.width * i / (levels.length - 1),
        plot.top + plot.height * levels[i],
      );
      if (i == 0) {
        trend.moveTo(point.dx, point.dy);
      } else {
        trend.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
      trend,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = signal.withValues(alpha: .9),
    );

    final unit = TextPainter(
      text: TextSpan(
        text: '€/mois',
        style: TextStyle(
          color: signal.withValues(alpha: .65),
          fontSize: size.shortestSide * .075,
          fontWeight: FontWeight.w900,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    unit.paint(canvas, Offset(size.width - unit.width - 12, 10));
  }

  @override
  bool shouldRepaint(covariant _MarketPulsePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.alert != alert;
}

/// Miniature documentaire conçue pour le fond sombre : contour mint, onglets
/// de hauteurs variables pour évoquer des lignes d'un PDF.
class FaktDocumentVisual extends StatelessWidget {
  const FaktDocumentVisual({
    super.key,
    this.width = 118,
    this.height = 146,
    this.color,
    this.label = 'PDF',
  });

  final double width;
  final double height;
  final Color? color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final documentColor = color ?? context.faktTheme.primary;
    return Semantics(
      image: true,
      label: 'Aperçu du document $label',
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _DocumentPainter(
            color: documentColor,
            surface: context.faktTheme.surface,
            ink: context.faktTheme.textSoft,
          ),
          child: Align(
            alignment: const Alignment(.35, .58),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: documentColor,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: context.faktTheme.onPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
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
  const _DocumentPainter({
    required this.color,
    required this.surface,
    required this.ink,
  });

  final Color color;
  final Color surface;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, 3, size.width - 16, size.height - 8),
      const Radius.circular(16),
    );
    canvas.drawRRect(rect, Paint()..color = surface);
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color.withValues(alpha: .5),
    );
    final line = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3
      ..color = ink.withValues(alpha: .32);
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
      Paint()..color = color.withValues(alpha: .12),
    );
  }

  @override
  bool shouldRepaint(covariant _DocumentPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.surface != surface ||
      oldDelegate.ink != ink;
}

/// Progression structurée d'un parcours.
class FaktSignalRail extends StatelessWidget {
  const FaktSignalRail({
    super.key,
    required this.labels,
    this.active = 0,
    this.color,
  });

  final List<String> labels;
  final int active;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();
    final theme = context.faktTheme;
    final selected = active.clamp(0, labels.length - 1).toInt();
    final activeColor = color ?? theme.primary;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      label:
          '${labels[selected]}, étape ${selected + 1} sur ${labels.length}',
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final vertical = constraints.maxWidth < 300 || textScale > 1.35;
            if (vertical) {
              return Column(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          _LedgerStep(
                            number: i + 1,
                            state: i < selected
                                ? _LedgerStepState.complete
                                : i == selected
                                    ? _LedgerStepState.active
                                    : _LedgerStepState.pending,
                            color: activeColor,
                          ),
                          const SizedBox(width: AppSpace.md),
                          Expanded(
                            child: Text(
                              labels[i],
                              style: TextStyle(
                                color: i == selected
                                    ? theme.text
                                    : theme.muted,
                                fontSize: 11.5,
                                fontWeight: i == selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < labels.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: i <= selected
                                  ? activeColor.withValues(
                                      alpha: i == selected ? .95 : .55,
                                    )
                                  : theme.borderStrong,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              boxShadow: i == selected
                                  ? [
                                      BoxShadow(
                                        color: activeColor.withValues(
                                          alpha: .35,
                                        ),
                                        blurRadius: 10,
                                        spreadRadius: -2,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _LedgerStep(
                            number: i + 1,
                            state: i < selected
                                ? _LedgerStepState.complete
                                : i == selected
                                    ? _LedgerStepState.active
                                    : _LedgerStepState.pending,
                            color: activeColor,
                            compact: true,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            labels[i],
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                              color: i == selected
                                  ? theme.text
                                  : theme.muted,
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
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

enum _LedgerStepState { pending, active, complete }

class _LedgerStep extends StatelessWidget {
  const _LedgerStep({
    required this.number,
    required this.state,
    required this.color,
    this.compact = false,
  });

  final int number;
  final _LedgerStepState state;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final size = compact ? 23.0 : 28.0;
    final highlighted = state != _LedgerStepState.pending;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: highlighted
            ? color.withValues(
                alpha: state == _LedgerStepState.active ? .25 : .14,
              )
            : theme.surfaceTop,
        borderRadius: BorderRadius.circular(compact ? 7 : 8),
        border: Border.all(
          color: highlighted
              ? color.withValues(alpha: .75)
              : theme.border,
        ),
        boxShadow: state == _LedgerStepState.active
            ? [
                BoxShadow(
                  color: color.withValues(alpha: .35),
                  blurRadius: 10,
                  spreadRadius: -2,
                ),
              ]
            : const [],
      ),
      child: state == _LedgerStepState.complete
          ? Icon(Icons.check_rounded, size: compact ? 14 : 16, color: color)
          : Text(
              '$number',
              style: TextStyle(
                color: highlighted ? color : theme.muted,
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w900,
              ),
            ),
    );
  }
}
