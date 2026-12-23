import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'motion.dart' show Pressable;
import 'app_icons.dart';

/// « Liquid Glass » d'iOS 26, à la manière de Glisse (github.com/0kzh/glisse),
/// réécrit en Flutter : le verre floute ET sature ce qui passe dessous,
/// s'éclaire sur son bord (reflet spéculaire) et garde un léger voile.
/// Comme le dit Glisse : le verre a besoin de quelque chose derrière lui
/// (ici le fond aurore et le contenu qui défile).
enum GlassVariant {
  /// Voile dépoli : le contenu reste lisible sur n'importe quoi.
  regular,

  /// Presque transparent, pour poser sur une photo avec un contenu gras.
  clear,
}

class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.variant = GlassVariant.regular,
    this.tint,
    this.shadow = true,
    this.grouped = true,
    this.backdrop = true,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final GlassVariant variant;

  /// Teinte facultative (ex. vert pour une action principale).
  final Color? tint;
  final bool shadow;

  /// Partage la lecture du fond avec les autres verres de l'écran
  /// (`BackdropGroup`). À désactiver pour un verre qui doit flouter le
  /// contenu qui défile sous lui (barre d'onglets).
  final bool grouped;

  /// Faux pour un verre posé sur un autre verre : pas de second flou,
  /// seulement la teinte et le liseré (bien moins coûteux).
  final bool backdrop;

  static final _saturate = ui.ColorFilter.matrix(_saturationMatrix(1.3));
  static final _regularFilter = ui.ImageFilter.compose(
    outer: _saturate,
    inner: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
  );
  static final _clearFilter = ui.ImageFilter.compose(
    outer: _saturate,
    inner: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
  );

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final clear = variant == GlassVariant.clear;
    final fill = tint != null
        // Une teinte déjà transparente garde son opacité ; une teinte pleine
        // est ramenée à un voile léger.
        ? (tint!.a < 1 ? tint! : tint!.withValues(alpha: clear ? .18 : .28))
        : Colors.white.withValues(alpha: clear ? .03 : .07);
    final filter = clear ? _clearFilter : _regularFilter;

    final body = CustomPaint(
      foregroundPainter: _RimPainter(radius: radius, strength: clear ? .8 : 1),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: shape,
          color: fill,
          // Lumière qui tombe du haut, comme sur le verre d'iOS.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: clear ? .08 : .12),
              fill,
              fill,
            ],
            stops: const [0, .45, 1],
          ),
        ),
        child: child,
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: shadow
            ? [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 30, offset: const Offset(0, 14))]
            : null,
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: !backdrop
            ? body
            : grouped
            ? BackdropFilter.grouped(filter: filter, child: body)
            : BackdropFilter(filter: filter, child: body),
      ),
    );
  }
}

/// Bord lumineux : fort en haut à gauche, plus discret en bas à droite.
class _RimPainter extends CustomPainter {
  _RimPainter({required this.radius, required this.strength});

  final double radius;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(.6), Radius.circular(radius));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: .55 * strength),
            Colors.white.withValues(alpha: .06 * strength),
            Colors.white.withValues(alpha: .04 * strength),
            Colors.white.withValues(alpha: .22 * strength),
          ],
          stops: const [0, .35, .7, 1],
        ).createShader(rect),
    );
    // Reflet spéculaire : la lumière accroche le coin haut-gauche du verre.
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.85, -1.1),
          radius: 1.1,
          colors: [Colors.white.withValues(alpha: .20 * strength), Colors.white.withValues(alpha: 0)],
        ).createShader(rect),
    );
    canvas.restore();
    // Second liseré intérieur, très fin : donne l'épaisseur du verre.
    canvas.drawRRect(
      rrect.deflate(1.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: .14 * strength),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RimPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.strength != strength;
}

List<double> _saturationMatrix(double s) {
  const r = .2126, g = .7152, b = .0722;
  final i = 1 - s;
  return [
    r * i + s, g * i, b * i, 0, 0,
    r * i, g * i + s, b * i, 0, 0,
    r * i, g * i, b * i + s, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

// ─────────────────────────── Bouton de verre ───────────────────────────

/// Bouton secondaire en verre (le principal reste le bouton vert plein).
class GlassButton extends StatelessWidget {
  const GlassButton({super.key, required this.label, required this.onTap, this.icon, this.height = 54});

  final String label;
  final VoidCallback? onTap;
  final AppIconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: LiquidGlass(
        radius: height / 2.6,
        shadow: false,
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                AppIcon(icon!, size: 20, color: AppColors.text),
                const SizedBox(width: 10),
              ],
              // Texte agrandi (Dynamic Type) : le libellé rétrécit au lieu de déborder.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pastille ronde en verre (retour, fermer…).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onTap, this.size = 44, this.tooltip});

  final AppIconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Pressable(
      onTap: onTap,
      child: LiquidGlass(
        grouped: false, // souvent posée au-dessus d'une liste qui défile
        radius: size / 2,
        shadow: false,
        // Centrée : sans cela, l'icône s'étire à la taille du bouton.
        child: SizedBox.square(dimension: size, child: Center(child: AppIcon(icon, size: size * .48, color: AppColors.text))),
      ),
    );
    return tooltip == null ? button : Semantics(label: tooltip, button: true, child: button);
  }
}

// ─────────────────────────── Barre d'onglets ───────────────────────────

class GlassTab {
  const GlassTab({required this.icon, required this.label});

  final AppIconData icon;
  final String label;
}

/// Barre d'onglets flottante en verre, façon iOS 26 : une capsule neutre, une
/// pastille claire qui glisse sous l'onglet actif, et au centre le bouton
/// d'action principal (le scanner), seule touche de couleur de la barre.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
    required this.onScan,
  });

  /// Deux onglets, de part et d'autre du bouton Scanner.
  final List<GlassTab> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onScan;

  static const height = 66.0;
  static const _scanWidth = 132.0;

  @override
  Widget build(BuildContext context) {
    assert(tabs.length == 2);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 0, 14, bottom > 0 ? bottom - 8 : 14),
        child: LiquidGlass(
          radius: height / 2,
          grouped: false, // floute la liste qui défile dessous
          child: SizedBox(
            height: height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slot = (constraints.maxWidth - 8 - _scanWidth) / 2;
                Widget tab(int i) => _TabItem(
                      width: slot,
                      tab: tabs[i],
                      selected: i == index,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onChanged(i);
                      },
                    );
                return Stack(
                  children: [
                    // La pastille : glisse avec un léger rebond.
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 460),
                      curve: Curves.easeOutBack,
                      left: 4 + (index == 0 ? 0 : slot + _scanWidth),
                      top: 4,
                      width: slot,
                      height: height - 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .13),
                          borderRadius: BorderRadius.circular((height - 8) / 2),
                          border: Border.all(color: Colors.white.withValues(alpha: .10)),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          tab(0),
                          SizedBox(width: _scanWidth, child: Center(child: ScanTabButton(onTap: onScan))),
                          tab(1),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton Scanner au centre de la barre : viseur dessiné et son nom.
class ScanTabButton extends StatelessWidget {
  const ScanTabButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Scanner une facture',
      child: Pressable(
        onTap: onTap,
        scale: .94,
        child: Container(
          height: 52,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF5CFFAE), Color(0xFF12D877)],
            ),
            boxShadow: [
              BoxShadow(color: AppColors.green.withValues(alpha: .30), blurRadius: 12, offset: const Offset(0, 3)),
            ],
          ),
          child: const ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: 20, height: 20, child: CustomPaint(painter: _ViewfinderPainter(Color(0xFF02140B)))),
                  SizedBox(width: 9),
                  Text(
                    'Scanner',
                    style: TextStyle(fontFamily: 'Sora', fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF02140B)),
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

/// Viseur : quatre coins arrondis et une ligne de lecture au milieu.
class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width, h = size.height, arm = w * .3, r = w * .14;
    for (final (dx, dy) in const [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)]) {
      final x = dx * w, y = dy * h;
      final sx = dx == 0 ? 1 : -1, sy = dy == 0 ? 1 : -1;
      canvas.drawPath(
        Path()
          ..moveTo(x, y + sy * arm)
          ..lineTo(x, y + sy * r)
          ..quadraticBezierTo(x, y, x + sx * r, y)
          ..lineTo(x + sx * arm, y),
        paint,
      );
    }
    canvas.drawLine(Offset(w * .24, h / 2), Offset(w * .76, h / 2), paint);
  }

  @override
  bool shouldRepaint(_ViewfinderPainter old) => old.color != color;
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.width, required this.tab, required this.selected, required this.onTap});

  final double width;
  final GlassTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.text : AppColors.muted;
    return Semantics(
      selected: selected,
      button: true,
      label: tab.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.06 : 1,
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                child: AppIcon(
                  tab.icon,
                  strokeWidth: selected ? 2.1 : 1.5,
                  color: color,
                  size: 23,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 12,
                  letterSpacing: -.1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
