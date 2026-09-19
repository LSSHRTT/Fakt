import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'engagement_logic.dart';
import 'engagement_service.dart';

/// Pop-ups de rétention (dopamine, upsell, note). Appelés au bon moment ; la
/// décision de QUEL pop-up montrer vient de la logique pure (engagement_logic).
class EngagementNudges {
  /// À appeler quand on revient sur l'accueil après un scan.
  static Future<void> maybeShowPostScan(BuildContext context) async {
    final eng = EngagementService.instance;
    final snap = await eng.snapshot();
    if (!context.mounted) return;

    final nudge = postScanNudge(snap);
    if (nudge == PostScanNudge.celebrateSaving) {
      await eng.markFirstSavingCelebrated();
      if (context.mounted) await _celebrate(context, snap.lastSavings);
    } else if (nudge == PostScanNudge.goPremium) {
      await _upsellPremium(context, snap.lastSavings);
    } else if (nudge == PostScanNudge.rateApp) {
      await eng.markRatingRequested();
      await _requestReview();
    }
  }

  /// Bannière d'accueil « reviens scanner » (au plus une fois / semaine).
  /// Célèbre le franchissement d'un palier d'économies cumulées (jalon).
  /// À appeler au chargement de l'accueil avec le total d'économies réel.
  static Future<void> maybeCelebrateMilestone(
    BuildContext context,
    int totalSavings,
  ) async {
    final reached = await EngagementService.instance.checkSavingsMilestone(
      totalSavings,
    );
    if (reached == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = ctx.faktTheme;
        return AlertDialog(
          icon: const Text('🏆', style: TextStyle(fontSize: 40)),
          title: Text(
            '$reached € d\'économies atteints !',
            textAlign: TextAlign.center,
          ),
          content: Text(
            'Grâce à MyFakt, tu as déjà repéré $reached € d\'économies par an. '
            'Continue à scanner : chaque facture peut en cacher d\'autres.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.muted, height: 1.4),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Continuer'),
            ),
          ],
        );
      },
    );
  }

  static Future<void> maybeShowScanReminder(BuildContext context) async {
    final eng = EngagementService.instance;
    if (!await eng.shouldRemindToScan()) return;
    await eng.markReminderShown();
    if (!context.mounted) return;
    final theme = context.faktTheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Ça fait un moment ! Scanne une facture récente, '
          'les prix ont peut-être changé 👀',
        ),
        action: SnackBarAction(
          label: 'Scanner',
          textColor: theme.primary,
          onPressed: () => context.push('/scan'),
        ),
        duration: const Duration(seconds: 8),
      ),
    );
  }

  // --- Dialogues ---

  static Future<void> _celebrate(BuildContext context, int savings) {
    return showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = ctx.faktTheme;
        return AlertDialog(
          icon: const Text('🎉', style: TextStyle(fontSize: 40)),
          title: const Text(
            'Première économie repérée !',
            textAlign: TextAlign.center,
          ),
          content: Text(
            'MyFakt a trouvé jusqu\'à $savings € / an d\'économies sur cette facture. '
            'Continue à scanner tes autres contrats pour empocher le maximum.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.muted, height: 1.4),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Génial !'),
            ),
          ],
        );
      },
    );
  }

  static Future<void> _upsellPremium(BuildContext context, int savings) {
    return showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = ctx.faktTheme;
        return AlertDialog(
          icon: Icon(Icons.workspace_premium, color: theme.premium, size: 40),
          title: const Text(
            'Ne laisse pas filer ces économies',
            textAlign: TextAlign.center,
          ),
          content: Text(
            'Avec Premium, surveille tes contrats 24/7, reçois une alerte à chaque '
            'hausse de prix et garde tes $savings € d\'économies année après année.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.muted, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Plus tard', style: TextStyle(color: theme.muted)),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                ctx.push('/premium');
              },
              style: FilledButton.styleFrom(
                backgroundColor: theme.premium,
                foregroundColor: theme.onPremium,
              ),
              child: const Text('Voir Premium'),
            ),
          ],
        );
      },
    );
  }

  /// Demande de note via l'API native (App Store / Play Store). No-op propre si
  /// indisponible (émulateur, dépassement de quota Apple…).
  static Future<void> _requestReview() async {
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable()) {
        await review.requestReview();
      }
    } catch (_) {
      /* jamais bloquant */
    }
  }
}
