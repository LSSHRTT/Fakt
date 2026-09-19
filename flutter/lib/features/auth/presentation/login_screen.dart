import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/fakt_brand.dart';
import 'package:fakt/core/widgets/fakt_ui.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/features/auth/data/auth_repository.dart';

/// Login fintech utilitaire : dense, lisible, sans décor superflu.
/// Palette slate/bleu acier ; accent bleu roi pour l'action primaire.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _repo = AuthRepository();
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _sending = false;
  bool _verifying = false;
  bool _sent = false;
  String? _error;

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Adresse e-mail invalide');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _repo.sendCode(email);
      setState(() => _sent = true);
    } catch (e) {
      // Message précis pour diagnostiquer (réseau vs erreur serveur SMTP).
      final msg = e.toString();
      setState(() => _error = "Échec de l'envoi : $msg");
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Entre le code à 6 chiffres reçu par e-mail');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      await _repo.verifyCode(_email.text.trim(), code);
      // La session s'ouvre : le routeur redirige automatiquement.
    } catch (e) {
      setState(() => _error = 'Code incorrect ou expiré. Réessaie.');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  void _changeEmail() {
    setState(() {
      _sent = false;
      _code.clear();
      _error = null;
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fakt = context.faktTheme;

    return Scaffold(
      backgroundColor: fakt.canvas,
      body: FaktBackground(
        tone: FaktBackgroundTone.brand,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Hero éditorial vertical : logo monumental + wordmark.
                    Column(
                      children: [
                        const FaktLogo(size: 64),
                        const SizedBox(height: AppSpace.md),
                        const FaktWordmark(fontSize: 30),
                        const SizedBox(height: AppSpace.lg),
                        Text(
                          _sent
                              ? 'Vérification'
                              : 'Ton argent, ta facture, ta décision.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: fakt.text,
                            letterSpacing: -.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _sent
                              ? 'Saisis le code envoyé à ${_email.text.trim()}'
                              : 'Accède à ton espace sans mot de passe.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: fakt.muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xxl),

                    // Formulaire en verre.
                    GlassPane(
                      radius: AppRadius.xl,
                      padding: const EdgeInsets.all(20),
                      child: AnimatedSwitcher(
                        duration: AppMotion.slow,
                        switchInCurve: AppMotion.emphasized,
                        switchOutCurve: AppMotion.exit,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, .04),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Column(
                          key: ValueKey<bool>(_sent),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_sent) ...[
                              // Champ code OTP
                              TextField(
                                controller: _code,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                maxLength: 6,
                                autofocus: true,
                                autofillHints: const [
                                  AutofillHints.oneTimeCode,
                                ],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 8,
                                  color: fakt.text,
                                ),
                                decoration: InputDecoration(
                                  hintText: '••••••',
                                  hintStyle: TextStyle(
                                    color: fakt.muted2.withValues(alpha: .4),
                                    letterSpacing: 8,
                                  ),
                                  counterText: '',
                                  errorText: _error,
                                  filled: true,
                                  fillColor: fakt.surfaceLow,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 18,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: fakt.border),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: fakt.border),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: fakt.primary,
                                      width: 1.5,
                                    ),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: fakt.danger),
                                  ),
                                ),
                                onChanged: (v) {
                                  if (v.trim().length == 6 && !_verifying) {
                                    _verify();
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: _verifying ? null : _verify,
                                style: FilledButton.styleFrom(
                                  backgroundColor: fakt.primary,
                                  foregroundColor: fakt.onPrimary,
                                  disabledBackgroundColor: fakt.primary
                                      .withValues(alpha: .4),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                                child: _verifying
                                    ? SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                fakt.onPrimary,
                                              ),
                                        ),
                                      )
                                    : const Text('Se connecter'),
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.center,
                                child: TextButton(
                                  onPressed: _verifying ? null : _changeEmail,
                                  style: TextButton.styleFrom(
                                    foregroundColor: fakt.muted,
                                    textStyle: const TextStyle(fontSize: 14),
                                  ),
                                  child: const Text(
                                    'Modifier l’adresse e-mail',
                                  ),
                                ),
                              ),
                            ] else ...[
                              // Champ email
                              TextField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.email],
                                style: TextStyle(
                                  fontSize: 15,
                                  color: fakt.text,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Adresse e-mail',
                                  labelStyle: TextStyle(
                                    color: fakt.muted,
                                    fontSize: 14,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.alternate_email_rounded,
                                    size: 20,
                                    color: fakt.muted2,
                                  ),
                                  errorText: _error,
                                  filled: true,
                                  fillColor: fakt.surfaceLow,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: fakt.border),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: fakt.border),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: fakt.primary,
                                      width: 1.5,
                                    ),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: fakt.danger),
                                  ),
                                ),
                                onSubmitted: (_) => _submit(),
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: _sending ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: fakt.primary,
                                  foregroundColor: fakt.onPrimary,
                                  disabledBackgroundColor: fakt.primary
                                      .withValues(alpha: .4),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                                child: _sending
                                    ? SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                fakt.onPrimary,
                                              ),
                                        ),
                                      )
                                    : const Text('Recevoir mon code'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Note de sécurité discrète en bas
                    if (!_sent) ...[
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: fakt.muted2,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Authentification sécurisée par e-mail',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: fakt.muted2,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ],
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
