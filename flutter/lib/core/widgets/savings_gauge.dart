import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Jauge circulaire animée : pourcentage d'économie (« −X% moins cher »).
/// Anneau dégradé menthe→cyan qui se remplit + compteur qui monte.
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
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) {
        final v = _a.value;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _GaugePainter(widget.percent / 100 * v),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '−${(widget.percent * v).round()}%',
                    style: TextStyle(
                      fontSize: widget.size * .23,
                      fontWeight: FontWeight.w900,
                      color: AppColors.accentMuted,
                      letterSpacing: -1,
                    ),
                  ),
                  Text(
                    'moins cher',
                    style: TextStyle(
                      fontSize: widget.size * .083,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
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
  final double frac; // 0..1
  _GaugePainter(this.frac);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 7;
    final sw = size.width * .086;

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppColors.accentMuted.withValues(alpha: .13)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.round,
    );

    final rect = Rect.fromCircle(center: c, radius: r);
    const grad = SweepGradient(
      colors: [AppColors.accent, AppColors.accent2, AppColors.accentMuted],
      transform: GradientRotation(-math.pi / 2),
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
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.frac != frac;
}
