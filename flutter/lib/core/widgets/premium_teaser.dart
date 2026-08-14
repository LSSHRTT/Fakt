import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import 'fakt_ui.dart';
import 'pressable.dart';

/// Carte de conversion Premium — l'ancre d'abonnement réutilisable sur tous
/// les onglets.
///
/// Design « vitrine » : dégradé or discret, couronne flottante en haut à
/// droite, eyebrow majuscule, titre éditorial Fraunces, jusqu'à trois
/// bénéfices concrets (check or), ligne de prix d'ancrage et CTA doré.
/// La carte entière est tappable ([onTap]) comme le CTA — deux chemins vers
/// le paywall réduisent la friction de conversion.
///
/// Aucune animation en boucle : l'entrée est confiée au `staggered` des
/// écrans parents. Tests : le texte du CTA ([ctaLabel]) reste trouvable et
/// tappable via `find.text`.
class PremiumTeaserCard extends StatelessWidget {
  const PremiumTeaserCard({
    super.key,
    required this.onTap,
    this.headline = 'Passe à Fakt Premium',
    this.subtitle,
    this.benefits = const [
      'Scans et lettres illimités',
      'Alertes à chaque hausse de prix',
      'Historique re-consultable à volonté',
    ],
    this.ctaLabel = 'Découvrir Premium',
    this.showPrice = true,
    this.compact = false,
  });

  /// Ouvre le paywall (carte entière + CTA pointent ici).
  final VoidCallback onTap;

  /// Titre éditorial, adapté au contexte de l'onglet.
  final String headline;

  /// Accroche d'une ligne sous le titre (optionnelle).
  final String? subtitle;

  /// Bénéfices affichés avec une check or (3 maximum affichés ; ignorés en
  /// mode [compact] — la [subtitle] porte alors le résumé).
  final List<String> benefits;

  /// Texte du bouton d'action.
  final String ctaLabel;

  /// Affiche la ligne de prix d'ancrage (« 1,66 €/mois · 7 jours offerts »).
  final bool showPrice;

  /// Format bandeau (une seule rangée quand la largeur le permet) : pour les
  /// pages déjà denses où l'espace vertical est compté (ex. Réglages).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Semantics(
      container: true,
      child: Pressable(
        onTap: onTap,
        scale: .985,
        borderRadius: BorderRadius.circular(26),
        semanticLabel: headline,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.premium.withValues(alpha: .16),
                theme.premium.withValues(alpha: .05),
                theme.primary.withValues(alpha: .06),
              ],
              stops: const [0, .55, 1],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: theme.premium.withValues(alpha: .5)),
            boxShadow: [
              BoxShadow(
                color: theme.premium.withValues(alpha: .20),
                blurRadius: 26,
                spreadRadius: -8,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(
              children: [
                // Halo or en haut à droite + pastille en bas à gauche.
                Positioned(
                  top: -46,
                  right: -30,
                  child: _Halo(color: theme.premium, size: 150, alpha: .22),
                ),
                Positioned(
                  bottom: -42,
                  left: -34,
                  child: _Halo(color: theme.primary, size: 120, alpha: .12),
                ),
                compact
                    ? _CompactContent(
                        headline: headline,
                        subtitle: subtitle,
                        showPrice: showPrice,
                        ctaLabel: ctaLabel,
                        onTap: onTap,
                      )
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const PremiumBadge(glow: true),
                                const Spacer(),
                                Icon(
                                  Icons.workspace_premium_rounded,
                                  color: theme.premium.withValues(alpha: .85),
                                  size: 26,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              headline,
                              style: GoogleFonts.fraunces(
                                color: theme.text,
                                fontSize: 23,
                                height: 1.15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -.4,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                subtitle!,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: theme.muted, height: 1.4),
                              ),
                            ],
                            const SizedBox(height: 14),
                            for (final benefit in benefits.take(3)) ...[
                              _BenefitRow(label: benefit),
                              const SizedBox(height: 8),
                            ],
                            if (showPrice) ...[
                              const SizedBox(height: 6),
                              const _PriceAnchor(),
                              const SizedBox(height: 14),
                            ] else
                              const SizedBox(height: 6),
                            FaktButton(
                              label: ctaLabel,
                              icon: Icons.auto_awesome_rounded,
                              tone: FaktButtonTone.premium,
                              onPressed: onTap,
                            ),
                          ],
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Variante bandeau : titre + accroche + prix à gauche, CTA à droite (passe
/// en colonne sous ~360 px utiles). Réduit fortement l'emprise verticale.
class _CompactContent extends StatelessWidget {
  const _CompactContent({
    required this.headline,
    required this.subtitle,
    required this.showPrice,
    required this.ctaLabel,
    required this.onTap,
  });

  final String headline;
  final String? subtitle;
  final bool showPrice;
  final String ctaLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.workspace_premium_rounded,
              color: theme.premium,
              size: 16,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                headline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.fraunces(
                  color: theme.text,
                  fontSize: 18,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -.3,
                ),
              ),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: theme.muted,
                  height: 1.35,
                  fontSize: 13,
                ),
          ),
        ],
        if (showPrice) ...[
          const SizedBox(height: 8),
          const _PriceAnchor(),
        ],
      ],
    );
    final cta = FilledButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.auto_awesome_rounded, size: 17),
      label: Text(ctaLabel),
      style: FilledButton.styleFrom(
        backgroundColor: theme.premium,
        foregroundColor: theme.onPremium,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 330) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [info, const SizedBox(height: 12), cta],
            );
          }
          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 12),
              cta,
            ],
          );
        },
      ),
    );
  }
}

/// Disque dégradé purement décoratif (halo de profondeur).
class _Halo extends StatelessWidget {
  const _Halo({required this.color, required this.size, required this.alpha});

  final Color color;
  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ),
      ),
      child: SizedBox.square(dimension: size),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: theme.premium.withValues(alpha: .16),
            shape: BoxShape.circle,
            border: Border.all(color: theme.premium.withValues(alpha: .4)),
          ),
          child: Icon(
            Icons.check_rounded,
            size: 14,
            color: theme.premium,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: theme.textSoft,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
          ),
        ),
      ],
    );
  }
}

/// Ligne de prix d'ancrage : le prix psychologique fort (« 1,66 €/mois » en
/// annuel) + l'essai gratuit. Cohérent avec le paywall
/// (19,99 €/an soit 1,66 €/mois, 7 jours offerts, sinon 4,99 €/mois).
class _PriceAnchor extends StatelessWidget {
  const _PriceAnchor();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: theme.premium.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: theme.premium.withValues(alpha: .4)),
          ),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '1,66 €',
                  style: TextStyle(
                    color: theme.premium,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextSpan(
                  text: '/mois en annuel',
                  style: TextStyle(
                    color: theme.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        Text(
          '7 jours offerts · annulable en 1 clic',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: theme.muted,
                letterSpacing: .2,
              ),
        ),
      ],
    );
  }
}
