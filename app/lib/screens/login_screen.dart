import 'package:flutter/material.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets.dart';

/// Connexion en deux temps : e-mail, puis code à 6 chiffres reçu par e-mail.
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

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _emailOk => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());

  Future<void> _sendCode() async {
    if (!_emailOk) {
      showError(context, 'Entre une adresse e-mail valide.');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance.sendCode(_email.text);
      if (mounted) setState(() => _codeSent = true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_code.text.trim().length < 6) {
      showError(context, 'Le code fait 6 chiffres.');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance.verifyCode(_email.text, _code.text);
      // AuthGate prend le relais dès que la session existe.
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Aurora(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Reveal(child: Center(child: AppLogo(size: 84))),
                    const SizedBox(height: 28),
                    Reveal(
                      delay: 100,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Tu paies trop.\n'),
                            TextSpan(
                              text: 'On te dit combien.',
                              style: AppType.display(
                                38,
                                italic: true,
                                weight: 360,
                                color: AppColors.green,
                                height: 1.05,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: AppType.display(38, weight: 330, height: 1.05),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Scanne une facture, MyFakt la compare aux prix du marché et te montre l’économie possible.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 15, height: 1.4),
                    ),
                    const SizedBox(height: 36),
                    if (!_codeSent) ...[
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.email],
                        onSubmitted: (_) => _sendCode(),
                        decoration: const InputDecoration(labelText: 'Ton adresse e-mail'),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _sendCode,
                        child: _busy ? const _Spinner() : const Text('Recevoir mon code'),
                      ),
                    ] else ...[
                      Text(
                        'Code envoyé à ${_email.text.trim()}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _code,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        style: AppType.data(size: 26, weight: 600).copyWith(letterSpacing: 10),
                        onSubmitted: (_) => _verify(),
                        decoration: const InputDecoration(labelText: 'Code à 6 chiffres', counterText: ''),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _verify,
                        child: _busy ? const _Spinner() : const Text('Me connecter'),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _codeSent = false;
                                _code.clear();
                              }),
                        child: const Text('Changer d’adresse ou renvoyer un code'),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => openLink(context, AppConfig.cguUrl),
                          child: const Text('Conditions', style: TextStyle(color: AppColors.muted)),
                        ),
                        TextButton(
                          onPressed: () => openLink(context, AppConfig.privacyUrl),
                          child: const Text('Confidentialité', style: TextStyle(color: AppColors.muted)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 22,
    height: 22,
    child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.background),
  );
}
