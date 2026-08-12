import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Marque Fakt dessinée en CustomPaint (pas d'asset, pas de dépendance SVG).
/// Le « € » passe par TextPainter -> rendu correct de la police.

void _glyph(
  Canvas canvas,
  String t,
  Offset center,
  double fontSize,
  Color color,
) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// Logo : loupe + € sur carré arrondi menthe (scan + argent).
class FaktLogo extends StatelessWidget {
  final double size;
  const FaktLogo({super.key, this.size = 72});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _LogoPainter(context.faktTheme.primary),
      );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.color);

  final Color color;
  static const _dark = Color(0xFF04130C);
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * .04, s * .04, s * .92, s * .92),
        Radius.circular(s * .26),
      ),
      Paint()..color = color,
    );
    final lens = Offset(s * .44, s * .44);
    canvas.drawCircle(
      lens,
      s * .21,
      Paint()
        ..color = _dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .07,
    );
    canvas.drawLine(
      Offset(s * .59, s * .59),
      Offset(s * .79, s * .79),
      Paint()
        ..color = _dark
        ..strokeWidth = s * .09
        ..strokeCap = StrokeCap.round,
    );
    _glyph(canvas, '€', lens, s * .26, _dark);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Mascotte : petit personnage menthe à ventre « € ».
class FaktMascot extends StatelessWidget {
  final double size;
  const FaktMascot({super.key, this.size = 108});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _MascotPainter(context.faktTheme.primary),
      );
}

class _MascotPainter extends CustomPainter {
  _MascotPainter(this.bodyColor);

  final Color bodyColor;
  static const _dark = Color(0xFF0E1116);
  static const _cheek = Color(0xFFFF8AA0);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    double u(double v) => v / 120 * s; // repère 0..120

    // Ombre portée.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(u(60), u(113)),
        width: u(54),
        height: u(10),
      ),
      Paint()..color = Colors.black.withValues(alpha: .15),
    );

    // Pousse : l'épargne qui grandit (tige + 2 feuilles).
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(u(58), u(20), u(4), u(11)),
        Radius.circular(u(2)),
      ),
      Paint()..color = const Color(0xFF1F9D76),
    );
    final leafL = Path()
      ..moveTo(u(60), u(24))
      ..cubicTo(u(60), u(14), u(52), u(9), u(44), u(11))
      ..cubicTo(u(45), u(21), u(52), u(25), u(60), u(25))
      ..close();
    canvas.drawPath(leafL, Paint()..color = const Color(0xFF9BE7C6));
    final leafR = Path()
      ..moveTo(u(60), u(24))
      ..cubicTo(u(60), u(15), u(68), u(11), u(76), u(13))
      ..cubicTo(u(75), u(22), u(68), u(25), u(60), u(25))
      ..close();
    canvas.drawPath(leafR, Paint()..color = const Color(0xFF7ED9B4));

    // Petits bras (ovales légèrement inclinés).
    final arm = Paint()..color = const Color(0xFF23A87D);
    void drawArm(double cx, double cy, double deg) {
      canvas.save();
      canvas.translate(u(cx), u(cy));
      canvas.rotate(deg * math.pi / 180);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: u(16), height: u(22)),
        arm,
      );
      canvas.restore();
    }

    drawArm(21, 69, 20);
    drawArm(99, 69, -20);

    // Corps tout rond.
    final body = Path()
      ..moveTo(u(60), u(27))
      ..cubicTo(u(87), u(27), u(99), u(46), u(99), u(65))
      ..cubicTo(u(99), u(91), u(83), u(105), u(60), u(105))
      ..cubicTo(u(37), u(105), u(21), u(91), u(21), u(65))
      ..cubicTo(u(21), u(46), u(33), u(27), u(60), u(27))
      ..close();
    canvas.drawPath(body, Paint()..color = bodyColor);

    // Ventre clair.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(u(60), u(73)),
        width: u(50),
        height: u(46),
      ),
      Paint()..color = const Color(0xFFEAFFF6),
    );

    // Sourcils mignons.
    final brow = Paint()
      ..color = _dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = u(2.4)
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(u(40), u(45))
        ..quadraticBezierTo(u(47), u(41), u(53), u(44.5)),
      brow,
    );
    canvas.drawPath(
      Path()
        ..moveTo(u(67), u(44.5))
        ..quadraticBezierTo(u(73), u(41), u(80), u(45)),
      brow,
    );

    // Grands yeux pétillants.
    final eye = Paint()..color = _dark;
    canvas.drawCircle(Offset(u(47), u(56)), u(9), eye);
    canvas.drawCircle(Offset(u(73), u(56)), u(9), eye);
    final hi = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(u(50), u(52.5)), u(3), hi);
    canvas.drawCircle(Offset(u(76), u(52.5)), u(3), hi);
    final hi2 = Paint()..color = Colors.white.withValues(alpha: .85);
    canvas.drawCircle(Offset(u(44), u(59)), u(1.5), hi2);
    canvas.drawCircle(Offset(u(70), u(59)), u(1.5), hi2);

    // Grosses joues roses.
    final cheek = Paint()..color = _cheek.withValues(alpha: .55);
    canvas.drawCircle(Offset(u(35), u(66)), u(6), cheek);
    canvas.drawCircle(Offset(u(85), u(66)), u(6), cheek);

    // Sourire ouvert tout content + langue.
    final mouth = Path()
      ..moveTo(u(52), u(65))
      ..quadraticBezierTo(u(60), u(76), u(68), u(65))
      ..close();
    canvas.drawPath(mouth, Paint()..color = _dark);
    final tongue = Path()
      ..moveTo(u(55.5), u(70.5))
      ..quadraticBezierTo(u(60), u(73.5), u(64.5), u(70.5))
      ..close();
    canvas.drawPath(tongue, Paint()..color = _cheek);

    // € sur le ventre.
    _glyph(canvas, '€', Offset(u(60), u(86)), u(15), const Color(0xFF0F6E56));

    // Pieds.
    final feet = Paint()..color = const Color(0xFF0F6E56);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(u(49), u(105)),
        width: u(17),
        height: u(10),
      ),
      feet,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(u(71), u(105)),
        width: u(17),
        height: u(10),
      ),
      feet,
    );
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) =>
      oldDelegate.bodyColor != bodyColor;
}

/// Mascotte avec animation d'idle (flottement doux + léger balancement).
class BobbingMascot extends StatefulWidget {
  final double size;
  const BobbingMascot({super.key, this.size = 108});
  @override
  State<BobbingMascot> createState() => _BobbingMascotState();
}

class _BobbingMascotState extends State<BobbingMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _c.stop();
      _c.value = .5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) return FaktMascot(size: widget.size);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.translate(
          offset: Offset(0, -8 * t + 4),
          child: Transform.rotate(angle: (t - .5) * .07, child: child),
        );
      },
      child: FaktMascot(size: widget.size),
    );
  }
}

/// Mot-symbole « Fakt. » avec le point coloré.
class FaktWordmark extends StatelessWidget {
  final double fontSize;
  const FaktWordmark({super.key, this.fontSize = 32});
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: theme.text,
        ),
        children: [
          const TextSpan(text: 'MyFakt'),
          TextSpan(
            text: '.',
            style: TextStyle(color: theme.primary),
          ),
        ],
      ),
    );
  }
}

/// En-tête de marque stable utilisé par l'accueil et les écrans principaux.
/// Le logo reste toujours le même : seul le contraste s'adapte au thème actif.
class FaktBrandHeader extends StatelessWidget {
  const FaktBrandHeader({
    super.key,
    this.onAction,
    this.actionIcon = Icons.account_circle_outlined,
    this.actionTooltip = 'Ouvrir ton espace',
    this.status,
    this.badge = 0,
  });

  final VoidCallback? onAction;
  final IconData actionIcon;
  final String actionTooltip;
  final String? status;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            FaktLogo(size: 34),
            const SizedBox(width: 10),
            FaktWordmark(fontSize: 19),
            if (status != null) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.surfaceHigh,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: theme.border),
                ),
                child: Text(
                  status!,
                  style: TextStyle(
                    color: theme.primary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .4,
                  ),
                ),
              ),
            ],
            const Spacer(),
            if (onAction != null)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    tooltip: actionTooltip,
                    onPressed: onAction,
                    icon: Icon(actionIcon, color: theme.textSoft),
                  ),
                  if (badge > 0)
                    Positioned(
                      right: 4,
                      top: 5,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.danger,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.onPrimary,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
