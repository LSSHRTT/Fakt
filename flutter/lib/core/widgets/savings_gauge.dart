import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fakt/core/theme/app_theme.dart';

/// Jauge circulaire animée : pourcentage d'économie (« −X% moins cher »).
/// Sur fond sombre, l'anneau dégradé menthe rejoint la signature premium
/// fintech. Le glow primaire signale l'économie visuellement.
class SavingsGauge extends StatefulWidget {
  final int percent;
  final double size;
  const SavingsGauge({super.key, required this.percent, this.size = 132});

  @override
  State<SavingsGauge> createState() => _SavingsGaugeState();
}

class _SavingsGaugeState extends State<SavingsGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _c.value = 1;
      _c.stop();
    } else if (_c.status == AnimationStatus.dismissed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_c.isAnimating) _c.forward();
      });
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
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) {
        final v = _a.value;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _GaugePainter(
              frac: widget.percent / 100 * v,
              trackColor: theme.surfaceTop,
              accent: theme.primary,
              accentMuted: theme.primary,
              accent2: theme.info,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '−${(widget.percent * v).round()}%',
                    style: TextStyle(
                      fontSize: widget.size * .24,
                      fontWeight: FontWeight.w900,
                      color: theme.primary,
                      letterSpacing: -1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'moins cher',
                    style: TextStyle(
                      fontSize: widget.size * .083,
                      color: theme.muted,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.frac,
    required this.trackColor,
    required this.accent,
    required this.accentMuted,
    required this.accent2,
  });

  final double frac; // 0..1
  final Color trackColor;
  final Color accent;
  final Color accentMuted;
  final Color accent2;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 7;
    final sw = size.width * .086;

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.round,
    );

    final rect = Rect.fromCircle(center: c, radius: r);
    final grad = SweepGradient(
      colors: [accent, accent2, accentMuted],
      transform: const GradientRotation(-math.pi / 2),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * frac.clamp(0, 1),
      false,
      Paint()
        ..shader = grad.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.round,
    );

    // Halo subtil derrière l'anneau.
    if (frac > 0) {
      canvas.drawCircle(
        c,
        r + sw / 2 + 4,
        Paint()
          ..color = accent.withValues(alpha: .18 * frac)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.frac != frac ||
      old.trackColor != trackColor ||
      old.accent != accent;
}
