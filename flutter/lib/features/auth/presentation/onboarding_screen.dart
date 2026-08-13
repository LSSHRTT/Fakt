import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/visual_signature.dart';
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
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: FaktSplitLayout(
                      leading: const FaktPageHero(
                        eyebrow: 'Une seule donnée',
                        title: 'Le bon marché, au bon endroit',
                        subtitle:
                            'Ton code postal connecte la facture aux références locales pertinentes, sans demander ton adresse.',
                        icon: Icons.location_searching_rounded,
                        tone: FaktSceneTone.calm,
                        trailing: FaktGlyphBadge(
                          size: 82,
                          icon: Icons.location_on_rounded,
                        ),
                        footer: FaktSignalRail(
                          labels: ['Région', 'Tarifs', 'Comparaison'],
                          active: 0,
                          color: AppColors.accent2,
                        ),
                      ),
                      content: FaktCard(
                        tone: FaktCardTone.raised,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const FaktPill(
                              label: 'Configuration privée',
                              icon: Icons.shield_outlined,
                              color: AppColors.accent,
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Ta zone de comparaison',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Cinq chiffres suffisent pour personnaliser les futurs repères marché.',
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
      ),
    );
  }
}
