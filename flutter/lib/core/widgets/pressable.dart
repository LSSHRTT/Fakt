import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fakt/core/theme/app_theme.dart';

/// Interaction unifiée : pression, clavier, focus, retour haptique.
///
/// Une seule règle de mouvement pour toute l'app : l'élément s'enfonce
/// légèrement (0.97) et s'assombrit un peu. Pas de rebond, pas d'onde
/// Material : la surface bouge, elle ne clignote pas.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
    this.haptic = true,
    this.borderRadius,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;
  final BorderRadius? borderRadius;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _focused = false;

  void _setDown(bool value) {
    if (widget.onTap == null || _down == value) return;
    setState(() => _down = value);
  }

  void _activate() {
    if (widget.onTap == null) return;
    if (widget.haptic) HapticFeedback.selectionClick();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final reduceMotion = context.faktReduceMotion;
    final theme = context.faktTheme;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppRadius.md);
    final duration = reduceMotion ? Duration.zero : AppMotion.fast;

    return Semantics(
      button: enabled,
      enabled: enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.enter,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: _focused
                ? Border.all(
                    color: theme.primary.withValues(alpha: .85),
                    width: 2,
                  )
                : null,
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: enabled ? (_) => _setDown(true) : null,
            onTapCancel: enabled ? () => _setDown(false) : null,
            onTapUp: enabled ? (_) => _setDown(false) : null,
            onTap: enabled ? _activate : null,
            child: AnimatedScale(
              scale: _down && !reduceMotion ? widget.scale : 1,
              duration: duration,
              curve: AppMotion.enter,
              child: AnimatedOpacity(
                opacity: _down ? .82 : 1,
                duration: duration,
                curve: AppMotion.enter,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
