import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Marque Fakt dessinée en CustomPaint (pas d'asset, pas de dépendance SVG).
/// Le « € » passe par TextPainter -> rendu correct de la police.

void _glyph(Canvas canvas, String t, Offset center, double fontSize, Color color) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.w800),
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
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  static const _dark = Color(0xFF04130C);
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * .04, s * .04, s * .92, s * .92),
        Radius.circular(s * .26),
      ),
      Paint()..color = AppColors.accent,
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mascotte : petit personnage menthe à ventre « € ».
class FaktMascot extends StatelessWidget {
  final double size;
  const FaktMascot({super.key, this.size = 108});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _MascotPainter());
}

class _MascotPainter extends CustomPainter {
  static const _dark = Color(0xFF0E1116);
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    double u(double v) => v / 120 * s; // repère 0..120

    canvas.drawOval(
      Rect.fromCenter(center: Offset(u(60), u(110)), width: u(52), height: u(10)),
      Paint()..color = Colors.black.withValues(alpha: .18),
    );

    final body = Path()
      ..moveTo(u(60), u(16))
      ..cubicTo(u(84), u(16), u(96), u(34), u(96), u(60))
      ..cubicTo(u(96), u(88), u(82), u(102), u(60), u(102))
      ..cubicTo(u(38), u(102), u(24), u(88), u(24), u(60))
      ..cubicTo(u(24), u(34), u(36), u(16), u(60), u(16))
      ..close();
    canvas.drawPath(body, Paint()..color = AppColors.accent);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(u(60), u(68)), width: u(44), height: u(40)),
      Paint()..color = const Color(0xFFEAFFF6),
    );

    final eye = Paint()..color = _dark;
    canvas.drawCircle(Offset(u(50), u(52)), u(6.5), eye);
    canvas.drawCircle(Offset(u(70), u(52)), u(6.5), eye);
    final hi = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(u(52.2), u(49.5)), u(2), hi);
    canvas.drawCircle(Offset(u(72.2), u(49.5)), u(2), hi);

    final cheek = Paint()..color = const Color(0xFFFF8AA0).withValues(alpha: .5);
    canvas.drawCircle(Offset(u(41), u(62)), u(4.5), cheek);
    canvas.drawCircle(Offset(u(79), u(62)), u(4.5), cheek);

    final smile = Path()
      ..moveTo(u(52), u(64))
      ..quadraticBezierTo(u(60), u(72), u(68), u(64));
    canvas.drawPath(
      smile,
      Paint()
        ..color = _dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = u(3)
        ..strokeCap = StrokeCap.round,
    );

    final feet = Paint()..color = const Color(0xFF0F6E56);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(u(49), u(103)), width: u(16), height: u(10)), feet);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(u(71), u(103)), width: u(16), height: u(10)), feet);

    _glyph(canvas, '€', Offset(u(60), u(80)), u(16), const Color(0xFF0F6E56));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: AppColors.text,
        ),
        children: const [
          TextSpan(text: 'Fakt'),
          TextSpan(text: '.', style: TextStyle(color: AppColors.accent)),
        ],
      ),
    );
  }
}
