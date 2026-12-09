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

  static final _saturate = ui.ColorFilter.matrix(_saturationMatrix(2.0));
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
        ? tint!.withValues(alpha: clear ? .18 : .28)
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
            const Color(0xFF7CFFC4).withValues(alpha: .45 * strength),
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
              Text(
                label,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text),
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
        child: SizedBox(width: size, height: size, child: AppIcon(icon, size: size * .48, color: AppColors.text)),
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

/// Barre d'onglets flottante en verre, façon iOS 26 : une goutte de verre
/// glisse d'un onglet à l'autre en s'étirant, et un bouton d'action central
/// (le scanner) dépasse de la barre.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
    required this.center,
  });

  /// 4 onglets : 2 à gauche du bouton central, 2 à droite.
  final List<GlassTab> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  final Widget center;

  @override
  Widget build(BuildContext context) {
    assert(tabs.length == 4);
    const barHeight = 68.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.paddingOf(context).bottom > 0 ? MediaQuery.paddingOf(context).bottom - 6 : 14),
      child: SizedBox(
        height: barHeight + 22,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            LiquidGlass(
              radius: barHeight / 2,
              grouped: false, // floute la liste qui défile dessous
              child: SizedBox(
                height: barHeight,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final slot = constraints.maxWidth / 5;
                    final visual = index < 2 ? index : index + 1; // saute la place centrale
                    return Stack(
                      children: [
                        // La goutte : glisse avec un rebond élastique.
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 520),
                          curve: Curves.easeOutBack,
                          left: slot * visual + 6,
                          top: 7,
                          width: slot - 12,
                          height: barHeight - 14,
                          child: LiquidGlass(
                            radius: (barHeight - 14) / 2,
                            tint: AppColors.green,
                            variant: GlassVariant.clear,
                            shadow: false,
                            backdrop: false, // déjà sur le verre de la barre
                            child: const SizedBox.expand(),
                          ),
                        ),
                        Row(
                          children: [
                            for (var v = 0; v < 5; v++)
                              if (v == 2)
                                SizedBox(width: slot)
                              else
                                _TabItem(
                                  width: slot,
                                  tab: tabs[v < 2 ? v : v - 1],
                                  selected: (v < 2 ? v : v - 1) == index,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    onChanged(v < 2 ? v : v - 1);
                                  },
                                ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            Positioned(top: 0, child: center),
          ],
        ),
      ),
    );
  }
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
                scale: selected ? 1.12 : 1,
                duration: const Duration(milliseconds: 380),
                curve: Curves.elasticOut,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: AppIcon(
                    tab.icon,
                    strokeWidth: selected ? 2.3 : 1.6,
                    key: ValueKey(selected),
                    color: selected ? AppColors.greenLight : color,
                    size: 25,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
                child: Text(tab.label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
