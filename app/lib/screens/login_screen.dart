import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../ui/otp_input.dart';
import '../widgets.dart';
import '../ui/app_icons.dart';

/// Connexion en deux temps (e-mail, puis code à 6 chiffres), sur fond aurore,
/// avec mascotte flottante et carte de verre qui change de contenu en glissant.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  bool _sent = false;
  bool _codeError = false;
  bool _success = false;
  int _shake = 0;
  int _resendIn = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _emailOk => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendIn = 45);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _resendIn <= 1) {
        t.cancel();
        if (mounted) setState(() => _resendIn = 0);
        return;
      }
      setState(() => _resendIn--);
    });
  }

  Future<void> _sendCode() async {
    FocusScope.of(context).unfocus();
    if (!_emailOk) {
      setState(() => _shake++);
      showError(context, 'Entre une adresse e-mail valide.');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance.sendCode(_email.text);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      // Le bouton devient une coche, puis on passe à la saisie du code.
      setState(() {
        _busy = false;
        _sent = true;
      });
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      setState(() {
        _sent = false;
        _codeSent = true;
        _codeError = false;
        _code.clear();
      });
      _startCountdown();
    } catch (e) {
      if (mounted) {
        setState(() => _shake++);
        showError(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify(String code) async {
    if (_busy || code.length < 6) return;
    setState(() {
      _busy = true;
      _codeError = false;
    });
    try {
      await AuthService.instance.verifyCode(_email.text, code);
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      // AuthGate bascule dès que la session existe ; la coche s'affiche
      // pendant la transition.
      setState(() => _success = true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _codeError = true;
        _shake++;
        _code.clear();
      });
      showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: AuroraBackground(
        intensity: 1.2,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        height: keyboard ? 12 : 40,
                      ),
                      _Hero(compact: keyboard),
                      const Spacer(),
                      const SizedBox(height: 24),
                      Reveal(
                        delay: const Duration(milliseconds: 650),
                        offset: 60,
                        child: Shake(
                          trigger: _shake,
                          child: LiquidGlass(
                            radius: 32,
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                            child: AnimatedSize(
                              duration: const Duration(milliseconds: 420),
                              curve: Curves.easeOutCubic,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 480),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) => FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(begin: const Offset(.2, 0), end: Offset.zero)
                                        .animate(animation),
                                    child: child,
                                  ),
                                ),
                                child: _success
                                    ? const _SuccessStep(key: ValueKey('success'))
                                    : _codeSent
                                        ? _codeStep()
                                        : _emailStep(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Reveal(
                        delay: const Duration(milliseconds: 900),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton(
                              onPressed: () => openLink(context, AppConfig.cguUrl),
                              child: const Text('Conditions', style: TextStyle(color: AppColors.muted)),
                            ),
                            const Text('·', style: TextStyle(color: AppColors.muted)),
                            TextButton(
                              onPressed: () => openLink(context, AppConfig.privacyUrl),
                              child: const Text('Confidentialité', style: TextStyle(color: AppColors.muted)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _emailStep() {
    return Column(
      key: const ValueKey('email'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Connexion ou inscription',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -.3)),
        const SizedBox(height: 4),
        const Text('Pas de mot de passe : on t’envoie un code.',
            style: TextStyle(color: AppColors.muted, fontSize: 14)),
        const SizedBox(height: 18),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          textInputAction: TextInputAction.send,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => _sendCode(),
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: 'ton@email.fr',
            prefixIcon: const AppIcon(AppIcons.mail, color: AppColors.muted),
            suffixIcon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
              child: _emailOk
                  ? const AppIcon(AppIcons.checkCircle, color: AppColors.green, key: ValueKey('ok'))
                  : const SizedBox.shrink(key: ValueKey('no')),
            ),
            fillColor: Colors.white.withValues(alpha: .05),
          ),
        ),
        const SizedBox(height: 16),
        GradientButton(
          label: 'Recevoir mon code',
          icon: AppIcons.forward,
          busy: _busy,
          success: _sent,
          onTap: _sendCode,
        ),
      ],
    );
  }

  Widget _codeStep() {
    return Column(
      key: const ValueKey('code'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.green.withValues(alpha: .15),
              ),
              child: const AppIcon(AppIcons.mailOpen, color: AppColors.green),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Vérifie ta boîte mail',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.3)),
                  Text(
                    _email.text.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            GlassIconButton(
              icon: AppIcons.edit,
              size: 38,
              tooltip: 'Changer d’adresse',
              onTap: _busy
                  ? null
                  : () => setState(() {
                        _codeSent = false;
                        _code.clear();
                      }),
            ),
          ],
        ),
        const SizedBox(height: 20),
        OtpInput(controller: _code, error: _codeError, onCompleted: _verify),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _busy
              ? const Row(
                  key: ValueKey('checking'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 10),
                    Text('Vérification…', style: TextStyle(color: AppColors.muted)),
                  ],
                )
              : TextButton(
                  key: ValueKey('resend${_resendIn > 0}'),
                  onPressed: _resendIn > 0 ? null : _sendCode,
                  child: Text(
                    _resendIn > 0 ? 'Renvoyer un code dans $_resendIn s' : 'Renvoyer un code',
                    style: TextStyle(color: _resendIn > 0 ? AppColors.muted : AppColors.green),
                  ),
                ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Reveal(
          offset: 40,
          child: Floating(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(color: AppColors.green.withValues(alpha: .45), blurRadius: 60, spreadRadius: -4),
                ],
              ),
              child: AnimatedScale(
                scale: compact ? .62 : 1,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                child: const AppLogo(size: 104),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          child: compact
              ? const SizedBox(width: double.infinity)
              : Column(
                  children: [
                    const SizedBox(height: 30),
                    const Reveal(
                      index: 2,
                      child: Text(
                        'Tu paies trop.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, height: 1.05, letterSpacing: -1),
                      ),
                    ),
                    Reveal(
                      index: 3,
                      child: ShaderMask(
                        shaderCallback: (rect) => AppGradients.primary.createShader(rect),
                        child: const Text(
                          'Récupère ton argent.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                            letterSpacing: -1,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Reveal(
                      index: 4,
                      child: Text(
                        'Découvre en une photo ce que tes factures te coûtent en trop, et garde-le pour toi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 15, height: 1.45),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Reveal(index: 5, child: _Chip('💶', 'Plus d’argent chaque mois')),
                        Reveal(index: 6, child: _Chip('🧘', 'Zéro paperasse')),
                        Reveal(index: 7, child: _Chip('✅', 'Le juste prix')),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.emoji, this.label);

  final String emoji;
  final String label;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: 20,
      shadow: false,
      variant: GlassVariant.clear,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Text('$emoji  $label', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }
}

class _SuccessStep extends StatelessWidget {
  const _SuccessStep({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (context, v, child) => Transform.scale(scale: v, child: child),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(AppIcons.checkCircle, color: AppColors.green, size: 64),
              SizedBox(height: 10),
              Text('C’est bon, bienvenue !', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}
