// Écran Résultat — "Vous payez X / Moyenne Y / Économie Z" (docs/03 §4, docs/04).
// L'analyse s'affiche automatiquement (0 clic), l'action est à 1 tap.
// Refonte statique : aucune animation, aucun effet décoratif, lecture immédiate.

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
          _HeaderSection(category: bill.category),
          const SizedBox(height: 18),
          _VerdictSection(comparison: comparison, bill: bill),
          const SizedBox(height: 14),
          if (priceIncrease != null) ...[
            _PriceIncreaseBanner(increase: priceIncrease!),
            const SizedBox(height: 16),
          ],
          if (hasComparison)
            _SavingsHero.fromComparison(comparison, eur: _eur)
          else
            _InfoBanner(
              icon: Icons.info_outline_rounded,
              text: _unavailableMessage(comparison.reason, bill.category),
            ),
          if (hasComparison) ...[
            const SizedBox(height: 24),
            _MarketBenchmarkCard(comparison: comparison, eur: _eur),
          ],
          const SizedBox(height: 24),
          _ExtractedDataCard(bill: bill, eur: _eur),
          if (bill.confidence.totalAmount < 0.6) ...[
            const SizedBox(height: 16),
            const _LowConfidenceWarning(),
          ],
          if (showActionDock) ...[
            const SizedBox(height: 24),
            _NextStepCard(savings: comparison.savingsVsAvg ?? 0, eur: _eur),
          ],
          if (offers.isNotEmpty) ...[
            const SizedBox(height: 24),
            _OffersSection(
              offers: offers,
              framing: offersFraming,
              accent: wellPositioned
                  ? context.faktTheme.info
                  : context.faktTheme.primary,
            ),
          ],
          const SizedBox(height: 20),
          if (!hasComparison || wellPositioned)
            FilledButton.icon(
              onPressed: onGenerateLetter,
              icon: const Icon(Icons.description_outlined),
              label: const Text('Générer ma lettre de résiliation'),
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
// Sections & Cards
// ---------------------------------------------------------------------------

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({required this.category});
  final BillCategory category;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: _CategoryChip(style: BillCategoryStyle.of(category)),
          ),
        ),
        const Chip(
          label: Text('Analyse terminée'),
          avatar: Icon(Icons.check_rounded, size: 14),
          backgroundColor: AppColors.accent,
        ),
      ],
    );
  }
}

class _VerdictSection extends StatelessWidget {
  const _VerdictSection({required this.comparison, required this.bill});
  final ComparisonResult comparison;
  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final hasComparison = comparison.comparisonAvailable;
    final wellPositioned = comparison.isWellPositioned;

    return _SectionHeader(
      eyebrow: 'Ton verdict',
      title: hasComparison
          ? (wellPositioned
              ? 'Ce contrat tient la route'
              : 'Une économie est à ta portée')
          : 'On a décrypté ta facture',
      subtitle: hasComparison
          ? 'Le résultat essentiel d’abord, les preuves juste après.'
          : 'Les données lues restent disponibles même sans repère marché.',
    );
  }
}

class _MarketBenchmarkCard extends StatelessWidget {
  const _MarketBenchmarkCard({required this.comparison, required this.eur});
  final ComparisonResult comparison;
  final String Function(num?) eur;

  @override
  Widget build(BuildContext context) {
    final c = comparison;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          eyebrow: 'Repère marché',
          title: 'Ta comparaison annuelle',
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _ComparisonBars(user: c.annualCostUser, market: c.marketAvgAnnual),
              const Divider(height: 24),
              _CompareRow(
                label: 'Tu paies',
                value: '${eur(c.annualCostUser)} / an',
                strong: true,
              ),
              const Divider(height: 20),
              _CompareRow(
                label: 'Moyenne du marché',
                value: '${eur(c.marketAvgAnnual)} / an',
              ),
              if (c.savingsVsBest != null) ...[
                const Divider(height: 20),
                _CompareRow(
                  label: 'Meilleure offre',
                  value: '− ${eur(c.savingsVsBest)} / an',
                  positive: true,
                ),
              ],
              if (c.basis != null) ...[
                const Divider(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    c.basis!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ExtractedDataCard extends StatelessWidget {
  const _ExtractedDataCard({required this.bill, required this.eur});
  final Bill bill;
  final String Function(num?) eur;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          eyebrow: 'Données extraites',
          title: 'Ce qu’on a lu',
          subtitle: 'Vérifie les informations importantes avant d’agir.',
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _FactRow('Montant', eur(bill.billing.totalAmountInclTax)),
              if (bill.contract?.planName != null) ...[
                const Divider(height: 18),
                _FactRow('Offre', bill.contract!.planName!),
              ],
              if (bill.consumption?.energyKwh != null) ...[
                const Divider(height: 18),
                _FactRow(
                  'Consommation',
                  '${bill.consumption!.energyKwh!.round()} kWh',
                ),
              ],
              const Divider(height: 18),
              _FactRow('Période', _formatPeriod(bill.billing)),
            ],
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

class _LowConfidenceWarning extends StatelessWidget {
  const _LowConfidenceWarning();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: theme.warning),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Montant à vérifier',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lecture incertaine du montant. Vérifie-le pour une analyse fiable.',
                    style: Theme.of(context).textTheme.bodySmall,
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

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({required this.savings, required this.eur});
  final num savings;
  final String Function(num?) eur;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FaktGlyphBadge(
              size: 38,
              icon: Icons.route_rounded,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ta prochaine bonne décision',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Compare les conditions, puis change seulement si l’offre reste meilleure pour ton profil.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Chip(
                    label: Text('≈ ${eur(savings / 12)} récupérés chaque mois'),
                    avatar: const Icon(Icons.trending_down_rounded, size: 14),
                    backgroundColor: AppColors.accent,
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

class _OffersSection extends StatelessWidget {
  const _OffersSection({
    required this.offers,
    required this.framing,
    required this.accent,
  });

  final List<SuggestedOffer> offers;
  final OffersFraming framing;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          eyebrow: 'Alternatives',
          title: framing == OffersFraming.savings
              ? 'Offres pour économiser'
              : 'Meilleures offres du moment',
          subtitle: _noteFor(framing),
        ),
        const SizedBox(height: 12),
        ...offers.map((o) => _OfferRow(offer: o, accent: accent)),
      ],
    );
  }

  static String _noteFor(OffersFraming f) {
    switch (f) {
      case OffersFraming.savings:
        return "Ces offres pourraient réduire ta facture. Prix indicatifs — vérifie les conditions chez le fournisseur.";
      case OffersFraming.alreadyGood:
        return "Tu es déjà bien placé 👍 Voici quand même les offres du moment, au cas où. Prix indicatifs.";
      case OffersFraming.info:
        return "Offres du moment à comparer. Prix indicatifs — vérifie les conditions chez le fournisseur.";
    }
  }
}

// ---------------------------------------------------------------------------
// Dock d'action persistant
// ---------------------------------------------------------------------------

/// Dock persistant : la prochaine action reste accessible sans obliger à
/// parcourir toutes les preuves. Les détails restent scrollables derrière.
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
            color: Colors.black.withValues(alpha: .35),
            blurRadius: 28,
            offset: const Offset(0, -10),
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
// Composants visuels
// ---------------------------------------------------------------------------

/// Carte héros de l'économie. Affichage statique du montant annuel et mensuel.
class _SavingsHero extends StatelessWidget {
  const _SavingsHero({
    required this.accent,
    required this.wellPositioned,
    required this.savings,
    required this.percent,
    required this.eur,
  });

  factory _SavingsHero.fromComparison(
    ComparisonResult c, {
    required String Function(num?) eur,
  }) {
    final wellPositioned = c.isWellPositioned;
    final savings = c.savingsVsAvg ?? 0;
    final percent = (c.annualCostUser != null && c.annualCostUser! > 0)
        ? (savings / c.annualCostUser! * 100).round().clamp(0, 99).toInt()
        : 0;
    final accent = wellPositioned
        ? AppColors.accent // fallback safe; sera résolu par le thème dans build
        : AppColors.accent;

    return _SavingsHero(
      accent: accent,
      wellPositioned: wellPositioned,
      savings: savings,
      percent: percent,
      eur: eur,
    );
  }

  final Color accent;
  final bool wellPositioned;
  final num savings;
  final int percent;
  final String Function(num?) eur;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final resolvedAccent = wellPositioned ? theme.info : theme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          wellPositioned ? 'Tu es déjà bien placé' : 'Économie potentielle',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: resolvedAccent,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 14),
        if (wellPositioned) ...[
          Text(
            '—',
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: theme.text,
                  height: 1,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'rien à changer',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: theme.text,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ] else ...[
          Text.rich(
            TextSpan(
              text: '${savings.round()}',
              style: TextStyle(
                fontSize: 124,
                fontWeight: FontWeight.w800,
                color: resolvedAccent,
                height: 1,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              children: [
                TextSpan(
                  text: '€',
                  style: TextStyle(
                    fontSize: 124 * 0.5,
                    fontWeight: FontWeight.w800,
                    color: resolvedAccent,
                  ),
                ),
                TextSpan(
                  text: ' /an',
                  style: TextStyle(
                    fontSize: 124 * 0.22,
                    fontWeight: FontWeight.w700,
                    color: resolvedAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '≈ ${eur(savings / 12)} chaque mois',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: theme.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          const SizedBox(height: 6),
          Container(height: 1, width: 48, color: theme.border),
        ],
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.style});
  final BillCategoryStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.color.withValues(alpha: .35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, color: style.color, size: 18),
          const SizedBox(width: 8),
          Text(
            style.label,
            style: TextStyle(
              color: style.color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonBars extends StatelessWidget {
  const _ComparisonBars({required this.user, required this.market});

  final num? user;
  final num? market;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final userValue = (user ?? 0).toDouble();
    final marketValue = (market ?? 0).toDouble();
    final maxValue = math.max(userValue, marketValue);

    if (maxValue <= 0) {
      return Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 15, color: theme.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Montants indisponibles pour cette facture.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: theme.muted,
                  ),
            ),
          ),
        ],
      );
    }

    final userFraction = (userValue / maxValue).clamp(.02, 1).toDouble();
    final marketFraction = (marketValue / maxValue).clamp(.02, 1).toDouble();

    return Column(
      children: [
        _Bar(label: 'Toi', fraction: userFraction, color: theme.primary, theme: theme),
        const SizedBox(height: 10),
        _Bar(label: 'Marché', fraction: marketFraction, color: theme.info, theme: theme),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.fraction,
    required this.color,
    required this.theme,
  });

  final String label;
  final double fraction;
  final Color color;
  final FaktTheme theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 54,
          child: Text(label, style: Theme.of(context).textTheme.labelMedium),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(theme.radii.pill),
            child: Container(
              height: 9,
              color: theme.surfaceTop,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction,
                child: ColoredBox(color: color),
              ),
            ),
          ),
        ),
      ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: strong ? theme.text : theme.muted,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: positive ? theme.primary : theme.text,
                fontWeight: strong || positive ? FontWeight.w900 : FontWeight.w700,
                fontSize: strong ? 18 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Theme.of(context).hintColor)),
          Flexible(child: Text(value, textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}

/// Bannière d'alerte quand une hausse de prix est détectée.
class _PriceIncreaseBanner extends StatelessWidget {
  const _PriceIncreaseBanner({required this.increase});
  final PriceIncrease increase;

  static const _amber = Color(0xFFF59E0B);

  String _euros(double v) {
    final r = (v * 10).round() / 10;
    final s = r == r.roundToDouble()
        ? r.round().toString()
        : r.toStringAsFixed(1).replaceAll('.', ',');
    return '$s €';
  }

  @override
  Widget build(BuildContext context) {
    final pct = (increase.deltaPct * 100).round();
    final since = increase.previousDate;
    final sinceStr = since == null
        ? ''
        : ' depuis ${since.month.toString().padLeft(2, '0')}/${since.year}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _amber.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _amber.withValues(alpha: .4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.trending_up_rounded, color: _amber, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hausse de prix détectée',
                  style: TextStyle(
                    color: _amber,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '+${_euros(increase.deltaMonthly)}/mois (+$pct %)$sinceStr, '
                  'soit ~${_euros(increase.deltaAnnual)}/an de plus.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// Ligne d'offre fournisseur avec lien externe optionnel.
class _OfferRow extends StatelessWidget {
  const _OfferRow({required this.offer, required this.accent});
  final SuggestedOffer offer;
  final Color accent;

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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: offer.highlight
            ? Border.all(color: accent.withValues(alpha: .45))
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: (offer.highlight ? accent : AppColors.gold)
                  .withValues(alpha: 0.14),
            ),
            child: Icon(
              Icons.storefront_rounded,
              size: 22,
              color: offer.highlight ? accent : AppColors.gold,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        offer.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (offer.highlight) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Populaire',
                          style: TextStyle(
                            color: accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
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
                      style: Theme.of(context).textTheme.bodySmall,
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

/// Section header utilitaire — remplace _SectionHeader supprimé.
class _SectionHeader extends StatelessWidget {
  final String? eyebrow;
  final String title;
  final String? subtitle;
  const _SectionHeader({this.eyebrow, required this.title, this.subtitle});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (eyebrow != null)
            Text(eyebrow!, style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          if (subtitle != null)
            Padding(padding: const EdgeInsets.only(top: 4),
              child: Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant))),
        ],
      ),
    );
  }
}
