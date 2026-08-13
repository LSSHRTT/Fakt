import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/visual_signature.dart';
import '../data/auth_repository.dart';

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
      setState(() => _error = 'Échec de l\'envoi. Réessayez.');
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
    return Scaffold(
      body: FaktBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: FaktSplitLayout(
                      leading: const FaktPageHero(
                        eyebrow: 'Ton copilote budget',
                        title: 'Les chiffres parlent. Tu décides.',
                        subtitle:
                            'MyFakt relie tes factures, les prix du marché et les prochaines actions dans une vue claire.',
                        icon: Icons.receipt_long_rounded,
                        trailing: FaktGlyphBadge(
                          size: 84,
                          icon: Icons.lock_open_rounded,
                        ),
                        footer: FaktSignalRail(
                          labels: ['Facture', 'Lecture', 'Marché', 'Action'],
                          active: 3,
                        ),
                      ),
                      content: FaktCard(
                        tone: FaktCardTone.raised,
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: FaktWordmark(fontSize: 26),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              _sent ? 'Plus qu’une étape' : 'Bienvenue',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _sent
                                  ? 'Le passage sécurisé vers ton espace.'
                                  : 'Connecte-toi sans mot de passe.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 24),
                            if (_sent) ...[
                              const FaktPill(
                                label: 'Code envoyé',
                                icon: Icons.mark_email_read_outlined,
                                color: AppColors.accent,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Entre le code à 6 chiffres envoyé à ${_email.text.trim()}.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 18),
                              TextField(
                                controller: _code,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                maxLength: 6,
                                autofocus: true,
                                autofillHints: const [
                                  AutofillHints.oneTimeCode,
                                ],
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 10,
                                ),
                                decoration: InputDecoration(
                                  hintText: '••••••',
                                  counterText: '',
                                  errorText: _error,
                                ),
                                onChanged: (v) {
                                  if (v.trim().length == 6 && !_verifying) {
                                    _verify();
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                              FaktButton(
                                onPressed: _verify,
                                loading: _verifying,
                                icon: Icons.login_rounded,
                                label: 'Se connecter',
                              ),
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: _verifying ? null : _changeEmail,
                                child: const Text('Modifier l’adresse e-mail'),
                              ),
                            ] else ...[
                              TextField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.email],
                                decoration: InputDecoration(
                                  labelText: 'Adresse e-mail',
                                  prefixIcon: const Icon(
                                    Icons.alternate_email_rounded,
                                  ),
                                  errorText: _error,
                                ),
                                onSubmitted: (_) => _submit(),
                              ),
                              const SizedBox(height: 16),
                              FaktButton(
                                onPressed: _submit,
                                loading: _sending,
                                icon: Icons.arrow_forward_rounded,
                                label: 'Recevoir mon code',
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Aucun mot de passe à retenir. Ton code est envoyé de façon sécurisée par e-mail.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
