import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Écran d'erreur / hors-ligne de marque, cohérent avec le splash et le thème.
///
/// Utilisé par le `errorBuilder` du routeur (route inconnue / échec de
/// construction) et réutilisable pour un état hors-ligne. Volontairement
/// autonome (aucune dépendance réseau) pour rester fiable même quand tout
/// le reste échoue.
class AppErrorScreen extends StatelessWidget {
  const AppErrorScreen({
    super.key,
    this.title = 'Oups, un imprévu',
    this.message =
        'Quelque chose n\'a pas fonctionné. Vérifie ta connexion puis réessaie.',
    this.icon = Icons.cloud_off_rounded,
    this.onRetry,
    this.retryLabel = 'Réessayer',
  });

  /// Variante « hors-ligne » prête à l'emploi.
  const AppErrorScreen.offline({super.key, this.onRetry})
      : title = 'Pas de connexion',
        message =
            'Tu sembles hors-ligne. Reconnecte-toi à Internet pour continuer.',
        icon = Icons.wifi_off_rounded,
        retryLabel = 'Réessayer';

  final String title;
  final String message;
  final IconData icon;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.ambientGradient),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Icon(icon, size: 40, color: AppColors.muted),
                ),
                const SizedBox(height: AppSpace.xl),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted, fontSize: 14),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: AppSpace.xl),
                  FilledButton(
                    onPressed: onRetry,
                    child: Text(retryLabel),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
