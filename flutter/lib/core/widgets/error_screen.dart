import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'fakt_ui.dart';

/// Écran d'erreur / hors-ligne.
///
/// Volontairement autonome (aucune dépendance réseau) pour rester fiable même
/// quand tout le reste échoue.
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
    final theme = context.faktTheme;
    return Scaffold(
      backgroundColor: theme.canvas,
      body: FaktBackground(
        tone: FaktBackgroundTone.calm,
        child: SafeArea(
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
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          theme.info.withValues(alpha: .3),
                          theme.info.withValues(alpha: .04),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(
                        color: theme.info.withValues(alpha: .35),
                      ),
                    ),
                    child: Icon(icon, size: 40, color: theme.info),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: AppSpace.xl),
                    SizedBox(
                      width: 200,
                      child: FaktButton(
                        label: retryLabel,
                        onPressed: onRetry,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
