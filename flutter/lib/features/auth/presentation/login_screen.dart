import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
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
    setState(() { _sending = true; _error = null; });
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
    setState(() { _verifying = true; _error = null; });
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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: BobbingMascot(size: 112)),
              const SizedBox(height: 14),
              const Center(child: FaktWordmark(fontSize: 34)),
              const SizedBox(height: 6),
              Text('Reprends le contrôle de tes dépenses',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 36),
              if (_sent) ...[
                const Icon(Icons.mark_email_read_outlined, size: 56, color: AppColors.accent),
                const SizedBox(height: 16),
                Text(
                  'Code envoyé à ${_email.text.trim()}.\nEntre le code à 6 chiffres reçu par e-mail.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  autofocus: true,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 12),
                  decoration: InputDecoration(
                    hintText: '••••••',
                    counterText: '',
                    border: const OutlineInputBorder(),
                    errorText: _error,
                  ),
                  onChanged: (v) {
                    if (v.trim().length == 6 && !_verifying) _verify();
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _verifying ? null : _verify,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: AppColors.accent,
                    foregroundColor: const Color(0xFF04130C),
                  ),
                  child: _verifying
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Se connecter'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _verifying ? null : _changeEmail,
                  child: const Text('Modifier l\'adresse e-mail'),
                ),
              ] else ...[
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: 'Adresse e-mail',
                    border: const OutlineInputBorder(),
                    errorText: _error,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _sending ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: AppColors.accent,
                    foregroundColor: const Color(0xFF04130C),
                  ),
                  child: _sending
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Recevoir mon code'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
