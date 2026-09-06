import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'notification_planner.dart';
import 'notification_service.dart';

/// « Priming » des notifications : on explique la valeur AVANT de déclencher le
/// prompt système iOS (qui ne s'affiche qu'une seule fois). Un opt-in éclairé
/// augmente fortement le taux d'acceptation → les rappels quotidiens et alertes
/// de hausse sont réellement reçus.
///
/// La DÉCISION (montrer ou non) est PURE et testée
/// (`shouldPrimeNotifications`) ; ici on ne gère que la persistance + l'UI.
class NotificationPriming {
  NotificationPriming._();

  static const _kAccepted = 'notif_priming_accepted';
  static const _kLastPromptMs = 'notif_priming_last_prompt_ms';
  static const _kLastSettingsNudgeMs = 'notif_settings_nudge_ms';

  /// À appeler à l'ouverture de l'app (après le 1er frame). Montre l'écran de
  /// priming si pertinent ; en cas d'acceptation, demande la permission système
  /// et (re)programme les rappels quotidiens.
  static Future<void> maybePrime(BuildContext context) async {
    final p = await SharedPreferences.getInstance();
    final accepted = p.getBool(_kAccepted) ?? false;
    final lastMs = p.getInt(_kLastPromptMs);
    final lastPrompt = lastMs != null
        ? DateTime.fromMillisecondsSinceEpoch(lastMs)
        : null;

    if (!shouldPrimeNotifications(
      alreadyAccepted: accepted,
      lastPrompt: lastPrompt,
      now: DateTime.now(),
    )) {
      return;
    }
    if (!context.mounted) return;

    await p.setInt(_kLastPromptMs, DateTime.now().millisecondsSinceEpoch);
    if (!context.mounted) return;
    final wantsIt = await _showSheet(context);

    if (wantsIt == true) {
      await p.setBool(_kAccepted, true);
      final notif = NotificationService.instance;
      await notif.requestPermissions(); // prompt système iOS
      await notif.scheduleDailyEngagement();
    }
  }

  /// Relance DOUCE vers les Réglages système quand l'utilisateur avait accepté
  /// nos notifications mais que la permission est en fait coupée côté OS (refus
  /// au prompt iOS, ou désactivée après coup). Espacée (anti-harcèlement) et
  /// jamais affichée si les notifications fonctionnent.
  static Future<void> maybeNudgeToSettings(BuildContext context) async {
    final p = await SharedPreferences.getInstance();
    final accepted = p.getBool(_kAccepted) ?? false;
    if (!accepted) {
      return;
    } // il n'a jamais voulu -> on ne le harcèle pas

    final enabled = await NotificationService.instance.isEnabled();
    if (enabled != false) {
      return;
    } // true ou null (indéterminé) -> on ne relance pas

    final lastMs = p.getInt(_kLastSettingsNudgeMs);
    final lastNudge = lastMs != null
        ? DateTime.fromMillisecondsSinceEpoch(lastMs)
        : null;
    if (!shouldNudgeToSettings(
      primedAccepted: accepted,
      systemEnabled: false,
      lastNudge: lastNudge,
      now: DateTime.now(),
    )) {
      return;
    }
    if (!context.mounted) return;

    await p.setInt(
      _kLastSettingsNudgeMs,
      DateTime.now().millisecondsSinceEpoch,
    );
    if (!context.mounted) return;
    final theme = context.faktTheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Les notifications sont désactivées. Active-les pour être alerté '
          'des hausses de prix.',
        ),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: 'Réglages',
          textColor: theme.primary,
          onPressed: () async {
            try {
              // iOS : ouvre directement la fiche Réglages de l'app.
              await launchUrl(Uri.parse('app-settings:'));
            } catch (_) {
              /* jamais bloquant */
            }
          },
        ),
      ),
    );
  }

  static Future<bool?> _showSheet(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final theme = ctx.faktTheme;
        return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.xl,
          AppSpace.sm,
          AppSpace.xl,
          AppSpace.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [theme.success, theme.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Icon(
                Icons.notifications_active_rounded,
                color: theme.onPrimary,
                size: 36,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Text(
              'Reste au bon prix, sans y penser',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.text,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              'Active les notifications pour recevoir une alerte dès qu\'un de '
              'tes prix grimpe, et un rappel malin pour vérifier tes factures. '
              'Tu peux les couper quand tu veux.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.muted,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Activer les notifications'),
            ),
            const SizedBox(height: AppSpace.sm),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Plus tard',
                style: TextStyle(color: theme.muted),
              ),
            ),
          ],
        ),
        );
      },
    );
  }
}
