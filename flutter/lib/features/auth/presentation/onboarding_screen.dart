import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../data/auth_repository.dart';

/// Onboarding minimal : on demande seulement le code postal (suffit à la
/// comparaison marché). Moins on demande, mieux c'est (confidentialité + UX).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _repo = AuthRepository();
  final _postal = TextEditingController();
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final cp = _postal.text.trim();
    if (cp.length != 5 || int.tryParse(cp) == null) {
      setState(() => _error = 'Code postal invalide (5 chiffres)');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await _repo.saveProfile(postalCode: cp);
      if (mounted) context.go('/');
    } catch (_) {
      setState(() { _saving = false; _error = 'Échec de l\'enregistrement.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bienvenue 👋')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            const Center(child: BobbingMascot(size: 96)),
            const SizedBox(height: 24),
            Text('Ton code postal', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Il nous sert uniquement à comparer tes factures aux prix de ta région.',
                style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 24),
            TextField(
              controller: _postal,
              keyboardType: TextInputType.number,
              maxLength: 5,
              decoration: InputDecoration(
                labelText: 'Code postal',
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: AppColors.accent,
                foregroundColor: const Color(0xFF04130C),
              ),
              child: _saving
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Commencer'),
            ),
          ],
        ),
      ),
    );
  }
}
