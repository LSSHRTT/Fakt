import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Marque Fakt dessinée en CustomPaint (pas d'asset, pas de dépendance SVG).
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

/// Logo Fakt : carré à coin arrondi (menthe), trace monnaie stylisée et
/// glyphe € centré. Conçu pour fonctionner aussi bien sur fond sombre
/// (mode par défaut) que sur le fond clair du fallback.
class FaktLogo extends StatelessWidget {
  final double size;
  final bool filled;
  const FaktLogo({super.key, this.size = 40, this.filled = true});
  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _LogoPainter(
          fillColor: filled
              ? context.faktTheme.primary
              : Colors.transparent,
          inkColor: filled
              ? context.faktTheme.onPrimary
              : context.faktTheme.primary,
          borderColor: context.faktTheme.primary,
        ),
      );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({
    required this.fillColor,
    required this.inkColor,
    required this.borderColor,
  });

  final Color fillColor;
  final Color inkColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * .08, s * .08, s * .84, s * .84),
      Radius.circular(s * .22),
    );
    if (fillColor != Colors.transparent) {
      canvas.drawRRect(r, Paint()..color = fillColor);
    }
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * (fillColor == Colors.transparent ? .12 : .04)
        ..color = borderColor.withValues(
          alpha: fillColor == Colors.transparent ? 1 : .35,
        ),
    );

    // Trois barres monétaires stylisées à gauche (signal « finance »).
    final bars = <double>[.36, .28, .42];
    final barLeft = s * .20;
    final barTop = s * .34;
    final barH = s * .04;
    for (var i = 0; i < bars.length; i++) {
      final w = s * bars[i];
      final y = barTop + i * (barH + s * .03);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barLeft, y, w, barH),
          Radius.circular(barH / 2),
        ),
        Paint()..color = inkColor.withValues(alpha: .82),
      );
    }

    // Glyphe €.
    _glyph(canvas, '€', Offset(s * .68, s * .5), s * .32, inkColor);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.inkColor != inkColor ||
      oldDelegate.borderColor != borderColor;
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
/// (remplace la mascotte par un glyphe financier plus sobre).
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

/// Anneau décoratif qui pulse — utile autour d'un chiffre ou d'une icône
/// en attente (remplace la pulsation de la mascotte disparue).
class PulsingHalo extends StatefulWidget {
  final double size;
  final Color color;
  final Widget child;
  const PulsingHalo({
    super.key,
    required this.child,
    this.size = 96,
    this.color = const Color(0xFF4ADE80),
  });

  @override
  State<PulsingHalo> createState() => _PulsingHaloState();
}

class _PulsingHaloState extends State<PulsingHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _ring(double phase) {
    final t = (_c.value + phase) % 1.0;
    final size = widget.size + t * 80;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: widget.color.withValues(alpha: (1 - t) * .45),
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size + 80,
      height: widget.size + 80,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(
          alignment: Alignment.center,
          children: [
            _ring(0),
            _ring(.5),
            widget.child,
          ],
        ),
      ),
    );
  }
}
