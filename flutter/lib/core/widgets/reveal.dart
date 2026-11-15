import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';

/// Apparition douce (fondu + léger glissement) avec délai.
///
/// Contrat de mouvement Fakt : 120–480 ms, `transform`/`opacity` uniquement,
/// `RepaintBoundary`, désactivé si `MediaQuery.disableAnimations`.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.slow,
    this.offset = 12,
    this.axis = Axis.vertical,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;
  final Axis axis;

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

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.faktReduceMotion) {
      _c.value = 1;
      _c.stop();
      _started = true;
    } else if (!_started) {
      _started = true;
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
    if (context.faktReduceMotion) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _a,
        builder: (_, child) {
          final t = _a.value;
          final shift = widget.offset * (1 - t);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: widget.axis == Axis.vertical
                  ? Offset(0, shift)
                  : Offset(shift, 0),
              child: child,
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Enrobe une liste d'enfants avec un délai croissant (entrée en cascade).
List<Widget> staggered(
  List<Widget> children, {
  Duration start = const Duration(milliseconds: 30),
  Duration step = const Duration(milliseconds: 45),
  Duration maxDelay = const Duration(milliseconds: 360),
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
