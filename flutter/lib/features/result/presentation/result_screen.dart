// Écran Résultat — verdict fintech utilitaire, refonte 2026.
// Hiérarchie : 1) hero économie (comptage, tabularFigures) 2) barres de
// comparaison animées 3) données facture en rows denses 4) offres marché
// (highlight = bordure) 5) dock d'action. Zéro gradient, zéro glow,
// ombres <= 0.08, animations gated disableAnimations.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:fakt/core/format/money.dart';
import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/core/widgets/fakt_brand.dart';
import 'package:fakt/core/price_watch/price_increase.dart';
import 'package:fakt/features/extraction/domain/bill.dart';
import 'package:fakt/features/scan/domain/analysis_outcome.dart'
    show SuggestedOffer, OffersFraming;

/// Écran principal affichant le verdict d'une facture analysée.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.bill,
    required this.comparison,
    this.offers = const [],
    this.offersFraming = OffersFraming.info,
    this.priceIncrease,
    this.onGenerateLetter,
    this.onChangeProvider,
  });

  final Bill bill;
  final ComparisonResult comparison;
  final List<SuggestedOffer> offers;
  final OffersFraming offersFraming;
  final PriceIncrease? priceIncrease;
  final VoidCallback? onGenerateLetter;
  final VoidCallback? onChangeProvider;

  String _eur(num? v) => euros(v);

  @override
  Widget build(BuildContext context) {
    final hasComparison = comparison.comparisonAvailable;
    final wellPositioned = comparison.isWellPositioned;
    final showActionDock = hasComparison && !wellPositioned;

    return Scaffold(
      appBar: AppBar(
        title: Text(bill.provider?.name ?? bill.provider?.rawName ?? 'Ta facture'),
      ),
      bottomNavigationBar: showActionDock
          ? _ResultActionDock(
              savings: comparison.savingsVsAvg ?? 0,
              onChangeProvider: onChangeProvider,
              onGenerateLetter: onGenerateLetter,
              eur: _eur,
            )
          : null,
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, showActionDock ? 150 : 36),
        children: [
          _CategoryHeader(category: bill.category),
          const SizedBox(height: AppSpace.lg),
          if (hasComparison)
            _SavingsHero.fromComparison(comparison, eur: _eur)
          else
            _UnavailablePanel(message: _unavailableMessage(
              comparison.reason,
              bill.category,
            )),
          if (hasComparison) ...[
            const SizedBox(height: AppSpace.xl),
            _ComparisonBarsCard(comparison: comparison, eur: _eur),
          ],
          if (priceIncrease != null) ...[
            const SizedBox(height: AppSpace.lg),
            _PriceIncreaseBanner(increase: priceIncrease!),
          ],
          const SizedBox(height: AppSpace.xl),
          _ExtractedDataCard(bill: bill, eur: _eur),
          if (bill.confidence.totalAmount < 0.6) ...[
            const SizedBox(height: AppSpace.md),
            const _LowConfidenceWarning(),
          ],
          if (offers.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xl),
            _OffersSection(
              offers: offers,
              framing: offersFraming,
              highlightColor: wellPositioned
                  ? context.faktTheme.info
                  : context.faktTheme.primary,
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          if (!hasComparison || wellPositioned)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: FilledButton.icon(
                  onPressed: onGenerateLetter,
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Générer ma lettre de résiliation'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Message actionnable quand la comparaison est indisponible.
  static String _unavailableMessage(String? reason, BillCategory category) {
    if (category == BillCategory.autre) {
      return "Catégorie non reconnue sur cette facture, donc pas de comparaison "
          "possible. Utilise « Facture mal lue ? » pour corriger la catégorie.";
    }
    if (category == BillCategory.energie_duale) {
      return "Facture combinée élec + gaz : pas de comparaison unitaire possible "
          "sur un contrat dual. Regarde les offres duales du moment ci-dessous.";
    }
    switch (reason) {
      case 'insufficient_bill_data':
        return "Il manque une information sur cette facture (consommation ou "
            "montant) pour la comparer au marché. Reprends une photo plus "
            "complète ou corrige-la via « Facture mal lue ? ».";
      case 'no_market_reference':
        return "Pas encore de prix de référence public pour cette catégorie — "
            "la comparaison arrive. L'analyse de ta facture reste ci-dessous.";
      case 'comparison_failed':
        return "La comparaison n'a pas pu être calculée cette fois. Rouvre la "
            "facture depuis l'historique pour réessayer.";
      default:
        return "Comparaison indisponible pour ce profil. "
            "Voici l'analyse de votre facture.";
    }
  }
}

// ---------------------------------------------------------------------------
// 1) Hero — verdict
// ---------------------------------------------------------------------------

/// En-tête léger : chip catégorie + état de l'analyse.
class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.category});
  final BillCategory category;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final style = BillCategoryStyle.of(category);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: style.color.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: style.color.withValues(alpha: .30)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(style.icon, color: style.color, size: 14),
              const SizedBox(width: 6),
              Text(
                style.label,
                style: TextStyle(
                  color: style.color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 15,
              color: theme.primary.withValues(alpha: .9),
            ),
            const SizedBox(width: 4),
            Text(
              'Analyse terminée',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: theme.primary,
                    letterSpacing: .5,
                  ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Hero : montant d'économie en displayMedium, comptage animé si le montant
/// est positif, accent vert. Pas de fond, pas de gradient — juste la typo.
class _SavingsHero extends StatelessWidget {
  const _SavingsHero({
    required this.wellPositioned,
    required this.savings,
    required this.eur,
  });

  factory _SavingsHero.fromComparison(
    ComparisonResult c, {
    required String Function(num?) eur,
  }) {
    return _SavingsHero(
      wellPositioned: c.isWellPositioned,
      savings: c.savingsVsAvg ?? 0,
      eur: eur,
    );
  }

  final bool wellPositioned;
  final num savings;
  final String Function(num?) eur;

  static bool _reduceMotion(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = theme.primary;
    final target = savings.round().clamp(0, 1 << 30).toInt();
    final reduce = _reduceMotion(context);

    if (wellPositioned) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Tu es déjà bien placé',
            style: textTheme.labelMedium?.copyWith(
              color: theme.primary,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            '—',
            style: textTheme.displayMedium?.copyWith(
              color: theme.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            'Rien à changer sur ce contrat.',
            style: textTheme.bodyMedium?.copyWith(color: theme.muted),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Économie potentielle',
          style: textTheme.labelMedium?.copyWith(
            color: accent,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: reduce ? 1 : 0, end: 1),
          duration: reduce ? Duration.zero : AppMotion.entrance,
          curve: AppMotion.emphasized,
          builder: (context, t, _) {
            final value = (target * t).round();
            return Text.rich(
              TextSpan(
                text: '$value',
                style: textTheme.displayMedium?.copyWith(
                  color: accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                children: [
                  TextSpan(
                    text: ' €',
                    style: textTheme.displayMedium?.copyWith(
                      color: accent,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.5,
                    ),
                  ),
                  TextSpan(
                    text: ' / an',
                    style: textTheme.labelLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .2,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            );
          },
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          '≈ ${eur(savings / 12)} par mois',
          style: textTheme.bodyMedium?.copyWith(
            color: theme.muted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2) Barres de comparaison
// ---------------------------------------------------------------------------

class _ComparisonBarsCard extends StatelessWidget {
  const _ComparisonBarsCard({required this.comparison, required this.eur});
  final ComparisonResult comparison;
  final String Function(num?) eur;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final c = comparison;
    final best = (c.annualCostUser ?? 0) - (c.savingsVsBest ?? 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Repère marché',
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: AppSpace.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.border),
            boxShadow: AppShadows.subtle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ComparisonBars(
                  user: c.annualCostUser,
                  market: c.marketAvgAnnual,
                  best: c.savingsVsBest == null ? null : best,
                ),
                const Divider(height: 24),
                _CompareRow(
                  label: 'Tu paies',
                  value: '${eur(c.annualCostUser)} / an',
                  strong: true,
                ),
                _CompareRow(
                  label: 'Moyenne du marché',
                  value: '${eur(c.marketAvgAnnual)} / an',
                ),
                if (c.savingsVsBest != null)
                  _CompareRow(
                    label: 'Meilleure offre',
                    value: '− ${eur(c.savingsVsBest)} / an',
                    positive: true,
                  ),
                if (c.basis != null) ...[
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    c.basis!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Trois barres horizontales (toi / moyenne / meilleure offre), animées via
/// AnimatedContainer, gatees par disableAnimations.
class _ComparisonBars extends StatelessWidget {
  const _ComparisonBars({
    required this.user,
    required this.market,
    required this.best,
  });

  final num? user;
  final num? market;
  final num? best;

  static bool _reduceMotion(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final values = [user, market, best]
        .map((v) => (v ?? 0).toDouble())
        .toList();
    final maxValue = values.fold<double>(0, math.max);

    if (maxValue <= 0) {
      return Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 15, color: theme.muted),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              'Montants indisponibles pour cette facture.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: theme.muted),
            ),
          ),
        ],
      );
    }

    final reduce = _reduceMotion(context);
    return Column(
      children: [
        _Bar(
          label: 'Toi',
          amount: euros(user),
          fraction: _fraction(values[0], maxValue),
          color: theme.primary,
          emphasized: true,
          animate: !reduce,
        ),
        const SizedBox(height: AppSpace.sm),
        _Bar(
          label: 'Moyenne',
          amount: euros(market),
          fraction: _fraction(values[1], maxValue),
          color: theme.info,
          animate: !reduce,
        ),
        if (best != null && best! > 0) ...[
          const SizedBox(height: AppSpace.sm),
          _Bar(
            label: 'Meilleure',
            amount: euros(best),
            fraction: _fraction(values[2], maxValue),
            color: theme.success,
            animate: !reduce,
          ),
        ],
      ],
    );
  }

  static double _fraction(double v, double max) =>
      v <= 0 ? 0 : (v / max).clamp(.03, 1).toDouble();
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.amount,
    required this.fraction,
    required this.color,
    required this.animate,
    this.emphasized = false,
  });

  final String label;
  final String amount;
  final double fraction;
  final Color color;
  final bool animate;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: emphasized ? theme.text : theme.muted,
              ),
            ),
            const Spacer(),
            Text(
              amount,
              style: textTheme.labelLarge?.copyWith(
                color: emphasized ? theme.text : theme.textSoft,
                fontFeatures: const [FontFeature.tabularFigures()],
                fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        AnimatedContainer(
          duration: animate ? AppMotion.standard : Duration.zero,
          curve: AppMotion.enter,
          height: 8,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: theme.surfaceTop,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: fraction <= 0
              ? null
              : AnimatedFractionallySizedBox(
                  duration: animate ? AppMotion.standard : Duration.zero,
                  curve: AppMotion.emphasized,
                  widthFactor: fraction,
                  alignment: Alignment.centerLeft,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: const SizedBox(height: 8),
                  ),
                ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3) Données facture — rows denses
// ---------------------------------------------------------------------------

class _ExtractedDataCard extends StatelessWidget {
  const _ExtractedDataCard({required this.bill, required this.eur});
  final Bill bill;
  final String Function(num?) eur;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Données extraites', style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: AppSpace.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.border),
            boxShadow: AppShadows.subtle,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            child: Column(
              children: [
                _FactRow('Montant', eur(bill.billing.totalAmountInclTax)),
                if (bill.contract?.planName != null)
                  _FactRow('Offre', bill.contract!.planName!),
                if (bill.consumption?.energyKwh != null)
                  _FactRow(
                    'Consommation',
                    '${bill.consumption!.energyKwh!.round()} kWh',
                  ),
                _FactRow('Période', _formatPeriod(bill.billing)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _formatPeriod(Billing b) {
    String f(DateTime? d) => d == null
        ? '?'
        : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    if (b.periodStart == null && b.periodEnd == null) return '—';
    return '${f(b.periodStart)} → ${f(b.periodEnd)}';
  }
}

/// Row dense : label à gauche, valeur alignée à droite en tabulaires.
class _FactRow extends StatelessWidget {
  const _FactRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(color: theme.muted),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: textTheme.bodyMedium?.copyWith(
                color: theme.text,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.value,
    this.strong = false,
    this.positive = false,
  });

  final String label;
  final String value;
  final bool strong;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: strong ? theme.text : theme.muted,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: textTheme.bodyMedium?.copyWith(
                color: positive ? theme.primary : theme.text,
                fontWeight:
                    strong || positive ? FontWeight.w800 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LowConfidenceWarning extends StatelessWidget {
  const _LowConfidenceWarning();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.warning.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.warning.withValues(alpha: .35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: theme.warning, size: 20),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text(
                'Lecture incertaine du montant. Vérifie-le pour une analyse '
                'fiable.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: theme.textSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4) Offres du marché
// ---------------------------------------------------------------------------

class _OffersSection extends StatelessWidget {
  const _OffersSection({
    required this.offers,
    required this.framing,
    required this.highlightColor,
  });

  final List<SuggestedOffer> offers;
  final OffersFraming framing;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Alternatives', style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: AppSpace.xs),
        Text(
          framing == OffersFraming.savings
              ? 'Offres pour économiser'
              : 'Meilleures offres du moment',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          _noteFor(framing),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpace.md),
        ...offers.map(
          (o) => _OfferRow(offer: o, highlightColor: highlightColor),
        ),
      ],
    );
  }

  static String _noteFor(OffersFraming f) {
    switch (f) {
      case OffersFraming.savings:
        return "Ces offres pourraient réduire ta facture. Prix indicatifs — "
            "vérifie les conditions chez le fournisseur.";
      case OffersFraming.alreadyGood:
        return "Tu es déjà bien placé. Voici les offres du moment, au cas où. "
            "Prix indicatifs.";
      case OffersFraming.info:
        return "Offres du moment à comparer. Prix indicatifs — vérifie les "
            "conditions chez le fournisseur.";
    }
  }
}

/// Ligne d'offre : hiérarchie par typographie et bordure, jamais par fond
/// coloré. L'offre highlight porte une bordure primary.
class _OfferRow extends StatelessWidget {
  const _OfferRow({required this.offer, required this.highlightColor});
  final SuggestedOffer offer;
  final Color highlightColor;

  Future<void> _open() async {
    final u = offer.url;
    if (u == null) return;
    final uri = Uri.tryParse(u);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    final highlighted = offer.highlight;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.sm),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: highlighted ? highlightColor : theme.border,
          width: highlighted ? 1.5 : 1,
        ),
        boxShadow: AppShadows.subtle,
      ),
      child: Row(
        children: [
          FaktGlyphBadge(
            size: 38,
            icon: Icons.storefront_rounded,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        offer.name,
                        style: textTheme.titleMedium?.copyWith(
                          color: highlighted ? theme.text : theme.textSoft,
                        ),
                      ),
                    ),
                    if (highlighted) ...[
                      const SizedBox(width: 6),
                      Text(
                        'Populaire',
                        style: textTheme.labelSmall?.copyWith(
                          color: highlightColor,
                        ),
                      ),
                    ],
                  ],
                ),
                if (offer.label != null || offer.monthlyPrice != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      [
                        if (offer.label != null) offer.label!,
                        if (offer.monthlyPrice != null)
                          'dès ${offer.monthlyPrice!.toStringAsFixed(2)} €/mois',
                      ].join(' · '),
                      style: textTheme.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (offer.url != null)
            TextButton.icon(
              onPressed: _open,
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text("Voir l'offre"),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5) Dock d'action
// ---------------------------------------------------------------------------

/// Dock persistant : action principale (FilledButton.icon) + secondaire
/// (TextButton). Ombre discrète <= 0.08.
class _ResultActionDock extends StatelessWidget {
  const _ResultActionDock({
    required this.savings,
    required this.onChangeProvider,
    required this.onGenerateLetter,
    required this.eur,
  });

  final num savings;
  final VoidCallback? onChangeProvider;
  final VoidCallback? onGenerateLetter;
  final String Function(num?) eur;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.canvas.withValues(alpha: .98),
        border: Border(top: BorderSide(color: theme.border)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2C2418).withValues(alpha: .06),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 12, 20, 10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.icon(
                onPressed: onChangeProvider,
                icon: const Icon(Icons.swap_horiz_rounded),
                label: Text('Changer et économiser ~${eur(savings)}/an'),
              ),
              TextButton.icon(
                onPressed: onGenerateLetter,
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Générer ma lettre de résiliation'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bannières
// ---------------------------------------------------------------------------

/// Panneau sobre quand la comparaison est indisponible.
class _UnavailablePanel extends StatelessWidget {
  const _UnavailablePanel({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.surfaceLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 20,
              color: theme.muted,
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: theme.textSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bannière d'alerte quand une hausse de prix est détectée.
class _PriceIncreaseBanner extends StatelessWidget {
  const _PriceIncreaseBanner({required this.increase});
  final PriceIncrease increase;

  String _euros(double v) {
    final r = (v * 10).round() / 10;
    final s = r == r.roundToDouble()
        ? r.round().toString()
        : r.toStringAsFixed(1).replaceAll('.', ',');
    return '$s €';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final pct = (increase.deltaPct * 100).round();
    final since = increase.previousDate;
    final sinceStr = since == null
        ? ''
        : ' depuis ${since.month.toString().padLeft(2, '0')}/${since.year}';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.warning.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.warning.withValues(alpha: .35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.trending_up_rounded, color: theme.warning, size: 20),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hausse de prix détectée',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: theme.warning,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '+${_euros(increase.deltaMonthly)}/mois (+$pct %)$sinceStr, '
                    'soit ~${_euros(increase.deltaAnnual)}/an de plus.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontFeatures: const [
                          FontFeature.tabularFigures(),
                        ]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}