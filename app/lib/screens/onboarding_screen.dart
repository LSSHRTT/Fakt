import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets.dart';

/// Premier lancement : prénom (facultatif) + code postal (comparaison régionale).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _name = TextEditingController();
  final _postal = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _postal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cp = _postal.text.trim();
    if (!RegExp(r'^\d{5}$').hasMatch(cp)) {
      showError(context, 'Le code postal fait 5 chiffres.');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance.saveProfile(firstName: _name.text.trim().isEmpty ? null : _name.text, postalCode: cp);
      widget.onDone();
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () => AuthService.instance.signOut(),
            child: const Text('Se déconnecter', style: TextStyle(color: AppColors.muted)),
          ),
        ],
      ),
      body: Aurora(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Kicker('Dernière étape'),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Bienvenue '),
                      TextSpan(
                        text: 'chez toi.',
                        style: AppType.display(40, italic: true, weight: 360, color: AppColors.green),
                      ),
                    ],
                  ),
                  style: AppType.display(40, weight: 330, height: 1.05),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Ton code postal sert à comparer tes factures aux prix de ta région. Il ne sera jamais partagé.',
                  style: TextStyle(color: AppColors.muted, fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Prénom (facultatif)'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _postal,
                  keyboardType: TextInputType.number,
                  maxLength: 5,
                  onSubmitted: (_) => _save(),
                  decoration: const InputDecoration(labelText: 'Code postal', counterText: ''),
                ),
                const SizedBox(height: 22),
                FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Enregistrement…' : 'C’est parti')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
