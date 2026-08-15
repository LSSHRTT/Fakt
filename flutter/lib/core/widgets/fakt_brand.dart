import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Marque Fakt : la mascotte MyFakt est dessinée en CustomPaint (portée du
/// SVG `symbol#mascot` du site, viewBox 0 0 120 120) — aucune dépendance SVG.
/// Le « € » passe par TextPainter → rendu correct de la police.

void _glyph(
  Canvas canvas,
  String t,
  Offset center,
  double fontSize,
  Color color, {
  FontWeight weight = FontWeight.w800,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: weight,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// Logo Fakt : la mascotte MyFakt (corps menthe, ventre crème, feuilles sur
/// la tête, « € » sur le ventre). `filled = true` → couleurs pleines ;
/// `filled = false` → variante monochrome dans la couleur primaire du thème.
class FaktLogo extends StatelessWidget {
  final double size;
  final bool filled;
  const FaktLogo({super.key, this.size = 40, this.filled = true});
  @override
  Widget build(BuildContext context) => FaktMascot(size: size, filled: filled);
}

/// Mascotte MyFakt — portée fidèlement du SVG `symbol#mascot`
/// (landing/index.html, viewBox 0 0 120 120), en coordonnées proportionnelles.
/// `animated = true` ajoute un léger balancement vertical « respiration »
/// (transform uniquement, désactivé si l'utilisateur coupe les animations).
class FaktMascot extends StatelessWidget {
  final double size;
  final bool filled;
  final bool animated;
  const FaktMascot({
    super.key,
    this.size = 120,
    this.filled = true,
    this.animated = false,
  });

  @override
  Widget build(BuildContext context) {
    final mascot = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _MascotPainter(
          primary: context.faktTheme.primary,
          filled: filled,
        ),
      ),
    );
    return animated ? _IdleBob(child: mascot) : mascot;
  }
}

/// Balancement « respiration » : sinusoïde verticale ±2,5 px, boucle 2 s.
/// Transform uniquement (aucun relayout), gelé quand
/// `MediaQuery.disableAnimations` est vrai.
class _IdleBob extends StatefulWidget {
  final Widget child;
  const _IdleBob({required this.child});

  @override
  State<_IdleBob> createState() => _IdleBobState();
}

class _IdleBobState extends State<_IdleBob>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, math.sin(_c.value * 2 * math.pi) * 2.5),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Variante raster de la mascotte pour les grands placements
/// (onboarding / login) — l'asset 1024 px est décodé en 256 px de large.
class MascotHero extends StatelessWidget {
  final double size;
  final bool animated;
  const MascotHero({super.key, this.size = 160, this.animated = true});

  @override
  Widget build(BuildContext context) {
    final hero = RepaintBoundary(
      child: Image.asset(
        'assets/icon/app_icon.png',
        width: size,
        height: size,
        cacheWidth: 256,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => FaktMascot(size: size),
      ),
    );
    return animated ? _IdleBob(child: hero) : hero;
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter({required this.primary, required this.filled});

  final Color primary;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    // Toutes les coordonnées sont exprimées dans la viewBox 120×120 puis
    // mises à l'échelle (k) et centrées.
    final k = math.min(size.width, size.height) / 120;
    canvas.save();
    canvas.translate((size.width - 120 * k) / 2, (size.height - 120 * k) / 2);

    // Palette : couleurs exactes du SVG en mode plein ; en mode `filled =
    // false`, tout est dérivé de la couleur primaire du thème.
    final Color stemColor;
    final Color leafLightColor;
    final Color leafDarkColor;
    final Color armColor;
    final Color bodyColor;
    final Color bellyColor;
    final Color inkColor;
    final Color cheekColor;
    final Color feetColor;
    final Color euroColor;
    if (filled) {
      stemColor = const Color(0xFF1F9D76);
      leafLightColor = const Color(0xFF9BE7C6);
      leafDarkColor = const Color(0xFF7ED9B4);
      armColor = const Color(0xFF23A87D);
      bodyColor = const Color(0xFF34D399);
      bellyColor = const Color(0xFFEAFFF6);
      inkColor = const Color(0xFF0E1116);
      cheekColor = const Color(0xFFFF8AA0);
      feetColor = const Color(0xFF0F6E56);
      euroColor = const Color(0xFF0F6E56);
    } else {
      stemColor = primary.withValues(alpha: .55);
      leafLightColor = primary.withValues(alpha: .45);
      leafDarkColor = primary.withValues(alpha: .45);
      armColor = primary.withValues(alpha: .55);
      bodyColor = primary.withValues(alpha: .16);
      bellyColor = primary.withValues(alpha: .10);
      inkColor = primary;
      cheekColor = primary.withValues(alpha: .30);
      feetColor = primary.withValues(alpha: .55);
      euroColor = primary;
    }

    // Ombre au sol (ellipse cx=60 cy=113 rx=27 ry=5, noir 15 %).
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(60 * k, 113 * k),
        width: 54 * k,
        height: 10 * k,
      ),
      Paint()..color = Colors.black.withValues(alpha: .15),
    );

    // Tige sur la tête (rect 58,20 4×11 rx=2).
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(58 * k, 20 * k, 4 * k, 11 * k),
        Radius.circular(2 * k),
      ),
      Paint()..color = stemColor,
    );

    // Deux feuilles (courbes cubiques du SVG).
    final leafLeft = Path()
      ..moveTo(60 * k, 24 * k)
      ..cubicTo(60 * k, 14 * k, 52 * k, 9 * k, 44 * k, 11 * k)
      ..cubicTo(45 * k, 21 * k, 52 * k, 25 * k, 60 * k, 25 * k)
      ..close();
    canvas.drawPath(leafLeft, Paint()..color = leafLightColor);
    final leafRight = Path()
      ..moveTo(60 * k, 24 * k)
      ..cubicTo(60 * k, 15 * k, 68 * k, 11 * k, 76 * k, 13 * k)
      ..cubicTo(75 * k, 22 * k, 68 * k, 25 * k, 60 * k, 25 * k)
      ..close();
    canvas.drawPath(leafRight, Paint()..color = leafDarkColor);

    // Bras : ellipses 8×11 à (21,69)/(99,69), inclinées ±20°, sous le corps.
    for (final (cx, deg) in [(21.0, 20.0), (99.0, -20.0)]) {
      canvas.save();
      canvas.translate(cx * k, 69 * k);
      canvas.rotate(deg * math.pi / 180);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 16 * k, height: 22 * k),
        Paint()..color = armColor,
      );
      canvas.restore();
    }

    // Corps (path du SVG, tracé en unités viewBox puis transformé).
    final bodyPath = Path()
      ..moveTo(60, 27)
      ..cubicTo(87, 27, 99, 46, 99, 65)
      ..cubicTo(99, 91, 83, 105, 60, 105)
      ..cubicTo(37, 105, 21, 91, 21, 65)
      ..cubicTo(21, 46, 33, 27, 60, 27)
      ..close();
    canvas.drawPath(
      bodyPath.transform(Matrix4.diagonal3Values(k, k, 1).storage),
      Paint()..color = bodyColor,
    );

    // Ventre crème (ellipse cx=60 cy=73 rx=25 ry=23).
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(60 * k, 73 * k),
        width: 50 * k,
        height: 46 * k,
      ),
      Paint()..color = bellyColor,
    );

    // Sourcils (quadratiques, stroke arrondi 2.4).
    final browPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * k
      ..strokeCap = StrokeCap.round
      ..color = inkColor;
    canvas.drawPath(
      Path()
        ..moveTo(40 * k, 45 * k)
        ..quadraticBezierTo(47 * k, 41 * k, 53 * k, 44.5 * k),
      browPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(67 * k, 44.5 * k)
        ..quadraticBezierTo(73 * k, 41 * k, 80 * k, 45 * k),
      browPaint,
    );

    // Yeux r=9 à (47,56)/(73,56) + reflets blancs.
    for (final ex in [47.0, 73.0]) {
      canvas.drawCircle(
        Offset(ex * k, 56 * k),
        9 * k,
        Paint()..color = inkColor,
      );
    }
    for (final hx in [50.0, 76.0]) {
      canvas.drawCircle(
        Offset(hx * k, 52.5 * k),
        3 * k,
        Paint()..color = Colors.white,
      );
    }
    for (final sx in [44.0, 70.0]) {
      canvas.drawCircle(
        Offset(sx * k, 59 * k),
        1.5 * k,
        Paint()..color = Colors.white.withValues(alpha: .85),
      );
    }

    // Joues roses (r=6 à (35,66)/(85,66), opacité 55 %).
    for (final cx in [35.0, 85.0]) {
      canvas.drawCircle(
        Offset(cx * k, 66 * k),
        6 * k,
        Paint()..color = cheekColor.withValues(alpha: filled ? .55 : 1),
      );
    }

    // Bouche souriante + langue.
    canvas.drawPath(
      Path()
        ..moveTo(52 * k, 65 * k)
        ..quadraticBezierTo(60 * k, 76 * k, 68 * k, 65 * k)
        ..close(),
      Paint()..color = inkColor,
    );
    canvas.drawPath(
      Path()
        ..moveTo(55.5 * k, 70.5 * k)
        ..quadraticBezierTo(60 * k, 73.5 * k, 64.5 * k, 70.5 * k)
        ..close(),
      Paint()..color = cheekColor,
    );

    // « € » sur le ventre (baseline SVG y=92 → centre visuel ≈ 87).
    _glyph(canvas, '€', Offset(60 * k, 87 * k), 15 * k, euroColor);

    // Pieds (ellipses 8.5×5 à (49,105)/(71,105)).
    for (final fx in [49.0, 71.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fx * k, 105 * k),
          width: 17 * k,
          height: 10 * k,
        ),
        Paint()..color = feetColor,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.filled != filled;
}

/// Mot-symbole « Fakt » avec un point menthe.
class FaktWordmark extends StatelessWidget {
  final double fontSize;
  final bool alignRight;
  const FaktWordmark({
    super.key,
    this.fontSize = 22,
    this.alignRight = false,
  });
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -.6,
          color: theme.text,
        ),
        children: [
          const TextSpan(text: 'Fakt'),
          TextSpan(
            text: '.',
            style: TextStyle(color: theme.primary),
          ),
        ],
      ),
    );
  }
}

/// En-tête de marque. Logo + wordmark + badge de statut (optionnel) + action
/// à droite (optionnelle, ex. notifications). Coherent sur tous les écrans.
class FaktBrandHeader extends StatelessWidget {
  const FaktBrandHeader({
    super.key,
    this.onAction,
    this.actionIcon = Icons.account_circle_outlined,
    this.actionTooltip = 'Ouvrir ton espace',
    this.status,
    this.badge = 0,
    this.trailing,
  });

  final VoidCallback? onAction;
  final IconData actionIcon;
  final String actionTooltip;
  final String? status;
  final int badge;

  /// Slot optionnel entre le statut et l'action (ex. badge Premium).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            FaktLogo(size: 36),
            const SizedBox(width: 11),
            FaktWordmark(fontSize: 21),
            if (status != null) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.surfaceHigh,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: theme.border),
                ),
                child: Text(
                  status!,
                  style: TextStyle(
                    color: theme.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .6,
                  ),
                ),
              ),
            ],
            const Spacer(),
            if (trailing != null) ...[
              trailing!,
              const SizedBox(width: 8),
            ],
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.danger,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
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

/// Avatar « € » compact, utilisé dans les listes et notifications
/// (la mascotte est revenue en logo — ce badge reste l'alternative sobre).
class FaktGlyphBadge extends StatelessWidget {
  final double size;
  final IconData? icon;
  const FaktGlyphBadge({
    super.key,
    this.size = 36,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.primary.withValues(alpha: .22),
            theme.surfaceHigh,
          ],
        ),
        border: Border.all(
          color: theme.primary.withValues(alpha: .35),
        ),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * .48, color: theme.primary)
          : Text(
              '€',
              style: TextStyle(
                color: theme.primary,
                fontSize: size * .48,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
    );
  }
}
