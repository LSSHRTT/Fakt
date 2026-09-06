import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:fakt/features/auth/core/theme/app_theme.dart';
import 'package:fakt/features/auth/data/auth_repository.dart';

/// Onboarding fintech utilitaire : une seule donnée (code postal),
/// présentée avec densité et lisibilité. Slate/bleu acier, pas de décor.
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
        _error = "Échec de l'enregistrement.";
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
    final theme = Theme.of(context);
    final fakt = theme.extension<FaktTheme>()!;

    return Scaffold(
      backgroundColor: fakt.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // En-tête compact : logo + titre fonctionnel
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: fakt.primary.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.location_searching_rounded,
                          size: 18,
                          color: fakt.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'MyFakt',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.2,
                          color: fakt.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Titre contextuel
                  Text(
                    'Configuration',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: fakt.text,
                      letterSpacing: -.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ton code postal permet de comparer tes factures aux tarifs locaux.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: fakt.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Formulaire dans une carte sobre
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: fakt.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: fakt.border, width: 1),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _postal,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            maxLength: 5,
                            autofocus: true,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 6,
                              color: fakt.text,
                            ),
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              hintText: '•••••',
                              hintStyle: TextStyle(
                                color: fakt.muted2.withValues(alpha: .4),
                                letterSpacing: 6,
                              ),
                              labelText: 'Code postal',
                              labelStyle: TextStyle(
                                color: fakt.muted,
                                fontSize: 14,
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
                            onSubmitted: (_) => _save(),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: fakt.primary,
                              foregroundColor: fakt.onPrimary,
                              disabledBackgroundColor:
                                  fakt.primary.withValues(alpha: .4),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            child: _saving
                                ? SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        fakt.onPrimary,
                                      ),
                                    ),
                                  )
                                : const Text('Commencer'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Note de confidentialité discrète
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 14,
                        color: fakt.muted2,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Aucune adresse complète ni contact requis',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: fakt.muted2,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}