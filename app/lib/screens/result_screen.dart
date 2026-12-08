import 'package:flutter/material.dart';

import '../models.dart';
import '../services/bill_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart' show CategoryBadge;

/// Résultat d'une facture : verdict animé (confettis si économie), duel
/// « toi vs marché », détails lus et offres.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.billId, this.bill, this.comparison});

  final String billId;
  final Bill? bill;
  final Comparison? comparison;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late Future<(Bill, Comparison)> _data = _load();
  // Les confettis ne partent que juste après une analyse, pas en revenant
  // consulter une ancienne facture.
  late final bool _fresh = widget.comparison != null;

  Future<(Bill, Comparison)> _load() async {
    final service = BillService.instance;
    final bill = widget.bill ?? await service.bill(widget.billId);
    final comparison = widget.comparison ?? await service.compare(widget.billId);
    return (bill, comparison);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        intensity: .8,
        child: FutureBuilder<(Bill, Comparison)>(
          future: _data,
          builder: (context, snap) {
            final ready = snap.connectionState == ConnectionState.done && snap.hasData;
            return Stack(
              children: [
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: Row(
                          children: [
                            GlassIconButton(
                              icon: Icons.arrow_back_rounded,
                              size: 42,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: 12),
                            const Text('Résultat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Expanded(child: _body(snap)),
                    ],
                  ),
                ),
                if (ready && _fresh && snap.data!.$2.hasSavings) const Positioned.fill(child: ConfettiBurst()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _body(AsyncSnapshot<(Bill, Comparison)> snap) {
    if (snap.connectionState != ConnectionState.done) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Skeleton(height: 60),
          SizedBox(height: 16),
          Skeleton(height: 200, radius: 30),
          SizedBox(height: 16),
          Skeleton(height: 140),
        ],
      );
    }
    if (snap.hasError) {
      return MessageView(
        icon: Icons.wifi_off_rounded,
        title: 'Chargement impossible',
        body: friendlyError(snap.error!),
        actionLabel: 'Réessayer',
        onAction: () => setState(() => _data = _load()),
      );
    }
    final (bill, comparison) = snap.data!;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: [
        Reveal(child: _Header(bill: bill)),
        const SizedBox(height: 18),
        Reveal(index: 1, offset: 40, child: _Verdict(comparison: comparison)),
        if (comparison.annualUser != null && comparison.marketAvgAnnual != null) ...[
          const SizedBox(height: 16),
          Reveal(
            index: 2,
            child: _Duel(user: comparison.annualUser!, market: comparison.marketAvgAnnual!),
          ),
        ],
        const SizedBox(height: 16),
        Reveal(index: 3, child: _Details(bill: bill, comparison: comparison)),
        if (comparison.offers.isNotEmpty) ...[
          const SizedBox(height: 24),
          Reveal(
            index: 4,
            child: SectionTitle(comparison.hasSavings ? 'Offres moins chères' : 'Offres du moment'),
          ),
          for (var i = 0; i < comparison.offers.length; i++)
            Reveal(index: 5 + i, child: _OfferTile(offer: comparison.offers[i])),
        ],
        const SizedBox(height: 18),
        const Text(
          'Estimation indicative, calculée à partir des prix publics. '
          'Vérifie les conditions de l’offre avant de changer.',
          style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CategoryBadge(category: bill.category, size: 56),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(bill.title,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.6)),
              Text(
                [categoryLabel(bill.category), if (bill.total != null) euros(bill.total!)].join(' · '),
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.comparison});

  final Comparison comparison;

  @override
  Widget build(BuildContext context) {
    final c = comparison;
    if (c.hasSavings) {
      return SpinningBorder(
        radius: 30,
        child: Container(
          decoration: const BoxDecoration(gradient: AppGradients.hero),
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('💸  ÉCONOMIE POSSIBLE',
                  style: TextStyle(
                      color: AppColors.green, fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ShaderMask(
                    shaderCallback: (rect) => AppGradients.primary.createShader(rect),
                    child: CountUp(
                      value: c.bestSavings,
                      format: (v) => euros(v, decimals: 0),
                      style: const TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2.5,
                        height: 1,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 6, bottom: 8),
                    child: Text('/ an', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Soit environ ${euros(c.bestSavings / 12, decimals: 0)} de plus dans ta poche chaque mois, '
                'en changeant d’offre.',
                style: const TextStyle(color: AppColors.muted, height: 1.4),
              ),
            ],
          ),
        ),
      );
    }

    final good = c.available;
    return LiquidGlass(
      radius: 30,
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          Floating(
            amplitude: 4,
            child: Text(good ? '🏆' : '🔎', style: const TextStyle(fontSize: 46)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  good ? 'Tu es bien placé' : 'Comparaison indisponible',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5),
                ),
                const SizedBox(height: 6),
                Text(
                  good
                      ? 'Ta facture est dans la moyenne basse du marché. On garde un œil sur les hausses.'
                      : 'On n’a pas encore de prix de référence fiable pour cette facture. '
                          'Les infos lues sont ci-dessous.',
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Deux barres qui poussent : ton coût annuel face à la moyenne du marché.
class _Duel extends StatelessWidget {
  const _Duel({required this.user, required this.market});

  final double user;
  final double market;

  @override
  Widget build(BuildContext context) {
    final max = user > market ? user : market;
    Widget bar(String label, double value, Gradient gradient, int delayMs) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600))),
                Text('${euros(value, decimals: 0)}/an', style: const TextStyle(fontWeight: FontWeight.w900)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 14,
                color: Colors.white.withValues(alpha: .06),
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: max <= 0 ? 0 : value / max),
                  duration: Duration(milliseconds: 1300 + delayMs),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => FractionallySizedBox(
                    widthFactor: v,
                    child: DecoratedBox(decoration: BoxDecoration(gradient: gradient)),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return LiquidGlass(
      radius: 26,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Toi vs le marché', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          bar(
            'Ton coût estimé',
            user,
            LinearGradient(colors: [
              (user > market ? AppColors.danger : AppColors.green).withValues(alpha: .6),
              user > market ? AppColors.danger : AppColors.green,
            ]),
            0,
          ),
          bar('Moyenne du marché', market, AppGradients.primary, 300),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.bill, required this.comparison});

  final Bill bill;
  final Comparison comparison;

  @override
  Widget build(BuildContext context) {
    final rows = <(IconData, String, String)>[
      if (bill.total != null) (Icons.receipt_rounded, 'Montant de la facture', euros(bill.total!)),
      if (bill.monthly != null) (Icons.calendar_month_rounded, 'Abonnement mensuel', euros(bill.monthly!)),
      if (bill.planName != null && bill.planName!.trim().isNotEmpty) (Icons.sell_rounded, 'Offre', bill.planName!),
      if (bill.period != null) (Icons.date_range_rounded, 'Période', bill.period!),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return LiquidGlass(
      radius: 26,
      shadow: false,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: Colors.white.withValues(alpha: .07)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Icon(rows[i].$1, size: 18, color: AppColors.green),
                  const SizedBox(width: 12),
                  Expanded(child: Text(rows[i].$2, style: const TextStyle(color: AppColors.muted))),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(rows[i].$3,
                        textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OfferTile extends StatelessWidget {
  const _OfferTile({required this.offer});

  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final url = offer.url;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        onTap: url == null ? null : () => openLink(context, url),
        scale: .97,
        child: LiquidGlass(
          radius: 22,
          shadow: false,
          tint: offer.highlight ? AppColors.green : null,
          variant: offer.highlight ? GlassVariant.clear : GlassVariant.regular,
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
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
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                        ),
                        if (offer.highlight) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              gradient: AppGradients.primary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('Recommandé',
                                style: TextStyle(
                                    color: AppColors.background, fontSize: 11, fontWeight: FontWeight.w900)),
                          ),
                        ],
                      ],
                    ),
                    if (offer.label != null) ...[
                      const SizedBox(height: 3),
                      Text(offer.label!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ],
                  ],
                ),
              ),
              if (offer.monthlyPrice != null)
                Text('${euros(offer.monthlyPrice!)}/mois', style: const TextStyle(fontWeight: FontWeight.w900)),
              if (url != null) ...[
                const SizedBox(width: 4),
                const Icon(Icons.arrow_outward_rounded, color: AppColors.green, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
