import 'package:flutter/material.dart';

import '../config.dart';
import '../theme.dart';
import '../widgets.dart';
import 'app_icons.dart';
import 'liquid_glass.dart';
import 'motion.dart';

/// Engagements de confidentialité montrés à l'utilisateur avant et pendant le
/// scan. Chaque phrase doit rester VRAIE (voir plan.md § 52) :
/// - photo supprimée après la lecture, réussie ou non (extract-bill) ;
/// - seules les infos utiles à l'historique sont gardées, visibles par
///   l'utilisateur seul (RLS « own_rows ») ;
/// - données hébergées en Europe (Supabase, Irlande), chiffrées ;
/// - prestataire IA (Groq) sans conservation ni entraînement ;
/// - aucune pub, aucun pistage, rien de vendu ;
/// - suppression d'une facture ou du compte dans l'app.
class PrivacyPromise {
  static const title = 'Tes données sont protégées';

  static const points = <(AppIconData, String, String)>[
    (
      AppIcons.delete,
      'La photo est supprimée',
      'Dès que la lecture est terminée, réussie ou non. Elle n’est jamais conservée.',
    ),
    (
      AppIcons.shield,
      'Seul l’essentiel est gardé, pour toi',
      'Fournisseur, montant, dates : juste de quoi suivre ton historique. Personne d’autre que toi n’y a accès.',
    ),
    (
      AppIcons.magic,
      'Aucune IA ne s’entraîne sur ta facture',
      'Le service qui lit la photo ne la garde pas et ne s’en sert jamais pour entraîner un modèle.',
    ),
    (
      AppIcons.euro,
      'Rien n’est vendu, aucune pub',
      'Pas de pistage publicitaire, pas de revente. MyFakt vit uniquement de son abonnement.',
    ),
    (
      AppIcons.location,
      'Hébergé en Europe, chiffré',
      'Tes données sont stockées en Europe (Irlande), chiffrées, conformément au RGPD.',
    ),
    (
      AppIcons.undo,
      'Tu gardes la main',
      'Supprime une facture ou ton compte entier quand tu veux, directement dans l’app.',
    ),
  ];

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: .55),
        isScrollControlled: true,
        builder: (_) => const PrivacyPromiseSheet(),
      );
}

/// Lien discret « Tes données sont protégées » qui ouvre la fiche détaillée.
class PrivacyPromiseLink extends StatelessWidget {
  const PrivacyPromiseLink({super.key, this.label = PrivacyPromise.title});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label. Voir comment',
      excludeSemantics: true,
      child: Pressable(
        onTap: () => PrivacyPromise.show(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppIcon(AppIcons.shield, size: 18, color: AppColors.green),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
              ),
              const SizedBox(width: 4),
              const AppIcon(AppIcons.chevron, size: 16, color: AppColors.green),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fiche détaillée des engagements de confidentialité.
class PrivacyPromiseSheet extends StatelessWidget {
  const PrivacyPromiseSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * .88;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, MediaQuery.paddingOf(context).bottom + 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: LiquidGlass(
          radius: 34,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .25),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppIcon(AppIcons.shield, size: 44, color: AppColors.green),
                      const SizedBox(height: 12),
                      Semantics(
                        header: true,
                        child: const Text(
                          PrivacyPromise.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5),
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (final (icon, title, body) in PrivacyPromise.points)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: MergeSemantics(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppIcon(icon, size: 22, color: AppColors.green),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                      const SizedBox(height: 2),
                                      Text(body, style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      GlassButton(label: 'J’ai compris', onTap: () => Navigator.of(context).pop()),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () => openLink(context, AppConfig.privacyUrl),
                        style: TextButton.styleFrom(foregroundColor: AppColors.muted, minimumSize: const Size(44, 44)),
                        child: const Text(
                          'Lire la politique de confidentialité',
                          textAlign: TextAlign.center,
                          style: TextStyle(decoration: TextDecoration.underline, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fiche détaillée des engagements de confidentialité.
class PrivacyPromiseSheet extends StatelessWidget {
  const PrivacyPromiseSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * .88;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, MediaQuery.paddingOf(context).bottom + 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: LiquidGlass(
          radius: 34,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .25),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  const AppIcon(AppIcons.shield, size: 44, color: AppColors.green),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: const Text(
                      PrivacyPromise.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Column(
                        children: [
                          for (final (icon, title, body) in PrivacyPromise.points)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: MergeSemantics(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppIcon(icon, size: 22, color: AppColors.green),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                          const SizedBox(height: 2),
                                          Text(body, style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                  ),
                  const SizedBox(height: 4),
                  GlassButton(label: 'J’ai compris', onTap: () => Navigator.of(context).pop()),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => openLink(context, AppConfig.privacyUrl),
                    style: TextButton.styleFrom(foregroundColor: AppColors.muted, minimumSize: const Size(44, 44)),
                    child: const Text(
                      'Lire la politique de confidentialité',
                      style: TextStyle(decoration: TextDecoration.underline, fontSize: 13),
                    ),
                  ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
