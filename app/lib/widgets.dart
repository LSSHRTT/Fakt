import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';
import 'ui/app_icons.dart';
import 'services/analytics.dart';

/// Remplace l'écran sombre muet de Flutter quand un widget plante.
class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: AppColors.background,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Oups, cet écran a rencontré un problème.\n\n'
              '${message.length > 400 ? message.substring(0, 400) : message}',
              style: const TextStyle(color: AppColors.text, fontSize: 13, height: 1.4),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo MyFakt (mascotte).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    // Reçu détouré (sans le fond noir de l'icône) : il flotte sur n'importe
    // quelle carte au lieu d'y poser un carré noir.
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .24),
      child: Image.asset(
        'assets/icon/logo_mark.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => Container(
          width: size,
          height: size,
          color: AppColors.green,
          alignment: Alignment.center,
          child: Text(
            '€',
            style: TextStyle(fontSize: size * .5, color: AppColors.background, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

/// Message centré (vide, erreur…) avec action facultative.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final AppIconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: 44, color: AppColors.green),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.4),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 22),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> openLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  final ok = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (ok) Analytics.log('link_opened', {'host': uri.host});
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossible d’ouvrir le lien.')),
    );
  }
}

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(friendlyError(error))),
  );
}

/// Message lisible pour les erreurs les plus courantes.
String friendlyError(Object error) {
  final text = error.toString();
  if (text.contains('SocketException') || text.contains('Failed host lookup')) {
    return 'Pas de connexion internet.';
  }
  if (text.contains('Token has expired') || text.contains('otp_expired') || text.contains('invalid')) {
    return 'Code invalide ou expiré. Demande un nouveau code.';
  }
  if (text.contains('rate limit') || text.contains('over_email_send_rate_limit')) {
    return 'Trop de demandes. Patiente une minute et réessaie.';
  }
  return text.replaceFirst('Exception: ', '');
}

const frenchMonths = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

/// « le 1er janvier »
String firstOfMonthLabel(DateTime d) => 'le 1er ${frenchMonths[d.month - 1]}';
