import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';

/// Écran de chargement affiché au tout premier lancement (démarrage à froid).
///
/// Volontairement **très rapide** : une courte animation d'apparition du logo
/// (fondu + léger zoom) puis bascule automatique vers l'app. La redirection du
/// routeur (auth / profil) prend ensuite le relais depuis `/`.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// Durée totale d'affichage — courte pour ne pas ralentir l'ouverture.
  static const Duration _hold = Duration(milliseconds: 850);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.86, end: 1.0)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack));
    _c.forward();

    // Bascule vers l'app après un court maintien, puis laisse le routeur
    // rediriger selon l'état de session (login / onboarding / accueil).
    Future.delayed(SplashScreen._hold, () {
      if (mounted) context.go('/');
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.ambientGradient),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pastille de marque avec dégradé menthe → cyan.
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      boxShadow: AppShadows.glow(AppColors.accent, strength: .45),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 46,
                      color: AppColors.onAccent,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  const Text(
                    'MyFakt',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  const Text(
                    'Scanne tes factures, paie moins cher.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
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
