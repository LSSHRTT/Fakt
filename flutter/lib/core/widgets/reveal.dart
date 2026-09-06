import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';

/// Apparition douce (fondu + léger glissement) avec délai.
/// Sert à animer l'entrée des écrans en cascade.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.slow,
    this.offset = 16,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final Duration _total = widget.delay + widget.duration;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _total == Duration.zero
        ? const Duration(milliseconds: 1)
        : _total,
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Interval(
      _total.inMilliseconds == 0
          ? 0
          : widget.delay.inMilliseconds / _total.inMilliseconds,
      1,
      curve: AppMotion.enter,
    ),
  );

  bool _motionConfigured = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _c.value = 1;
      _c.stop();
      _motionConfigured = true;
    } else if (!_motionConfigured) {
      _motionConfigured = true;
      _c.forward();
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
    if (reduceMotion) return widget.child;
    return AnimatedBuilder(
      animation: _a,
      builder: (_, child) => Opacity(
        opacity: _a.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _a.value) * widget.offset),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Enrobe une liste d'enfants avec un délai croissant (entrée en cascade).
List<Widget> staggered(
  List<Widget> children, {
  Duration start = const Duration(milliseconds: 30),
  Duration step = const Duration(milliseconds: 45),
  Duration maxDelay = const Duration(milliseconds: 420),
}) => [
  for (var i = 0; i < children.length; i++)
    FadeSlideIn(
      delay: Duration(
        milliseconds: (start.inMilliseconds + step.inMilliseconds * i)
            .clamp(0, maxDelay.inMilliseconds)
            .toInt(),
      ),
      child: children[i],
    ),
];
