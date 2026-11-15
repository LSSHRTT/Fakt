import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Bloc imprimé de Fakt — plus une « carte ».
///
/// Un bordereau n'a pas de cartes flottantes : il a des blocs posés sur le
/// papier, délimités par un filet de 1 px, sans ombre ni dégradé. C'est ce qui
/// distingue l'app d'un dashboard fintech générique.
///
/// `accent` renforce le filet et ajoute un fond très légèrement teinté (bronze
/// pour Premium, vert pour une économie, rouge pour une hausse).
/// `shadow: true` réserve l'ombre dure (offset 3 px, sans flou) aux rares blocs
/// qui doivent littéralement se décoller de la page.
class GlassPane extends StatelessWidget {
  const GlassPane({
    super.key,
    required this.child,
    this.radius = AppRadius.lg,
    this.tint,
    this.accent,
    this.borderColor,
    this.padding = EdgeInsets.zero,
    this.shadow = false,
  });

  final Widget child;
  final double radius;
  final Color? tint;
  final Color? accent;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  /// Ombre dure « tampon » — à utiliser avec parcimonie.
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final rr = BorderRadius.circular(radius);
    final edge =
        borderColor ??
        (accent != null
            ? accent!.withValues(alpha: .45)
            : theme.border);
    final fill = tint ?? theme.surface;

    return Container(
      decoration: BoxDecoration(
        color: accent == null
            ? fill
            : Color.alphaBlend(
                accent!.withValues(alpha: theme.isDark ? .10 : .045),
                fill,
              ),
        borderRadius: rr,
        border: Border.all(color: edge),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: theme.text.withValues(alpha: theme.isDark ? .5 : .9),
                  offset: const Offset(3, 3),
                  blurRadius: 0,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      padding: padding,
      child: child,
    );
  }
}
