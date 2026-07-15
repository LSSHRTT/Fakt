import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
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
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _repo.saveProfile(postalCode: cp);
      if (mounted) context.go('/');
    } catch (_) {
      setState(() {
        _saving = false;
        _error = 'Échec de l\'enregistrement.';
      });
    }
  }

  @override
  void dispose() {
    _postal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bienvenue')),
      body: FaktBackground(
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 36,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: FaktCard(
                      tone: FaktCardTone.raised,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Center(child: BobbingMascot(size: 92)),
                          const SizedBox(height: 18),
                          Text(
                            'Des comparaisons adaptées à ta région',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Ton code postal suffit. Il sert uniquement à comparer tes factures aux bons tarifs de référence.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 22),
                          TextField(
                            controller: _postal,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            maxLength: 5,
                            decoration: InputDecoration(
                              labelText: 'Code postal',
                              prefixIcon: const Icon(
                                Icons.location_on_outlined,
                              ),
                              errorText: _error,
                            ),
                            onSubmitted: (_) => _save(),
                          ),
                          const SizedBox(height: 14),
                          FaktButton(
                            onPressed: _save,
                            loading: _saving,
                            icon: Icons.arrow_forward_rounded,
                            label: 'Commencer',
                          ),
                          const SizedBox(height: 14),
                          const FaktNotice(
                            message:
                                'MyFakt ne demande ni adresse complète, ni accès à tes contacts.',
                            icon: Icons.shield_outlined,
                          ),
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
    );
  }
}
