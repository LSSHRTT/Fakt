import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Boîte à outils de mouvement Fakt.
///
/// Tout ce qui bouge dans l'app passe par ici : une durée du barème
/// (`AppMotion`), un seul type de transformation, et un respect strict du
/// réglage système « Réduire les animations ».

/// Retours haptiques normalisés (un seul endroit à changer).
abstract final class FaktHaptics {
  /// Sélection d'onglet, de filtre, de carte.
  static void select() => HapticFeedback.selectionClick();

  /// Action confirmée (scan lancé, lettre générée).
  static void impact() => HapticFeedback.lightImpact();

  /// Succès (achat, export terminé).
  static void success() => HapticFeedback.mediumImpact();
}

/// Compteur animé : le chiffre « monte » une fois à l'apparition.
///
/// Les données ne sont jamais inventées : la valeur cible est celle du métier.
/// On n'anime que la transition de 0 vers cette valeur, une seule fois.
class FaktCountUp extends StatelessWidget {
  const FaktCountUp({
    super.key,
    required this.value,
    this.style,
    this.prefix,
    this.suffix,
    this.color,
    this.duration = AppMotion.entrance,
    this.groupDigits = true,
    this.textAlign,
  });

  final num value;
  final TextStyle? style;
  final String? prefix;
  final String? suffix;
  final Color? color;
  final Duration duration;
  final bool groupDigits;
  final TextAlign? textAlign;

  static String formatNumber(num v, {bool group = true}) {
    if (!group) {
      return v is int ? '$v' : v.toStringAsFixed(v % 1 == 0 ? 0 : 2);
    }
    final rounded = v.round();
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('\u202F');
      buffer.write(digits[i]);
    }
    return '${rounded < 0 ? '−' : ''}$buffer';
  }

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.titleMedium;
    Widget render(String text) => Text(
      '${prefix ?? ''}$text${suffix ?? ''}',
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: base?.copyWith(
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    final target = value.toDouble();
    if (context.faktReduceMotion || duration == Duration.zero || target == 0) {
      return render(formatNumber(value, group: groupDigits));
    }

    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: target),
        duration: duration,
        curve: AppMotion.enter,
        builder: (context, v, _) => render(formatNumber(v, group: groupDigits)),
      ),
    );
  }
}

/// Pile d'onglets qui **conserve l'état** de chaque onglet et fond l'entrée du
/// suivant (opacité + glissement de 8 px). Remplace `IndexedStack` : même
/// coût mémoire, mais la navigation raconte quelque chose.
class FaktTabStack extends StatelessWidget {
  const FaktTabStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = AppMotion.standard,
  });

  final int index;
  final List<Widget> children;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final reduce = context.faktReduceMotion;
    final d = reduce ? Duration.zero : duration;
    final active = index.clamp(0, children.length - 1);

    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          _TabSlot(
            active: i == active,
            duration: d,
            child: children[i],
          ),
      ],
    );
  }
}

class _TabSlot extends StatelessWidget {
  const _TabSlot({
    required this.active,
    required this.duration,
    required this.child,
  });

  final bool active;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = IgnorePointer(
      ignoring: !active,
      child: ExcludeSemantics(
        excluding: !active,
        child: TickerMode(
          enabled: active,
          child: AnimatedOpacity(
            opacity: active ? 1 : 0,
            duration: duration,
            curve: AppMotion.enter,
            child: AnimatedSlide(
              offset: active ? Offset.zero : const Offset(0, .012),
              duration: duration,
              curve: AppMotion.enter,
              child: RepaintBoundary(child: child),
            ),
          ),
        ),
      ),
    );

    // Les onglets inactifs restent dans l'arbre (état préservé) mais ne
    // captent ni le toucher ni le focus. Le dernier peint est l'onglet actif
    // dans `FaktTabStack` (il est donc toujours au-dessus).
    return content;
  }
}
