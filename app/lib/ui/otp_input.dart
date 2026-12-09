import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Saisie du code à 6 chiffres : six cases qui s'allument une à une.
/// Un vrai champ texte invisible est posé dessus, pour que iOS propose
/// le code reçu par e-mail au-dessus du clavier.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.controller,
    required this.onCompleted,
    this.length = 6,
    this.error = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onCompleted;
  final int length;
  final bool error;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _focus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  String _last = '';

  void _changed() {
    final text = widget.controller.text;
    if (text == _last) return; // simple déplacement du curseur
    // Tapotement léger à chaque chiffre (on en tape souvent : il reste discret).
    if (text.length > _last.length) HapticFeedback.lightImpact();
    _last = text;
    setState(() {});
    if (text.length == widget.length) widget.onCompleted(text);
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return SizedBox(
      height: 66,
      child: Stack(
        children: [
          Row(
            children: [
              for (var i = 0; i < widget.length; i++) ...[
                if (i > 0) SizedBox(width: i == widget.length ~/ 2 ? 14 : 8),
                Expanded(
                  child: _Box(
                    char: i < text.length ? text[i] : null,
                    active: _focus.hasFocus && i == text.length.clamp(0, widget.length - 1),
                    error: widget.error,
                  ),
                ),
              ],
            ],
          ),
          // Champ réel, transparent, qui capte le clavier et l'auto-remplissage.
          Positioned.fill(
            child: Opacity(
              opacity: .011,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: widget.length,
                showCursor: false,
                enableInteractiveSelection: false,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(color: Colors.transparent, fontSize: 1),
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.char, required this.active, required this.error});

  final String? char;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final borderColor = error
        ? AppColors.danger
        : active
            ? AppColors.green
            : char != null
                ? AppColors.green.withValues(alpha: .45)
                : Colors.white.withValues(alpha: .1);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: char != null ? AppColors.green.withValues(alpha: .08) : Colors.white.withValues(alpha: .04),
        border: Border.all(color: borderColor, width: active ? 2 : 1.2),
        boxShadow: active
            ? [BoxShadow(color: AppColors.green.withValues(alpha: .35), blurRadius: 18)]
            : const [],
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: char != null
            ? Text(
                char!,
                key: ValueKey(char),
                style: const TextStyle(fontSize: 28, letterSpacing: -1.3, fontWeight: FontWeight.w800, color: AppColors.text),
              )
            : active
                ? const _Caret(key: ValueKey('caret'))
                : const SizedBox.shrink(key: ValueKey('empty')),
      ),
    );
  }
}

class _Caret extends StatefulWidget {
  const _Caret({super.key});

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: Container(width: 2, height: 28, color: AppColors.green),
    );
  }
}
