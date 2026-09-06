import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fakt/core/theme/app_theme.dart';

/// Interaction unifiée : pression, clavier, focus et retour haptique.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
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
    if (widget.haptic) HapticFeedback.lightImpact();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppRadius.md);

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
          duration: reduceMotion ? Duration.zero : AppMotion.fast,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: _focused
                ? Border.all(
                    color: context.faktTheme.primary.withValues(alpha: .8),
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
              duration: reduceMotion ? Duration.zero : AppMotion.fast,
              curve: Curves.easeOutCubic,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
