// Écran Résultat — "Vous payez X / Moyenne Y / Économie Z" (docs/03 §4, docs/04).
// L'analyse s'affiche automatiquement (0 clic), l'action est à 1 tap.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/format/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/reveal.dart';
import '../../../core/price_watch/price_increase.dart';
import '../../extraction/domain/bill.dart';
import '../../scan/domain/analysis_outcome.dart'
    show SuggestedOffer, OffersFraming;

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

  String _eur(num? v) => euros(v);

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final c = comparison;
    final hasComparison = c.comparisonAvailable;
    final wellPositioned = c.isWellPositioned;
    final savings = c.savingsVsAvg ?? 0;

    final accent = wellPositioned ? theme.info : theme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          bill.provider?.name ?? bill.provider?.rawName ?? 'Ta facture',
        ),
      ),
      bottomNavigationBar: hasComparison && !wellPositioned
          ? _ResultActionDock(
              savings: savings,
              onChangeProvider: onChangeProvider,
              onGenerateLetter: onGenerateLetter,
              eur: _eur,
            )
          : null,
      body: FaktBackground(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            hasComparison && !wellPositioned ? 150 : 36,
          ),
          children: staggered([
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _CategoryChip(
                      style: BillCategoryStyle.of(bill.category),
                    ),
                  ),
                ),
                const FaktPill(
                  label: 'Analyse terminée',
                  icon: Icons.check_rounded,
                  color: AppColors.accent,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: 18),
            FaktSectionHeader(
              eyebrow: 'Ton verdict',
              title: hasComparison
                  ? (wellPositioned
                        ? 'Ce contrat tient la route'
                        : 'Une économie est à ta portée')
                  : 'On a décrypté ta facture',
              subtitle: hasComparison
                  ? 'Le résultat essentiel d’abord, les preuves juste après.'
                  : 'Les données lues restent disponibles même sans repère marché.',
            ),
            const SizedBox(height: 14),
            if (priceIncrease != null) ...[
              _PriceIncreaseBanner(increase: priceIncrease!),
              const SizedBox(height: 16),
            ],
            if (hasComparison)
              _SavingsHero(
                accent: accent,
                wellPositioned: wellPositioned,
                savings: savings,
                percent: (c.annualCostUser != null && c.annualCostUser! > 0)
                    ? (savings / c.annualCostUser! * 100).round().clamp(0, 99).toInt()
                    : 0,
                eur: _eur,
              )
            else
              _InfoBanner(
                icon: Icons.info_outline_rounded,
                text: _unavailableMessage(c.reason, bill.category),
              ),
            if (hasComparison) ...[
              const SizedBox(height: 24),
              const FaktSectionHeader(
                eyebrow: 'Repère marché',
                title: 'Ta comparaison annuelle',
              ),
              const SizedBox(height: 12),
              FaktCard(
                child: Column(
                  children: [
                    _ComparisonBars(
                      user: c.annualCostUser,
                      market: c.marketAvgAnnual,
                    ),
                    const Divider(height: 24),
                    _CompareRow(
                      label: 'Tu paies',
                      value: '${_eur(c.annualCostUser)} / an',
                      strong: true,
                    ),
                    const Divider(height: 20),
                    _CompareRow(
                      label: 'Moyenne du marché',
                      value: '${_eur(c.marketAvgAnnual)} / an',
                    ),
                    if (c.savingsVsBest != null) ...[
                      const Divider(height: 20),
                      _CompareRow(
                        label: 'Meilleure offre',
                        value: '− ${_eur(c.savingsVsBest)} / an',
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
            const SizedBox(height: 24),
            const FaktSectionHeader(
              eyebrow: 'Données extraites',
              title: 'Ce qu’on a lu',
              subtitle: 'Vérifie les informations importantes avant d’agir.',
            ),
            const SizedBox(height: 12),
            FaktCard(
              child: Column(
                children: [
                  _FactRow('Montant', _eur(bill.billing.totalAmountInclTax)),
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
                  _FactRow('Période', _period(bill.billing)),
                ],
              ),
            ),
            if (bill.confidence.totalAmount < 0.6) ...[
              const SizedBox(height: 16),
              const FaktNotice(
                title: 'Montant à vérifier',
                message:
                    'Lecture incertaine du montant. Vérifie-le pour une analyse fiable.',
                tone: FaktNoticeTone.warning,
              ),
            ],
            if (hasComparison && !wellPositioned) ...[
              const SizedBox(height: 24),
              FaktCard(
                tone: FaktCardTone.brand,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FaktIconBadge(
                      icon: Icons.route_rounded,
                      color: AppColors.accent,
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
                          FaktPill(
                            label:
                                '≈ ${_eur(savings / 12)} récupérés chaque mois',
                            icon: Icons.trending_down_rounded,
                            color: AppColors.accent,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (offers.isNotEmpty) ...[
              const SizedBox(height: 24),
              FaktSectionHeader(
                eyebrow: 'Alternatives',
                title: offersFraming == OffersFraming.savings
                    ? 'Offres pour économiser'
                    : 'Meilleures offres du moment',
                subtitle: _offersNote(offersFraming),
              ),
              const SizedBox(height: 12),
              ...offers.map((o) => _OfferRow(offer: o, accent: accent)),
            ],
            const SizedBox(height: 20),
            if (!hasComparison || wellPositioned)
              FaktButton(
                onPressed: onGenerateLetter,
                icon: Icons.description_outlined,
                label: 'Générer ma lettre de résiliation',
                tone: FaktButtonTone.secondary,
              ),
          ]),
        ),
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
              FaktButton(
                onPressed: onChangeProvider,
                icon: Icons.swap_horiz_rounded,
                label: 'Changer et économiser ~${eur(savings)}/an',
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
    required this.accent,
    required this.wellPositioned,
    required this.savings,
    required this.percent,
    required this.eur,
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
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    final rnd = math.Random();
    // 9 confettis projetés vers le haut, comme le prototype (dx ∈ [-70,70],
    // dy ∈ [-120,-20]).
    _sparks = List.generate(
      9,
      (_) => _Spark(
        dx: rnd.nextDouble() * 140 - 70,
        dy: rnd.nextDouble() * -100 - 20,
      ),
    );
    if (_celebrating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        if (mounted && !reduceMotion) {
          HapticFeedback.mediumImpact();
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
    final theme = context.faktTheme;
    final accent = widget.accent;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final hero = Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Eyebrow éditorial : catégorie visuelle + verdict.
        Text(
          widget.wellPositioned
              ? 'Tu es déjà bien placé'
              : 'Économie potentielle',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: accent,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        if (widget.wellPositioned) ...[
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
        ] else
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: widget.savings.toDouble()),
            duration: reduceMotion ? Duration.zero : AppMotion.entrance,
            curve: AppMotion.enter,
            builder: (_, v, __) {
              final rounded = v.round();
              return Column(
                children: [
                  FaktHeroNumber(
                    value: '$rounded',
                    unit: '€',
                    suffix: '/an',
                    size: 124,
                    color: accent,
                  ),
                ],
              );
            },
          ),
        const SizedBox(height: 10),
        if (!widget.wellPositioned)
          Text(
            '≈ ${widget.eur(widget.savings / 12)} chaque mois',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: theme.muted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        const SizedBox(height: 6),
        Container(
          height: 1,
          width: 48,
          color: theme.border,
        ),
      ],
    );

    if (!_celebrating || reduceMotion) return hero;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: _celebrate,
          builder: (context, child) {
            final t = Curves.easeOut.transform(_celebrate.value);
            return Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: (1 - t) * .3),
                    spreadRadius: t * 18,
                    blurRadius: 24,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: hero,
        ),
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
    final paint = Paint()
      ..color = color.withValues(alpha: (1 - t).clamp(0.0, 1.0));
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
    final userFraction = maxValue <= 0 ? 0.0 : userValue / maxValue;
    final marketFraction = maxValue <= 0 ? 0.0 : marketValue / maxValue;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    // Montants absents : afficher un message honnête plutôt que deux pistes
    // vides qui ressemblent à un chargement infini.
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

    Widget bar(String label, double fraction, Color color) {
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
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: fraction),
                  duration: reduceMotion ? Duration.zero : AppMotion.slow,
                  curve: AppMotion.enter,
                  builder: (_, value, __) => FractionallySizedBox(
                    widthFactor: value <= 0
                        ? 0
                        : value.clamp(.02, 1).toDouble(),
                    child: ColoredBox(color: color),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        bar('Toi', userFraction, theme.primary),
        const SizedBox(height: 10),
        bar('Marché', marketFraction, theme.info),
      ],
    );
  }
}

class _CompareRow extends StatelessWidget {
  final String label, value;
  final bool strong;
  final bool positive;
  const _CompareRow({
    required this.label,
    required this.value,
    this.strong = false,
    this.positive = false,
  });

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
              fontWeight: strong || positive
                  ? FontWeight.w900
                  : FontWeight.w700,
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
    child: Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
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
        FaktIconBadge(
          icon: Icons.storefront_rounded,
          color: offer.highlight ? accent : AppColors.accent2,
          size: 42,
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
