// Écran Résultat — "Vous payez X / Moyenne Y / Économie Z" (docs/03 §4, docs/04).
// L'analyse s'affiche automatiquement (0 clic), l'action est à 1 tap.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/price_watch/price_increase.dart';
import '../../../core/widgets/savings_gauge.dart';
import '../../extraction/domain/bill.dart';
import '../../scan/domain/analysis_outcome.dart' show SuggestedOffer, OffersFraming;

class ResultScreen extends StatelessWidget {
  final Bill bill;
  final ComparisonResult comparison;
  final List<SuggestedOffer> offers;
  final OffersFraming offersFraming;
  final PriceIncrease? priceIncrease;
  final VoidCallback? onGenerateLetter;
  final VoidCallback? onChangeProvider;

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

  String _eur(num? v) => v == null ? '—' : '${v.round()} €';

  @override
  Widget build(BuildContext context) {
    final c = comparison;
    final hasComparison = c.comparisonAvailable;
    final wellPositioned = c.isWellPositioned;
    final savings = c.savingsVsAvg ?? 0;

    final accent = wellPositioned ? const Color(0xFF22D3EE) : const Color(0xFF34D399);

    return Scaffold(
      appBar: AppBar(
        title: Text(bill.provider?.name ?? bill.provider?.rawName ?? 'Votre facture'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // --- Chip catégorie : repère visuel immédiat de la facture ---
          Center(child: _CategoryChip(style: BillCategoryStyle.of(bill.category))),
          const SizedBox(height: 16),

          // --- Alerte hausse de prix (vs facture précédente de la catégorie) ---
          if (priceIncrease != null) ...[
            _PriceIncreaseBanner(increase: priceIncrease!),
            const SizedBox(height: 16),
          ],

          // --- Carte économie (le héros de l'écran) ---
          if (hasComparison)
            _SavingsHero(
              accent: accent,
              wellPositioned: wellPositioned,
              savings: savings,
              percent: (c.annualCostUser != null && c.annualCostUser! > 0)
                  ? (savings / c.annualCostUser! * 100).round().clamp(0, 99)
                  : 0,
              eur: _eur,
            )
          else
            _InfoBanner(
              icon: Icons.info_outline,
              text: _unavailableMessage(c.reason, bill.category),
            ),

          const SizedBox(height: 20),

          // --- Alerte hausse de prix (vs facture précédente même catégorie) ---
          if (priceIncrease != null) ...[
            _PriceIncreaseBanner(increase: priceIncrease!),
            const SizedBox(height: 20),
          ],

          // --- Détail chiffré ---
          if (hasComparison) ...[
            _CompareRow(label: 'Vous payez', value: _eur(c.annualCostUser), strong: true),
            _CompareRow(label: 'Moyenne du marché', value: _eur(c.marketAvgAnnual)),
            if (c.savingsVsBest != null)
              _CompareRow(label: 'Avec la meilleure offre', value: '− ${_eur(c.savingsVsBest)}/an'),
            if (c.basis != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(c.basis!, style: Theme.of(context).textTheme.bodySmall),
              ),
            const SizedBox(height: 24),
          ],

          // --- Récap facture ---
          Text('Votre facture', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _FactRow('Montant', _eur(bill.billing.totalAmountInclTax)),
          if (bill.contract?.planName != null) _FactRow('Offre', bill.contract!.planName!),
          if (bill.consumption?.energyKwh != null)
            _FactRow('Consommation', '${bill.consumption!.energyKwh!.round()} kWh'),
          _FactRow('Période', _period(bill.billing)),

          // Avertissement faible confiance -> proposer correction
          if (bill.confidence.totalAmount < 0.6)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _InfoBanner(
                icon: Icons.warning_amber_rounded,
                text: "Lecture incertaine du montant. Vérifiez-le pour une analyse fiable.",
              ),
            ),

          const SizedBox(height: 28),

          // --- Actions (1 tap) ---
          if (hasComparison && !wellPositioned) ...[
            FilledButton.icon(
              onPressed: onChangeProvider,
              icon: const Icon(Icons.swap_horiz),
              label: Text('Changer et économiser ~${_eur(savings)}/an'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52), backgroundColor: accent,
              ),
            ),
            const SizedBox(height: 12),
          ],

          // --- Meilleures offres du moment (renvoyées par compare-bill,
          //     TOUJOURS affichées même si bien placé — discours adapté) ---
          if (offers.isNotEmpty) ...[
            Row(
              children: [
                Text(
                  offersFraming == OffersFraming.savings
                      ? 'Offres pour économiser'
                      : 'Meilleures offres du moment',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _offersNote(offersFraming),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            ...offers.map((o) => _OfferRow(offer: o, accent: accent)),
            const SizedBox(height: 18),
          ],

          OutlinedButton.icon(
            onPressed: onGenerateLetter,
            icon: const Icon(Icons.description_outlined),
            label: const Text('Générer ma lettre de résiliation'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ],
      ),
    );
  }

  /// Message actionnable quand la comparaison est indisponible : on dit
  /// POURQUOI (catégorie non reconnue, donnée manquante, pas de référence)
  /// au lieu d'un « indisponible » générique.
  static String _unavailableMessage(String? reason, BillCategory category) {
    if (category == BillCategory.autre) {
      return "Catégorie non reconnue sur cette facture, donc pas de comparaison "
          "possible. Utilise « Facture mal lue ? » pour corriger la catégorie.";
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

  static String _offersNote(OffersFraming f) {
    switch (f) {
      case OffersFraming.savings:
        return "Ces offres pourraient réduire ta facture. Prix indicatifs — vérifie les conditions chez le fournisseur.";
      case OffersFraming.alreadyGood:
        return "Tu es déjà bien placé 👍 Voici quand même les offres du moment, au cas où. Prix indicatifs.";
      case OffersFraming.info:
        return "Offres du moment à comparer. Prix indicatifs — vérifie les conditions chez le fournisseur.";
    }
  }

  static String _period(Billing b) {
    String f(DateTime? d) => d == null
        ? '?'
        : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    if (b.periodStart == null && b.periodEnd == null) return '—';
    return '${f(b.periodStart)} → ${f(b.periodEnd)}';
  }
}

// Carte « héros » de l'économie. Quand il y a une économie à réaliser, le
// montant monte de 0 à sa valeur (compteur animé) et un éclat de confettis +
// un halo qui pulse célèbrent le gain — repris du prototype web (countUp +
// celebrate). « Bien placé » reste statique (rien à célébrer).
class _SavingsHero extends StatefulWidget {
  final Color accent;
  final bool wellPositioned;
  final num savings;
  final int percent;
  final String Function(num?) eur;
  const _SavingsHero({
    required this.accent, required this.wellPositioned,
    required this.savings, required this.percent, required this.eur,
  });

  @override
  State<_SavingsHero> createState() => _SavingsHeroState();
}

class _SavingsHeroState extends State<_SavingsHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _celebrate;
  late final List<_Spark> _sparks;

  bool get _celebrating => !widget.wellPositioned && widget.savings > 0;

  @override
  void initState() {
    super.initState();
    _celebrate = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
    final rnd = math.Random();
    // 9 confettis projetés vers le haut, comme le prototype (dx ∈ [-70,70],
    // dy ∈ [-120,-20]).
    _sparks = List.generate(9, (_) => _Spark(
          dx: rnd.nextDouble() * 140 - 70,
          dy: rnd.nextDouble() * -100 - 20,
        ));
    if (_celebrating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          HapticFeedback.mediumImpact(); // vibration de célébration à l'apparition
          _celebrate.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _celebrate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final hero = Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [accent.withValues(alpha: .18), accent.withValues(alpha: .04)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        border: Border.all(color: accent.withValues(alpha: .35)),
      ),
      child: Column(
        children: [
          Text(
            widget.wellPositioned
                ? 'Vous êtes déjà bien placé 👍'
                : 'Économie potentielle',
            style: TextStyle(color: accent, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (widget.wellPositioned)
            Text(
              'Rien à changer',
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            )
          else ...[
            if (widget.percent > 0) ...[
              SavingsGauge(percent: widget.percent),
              const SizedBox(height: 8),
            ],
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: widget.savings.toDouble()),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOut,
              builder: (_, v, __) => Text(
                '${widget.eur(v)} / an',
                style: Theme.of(context).textTheme.displaySmall
                    ?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );

    if (!_celebrating) return hero;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Halo qui pulse autour de la carte (pulseGlow du prototype).
        AnimatedBuilder(
          animation: _celebrate,
          builder: (context, child) {
            final t = Curves.easeOut.transform(_celebrate.value);
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: (1 - t) * .5),
                    spreadRadius: t * 26,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: hero,
        ),
        // Confettis projetés depuis le centre de la carte.
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _celebrate,
              builder: (_, __) => CustomPaint(
                painter: _ConfettiPainter(_sparks, _celebrate.value, accent),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Spark {
  final double dx, dy;
  const _Spark({required this.dx, required this.dy});
}

class _ConfettiPainter extends CustomPainter {
  final List<_Spark> sparks;
  final double t; // progression 0 → 1
  final Color color;
  _ConfettiPainter(this.sparks, this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final eased = Curves.easeOut.transform(t);
    final center = Offset(size.width / 2, size.height * .42);
    final paint = Paint()..color = color.withValues(alpha: (1 - t).clamp(0.0, 1.0));
    for (final s in sparks) {
      final pos = center + Offset(s.dx * eased, s.dy * eased);
      canvas.drawCircle(pos, 3.5 * (1 - .8 * t), paint);
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t || old.color != color;
}

class _CategoryChip extends StatelessWidget {
  final BillCategoryStyle style;
  const _CategoryChip({required this.style});
  @override
  Widget build(BuildContext context) => Container(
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
            Text(style.label,
                style: TextStyle(color: style.color, fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      );
}

class _CompareRow extends StatelessWidget {
  final String label, value;
  final bool strong;
  const _CompareRow({required this.label, required this.value, this.strong = false});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text(value, style: TextStyle(
              fontWeight: strong ? FontWeight.w800 : FontWeight.w500, fontSize: strong ? 18 : 15)),
          ],
        ),
      );
}

class _FactRow extends StatelessWidget {
  final String label, value;
  const _FactRow(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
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

/// Bannière d'alerte quand une hausse de prix est détectée par rapport à la
/// facture précédente de la même catégorie. Couleur d'avertissement (ambre).
class _PriceIncreaseBanner extends StatelessWidget {
  final PriceIncrease increase;
  const _PriceIncreaseBanner({required this.increase});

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
                      color: _amber, fontWeight: FontWeight.w800, fontSize: 14),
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
  final IconData icon;
  final String text;
  const _InfoBanner({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ]),
      );
}

/// Ligne d'offre fournisseur : nom (+ badge « Populaire »), label d'offre et
/// prix si connu, avec « Voir l'offre » (ouvre le lien affilié/officiel).
class _OfferRow extends StatelessWidget {
  final SuggestedOffer offer;
  final Color accent;
  const _OfferRow({required this.offer, required this.accent});

  Future<void> _open() async {
    final u = offer.url;
    if (u == null) return;
    final uri = Uri.tryParse(u);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(offer.name,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                      if (offer.highlight) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('Populaire',
                              style: TextStyle(
                                  color: accent, fontSize: 10, fontWeight: FontWeight.w700)),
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
