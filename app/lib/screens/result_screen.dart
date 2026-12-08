import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../services/bill_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home_shell.dart' show categoryIcon;

/// Résultat d'une facture : ce qu'on a lu + comparaison au marché + offres.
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

  Future<(Bill, Comparison)> _load() async {
    final service = BillService.instance;
    final bill = widget.bill ?? await service.bill(widget.billId);
    final comparison = widget.comparison ?? await service.compare(widget.billId);
    return (bill, comparison);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Résultat')),
      body: Aurora(
        child: SafeArea(
          bottom: false,
          child: FutureBuilder<(Bill, Comparison)>(
            future: _data,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                children: [
                  Reveal(child: _Header(bill: bill)),
                  const SizedBox(height: 18),
                  Reveal(delay: 120, child: _Verdict(comparison: comparison)),
                  const SizedBox(height: 18),
                  Reveal(
                    delay: 260,
                    child: _Details(bill: bill, comparison: comparison),
                  ),
                  if (comparison.offers.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    SectionTitle(comparison.hasSavings ? 'Offres moins chères' : 'Offres du moment'),
                    for (final o in comparison.offers) _OfferTile(offer: o),
                  ],
                  const SizedBox(height: 18),
                  const Text(
                    'Estimation indicative, calculée à partir des prix publics. '
                    'Vérifie les conditions de l’offre avant de changer.',
                    style: TextStyle(color: AppColors.faint, fontSize: 12, height: 1.4),
                  ),
                ],
              );
            },
          ),
        ),
      ),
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
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(16)),
          child: Icon(categoryIcon(bill.category), color: AppColors.green, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(bill.title, style: AppType.display(24, weight: 450, height: 1.1)),
              const SizedBox(height: 4),
              Text(categoryLabel(bill.category).toUpperCase(), style: AppType.label(size: 10)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Verdict extends StatefulWidget {
  const _Verdict({required this.comparison});

  final Comparison comparison;

  @override
  State<_Verdict> createState() => _VerdictState();
}

class _VerdictState extends State<_Verdict> {
  @override
  void initState() {
    super.initState();
    // Petit « clic » au moment où l'économie apparaît.
    if (widget.comparison.hasSavings) {
      Future<void>.delayed(const Duration(milliseconds: 1500), HapticFeedback.mediumImpact);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.comparison;
    final String kicker;
    final String body;
    final Color accent;
    final Widget headline;

    if (c.hasSavings) {
      kicker = 'Économie possible';
      body = 'C’est ce que tu pourrais économiser chaque année en changeant d’offre.';
      accent = AppColors.lime;
      headline = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CountUp(
              value: c.bestSavings,
              format: (v) => euros(v, decimals: 0),
              style: AppType.display(
                84,
                weight: 300,
                color: AppColors.lime,
              ).copyWith(shadows: [Shadow(color: AppColors.lime.withValues(alpha: .45), blurRadius: 40)]),
            ),
          ),
          Text('par an', style: AppType.display(22, italic: true, weight: 380, color: AppColors.text)),
        ],
      );
    } else if (c.available) {
      kicker = 'Bonne nouvelle';
      body = 'Ta facture est dans la moyenne basse du marché. Garde un œil sur les hausses.';
      accent = AppColors.greenLight;
      headline = Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'Tu es '),
            TextSpan(
              text: 'bien placé.',
              style: AppType.display(44, italic: true, weight: 360, color: AppColors.green),
            ),
          ],
        ),
        style: AppType.display(44, weight: 330, height: 1.05),
      );
    } else {
      kicker = 'Facture lue';
      body =
          'On n’a pas encore de prix de référence fiable pour cette facture. '
          'Les infos lues sont ci-dessous.';
      accent = AppColors.muted;
      headline = Text('Comparaison indisponible', style: AppType.display(34, weight: 340, height: 1.05));
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: RadialGradient(
          center: const Alignment(-.8, -1),
          radius: 1.6,
          colors: [accent.withValues(alpha: .16), AppColors.surface.withValues(alpha: .85)],
        ),
        border: Border.all(color: accent.withValues(alpha: .45)),
        boxShadow: [BoxShadow(color: accent.withValues(alpha: .12), blurRadius: 60, spreadRadius: -8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(kicker, color: accent),
          const SizedBox(height: 14),
          headline,
          const SizedBox(height: 12),
          Text(body, style: const TextStyle(color: AppColors.muted, height: 1.45)),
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
    final rows = <(String, String)>[
      if (bill.total != null) ('Montant de la facture', euros(bill.total!)),
      if (bill.monthly != null) ('Abonnement mensuel', euros(bill.monthly!)),
      if (bill.planName != null && bill.planName!.trim().isNotEmpty) ('Offre', bill.planName!),
      if (bill.period != null) ('Période', bill.period!),
      if (comparison.annualUser != null) ('Ton coût annuel estimé', euros(comparison.annualUser!, decimals: 0)),
      if (comparison.marketAvgAnnual != null) ('Moyenne du marché', euros(comparison.marketAvgAnnual!, decimals: 0)),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++)
              LeaderRow(
                label: rows[i].$1,
                value: rows[i].$2,
                valueColor: rows[i].$1 == 'Moyenne du marché' ? AppColors.green : AppColors.text,
              ),
          ],
        ),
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
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          title: Row(
            children: [
              Flexible(
                child: Text(offer.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              if (offer.highlight) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.green.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Recommandé',
                    style: TextStyle(color: AppColors.green, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
          subtitle: offer.label != null ? Text(offer.label!, style: const TextStyle(color: AppColors.muted)) : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (offer.monthlyPrice != null)
                Text('${euros(offer.monthlyPrice!)}/mois', style: AppType.data(size: 13, color: AppColors.green)),
              if (url != null) const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
          onTap: url == null ? null : () => openLink(context, url),
        ),
      ),
    );
  }
}
