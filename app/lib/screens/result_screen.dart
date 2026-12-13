import 'package:flutter/material.dart';

import '../models.dart';
import '../services/bill_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart' show CategoryBadge;
import 'paywall_screen.dart';
import 'share_card.dart';
import '../ui/app_icons.dart';
import '../ui/mascot.dart';

/// Résultat d'une facture : verdict animé (confettis si économie), duel
/// « toi vs marché », détails lus et offres.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.billId,
    this.bill,
    this.comparison,
    this.onDelete,
    this.onScanAnother,
  });

  final String billId;
  final Bill? bill;
  final Comparison? comparison;

  /// Appelés après la fermeture de l'écran (la suppression propose « Annuler »).
  final ValueChanged<Bill>? onDelete;
  final VoidCallback? onScanAnother;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late Future<(Bill, Comparison)> _data = _load();
  // Les confettis ne partent que juste après une analyse, pas en revenant
  // consulter une ancienne facture.
  late final bool _fresh = widget.comparison != null;

  @override
  void initState() {
    super.initState();
    // Juste après une économie trouvée : bon moment pour demander un avis
    // (iOS décide s'il l'affiche, 3 fois par an au maximum).
    if (_fresh) {
      _data.then((d) async {
        if (!d.$2.hasSavings) return;
        await Future<void>.delayed(const Duration(seconds: 4));
        if (mounted) await NotificationService.askReview();
      }).catchError((_) {});
    }
  }

  Future<(Bill, Comparison)> _load({bool fresh = false}) async {
    final service = BillService.instance;
    final bill = (fresh ? null : widget.bill) ?? await service.bill(widget.billId);
    final comparison = (fresh ? null : widget.comparison) ?? await service.compare(widget.billId);
    return (bill, comparison);
  }

  /// Après une correction (volume, catégorie) : relit la facture et recompare.
  Future<void> _correct(Future<void> Function() change) async {
    try {
      await change();
      final next = _load(fresh: true);
      setState(() => _data = next);
      await next;
    } catch (e) {
      if (mounted) showError(context, e);
    }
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
                              icon: AppIcons.back,
                              size: 42,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text('Résultat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                            ),
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 300),
                              opacity: ready && widget.onDelete != null ? 1 : 0,
                              child: GlassIconButton(
                                icon: AppIcons.delete,
                                size: 42,
                                tooltip: 'Supprimer la facture',
                                onTap: ready && widget.onDelete != null
                                    ? () {
                                        final bill = snap.data!.$1;
                                        Navigator.of(context).pop();
                                        widget.onDelete!(bill);
                                      }
                                    : null,
                              ),
                            ),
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
    if (!snap.hasData && !snap.hasError) {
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
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ProblemView.fromError(
          snap.error!,
          onRetry: () => setState(() => _data = _load()),
          onBack: () => Navigator.of(context).pop(),
        ),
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
        // La réponse d'abord : l'offre à prendre, juste sous l'économie.
        if (comparison.offers.isNotEmpty) ...[
          const SizedBox(height: 14),
          Reveal(index: 2, child: _BestOffer(offer: comparison.offers.first, comparison: comparison, bill: bill)),
        ],
        if (bill.category == 'telecom_mobile' || bill.category == 'telecom_internet') ...[
          const SizedBox(height: 16),
          Reveal(
            index: 3,
            child: _PlanFacts(
              bill: bill,
              comparison: comparison,
              onVolume: (go, unlimited) => _correct(
                () => BillService.instance.setDataVolume(bill.id, go: go, unlimited: unlimited),
              ),
              onCategory: (cat) => _correct(() => BillService.instance.setCategory(bill.id, cat)),
            ),
          ),
        ],
        if (bill.category == 'assurance_sante') ...[
          const SizedBox(height: 16),
          Reveal(
            index: 3,
            child: _PersonsPicker(
              current: comparison.persons,
              onPick: (n) => _correct(() => BillService.instance.setInsuredPersons(bill.id, n)),
            ),
          ),
        ],
        // Sans offre à proposer, la comparaison au marché reste le seul repère.
        if (comparison.offers.isEmpty && comparison.annualUser != null && comparison.marketAvgAnnual != null) ...[
          const SizedBox(height: 16),
          Reveal(
            index: 3,
            child: _Duel(user: comparison.annualUser!, market: comparison.marketAvgAnnual!),
          ),
        ],
        if (_fresh) ...[
          const SizedBox(height: 16),
          Reveal(index: 3, child: _AlertOptIn(watchesOffers: const {'telecom_mobile', 'telecom_internet', 'electricite'}.contains(bill.category))),
        ],
        if (comparison.hasSavings) ...[
          const SizedBox(height: 12),
          Reveal(
            index: 3,
            child: GlassButton(
              label: 'Partager ma trouvaille',
              icon: AppIcons.share,
              onTap: () => showShareSavings(context, bill: bill, savings: comparison.bestSavings),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Reveal(
          index: 4,
          child: _NextSteps(
            comparison: comparison,
            onScanAnother: widget.onScanAnother == null
                ? null
                : () {
                    Navigator.of(context).pop();
                    widget.onScanAnother!();
                  },
          ),
        ),
        const SizedBox(height: 16),
        Reveal(index: 4, child: _Details(bill: bill, comparison: comparison)),
        if (comparison.offers.length > 1) ...[
          const SizedBox(height: 24),
          const Reveal(index: 5, child: SectionTitle('Autres offres')),
          for (var i = 1; i < comparison.offers.length; i++)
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
                      color: AppColors.muted, fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w800)),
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

    if (c.needsPersons) {
      return LiquidGlass(
        radius: 30,
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            const Mascot(mood: MascotMood.searching, size: 50),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Combien de personnes couvertes ?',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                  SizedBox(height: 6),
                  Text(
                    'Une mutuelle familiale coûte forcément plus qu’une mutuelle solo. '
                    'Indique-le juste en dessous pour une comparaison juste.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (c.needsDataVolume) {
      return LiquidGlass(
        radius: 30,
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            const Mascot(mood: MascotMood.searching, size: 50),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Combien de Go dans ton forfait ?',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                  SizedBox(height: 6),
                  Text(
                    'Ta facture ne l’indique pas clairement. Choisis-le juste en dessous : '
                    'on te compare seulement à des forfaits équivalents.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final good = c.available;
    return LiquidGlass(
      radius: 30,
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          Mascot(mood: good ? MascotMood.ok : MascotMood.searching, size: 50),
          const SizedBox(width: 6),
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

/// La meilleure offre, juste sous le verdict : ce que tu paies, ce que tu paierais, et le bouton.
class _BestOffer extends StatelessWidget {
  const _BestOffer({required this.offer, required this.comparison, required this.bill});

  final Offer offer;
  final Comparison comparison;
  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final url = offer.url;
    final savings = comparison.hasSavings;
    final yours = comparison.annualUser != null ? comparison.annualUser! / 12 : bill.monthly;
    final theirs = offer.monthlyPrice;
    final showDuel = savings && yours != null && theirs != null && theirs < yours;
    return LiquidGlass(
      radius: 28,
      tint: savings ? AppColors.green.withValues(alpha: .10) : null,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            savings ? 'TA MEILLEURE OPTION' : 'OFFRE DU MOMENT',
            style: const TextStyle(fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w800, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(offer.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                    if (offer.label != null) ...[
                      const SizedBox(height: 2),
                      Text(offer.label!, style: const TextStyle(color: AppColors.muted, fontSize: 14)),
                    ],
                  ],
                ),
              ),
              if (theirs != null && !showDuel)
                Text('${euros(theirs)}/mois', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            ],
          ),
          if (showDuel) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _PriceBox(label: 'Aujourd’hui', value: yours, muted: true)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: AppIcon(AppIcons.forward, size: 20, color: AppColors.green),
                ),
                Expanded(child: _PriceBox(label: 'Avec ${offer.name}', value: theirs, muted: false)),
              ],
            ),
          ],
          if (url != null) ...[
            const SizedBox(height: 16),
            savings
                ? GradientButton(label: 'Voir l’offre', icon: AppIcons.outward, onTap: () => openLink(context, url))
                : GlassButton(label: 'Voir l’offre', icon: AppIcons.outward, onTap: () => openLink(context, url)),
          ],
          if (offer.partner) ...[
            const SizedBox(height: 8),
            const Text(
              'Lien partenaire : MyFakt peut toucher une commission, sans surcoût pour toi. Le classement n’en tient pas compte.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriceBox extends StatelessWidget {
  const _PriceBox({required this.label, required this.value, required this.muted});

  final String label;
  final double value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: muted ? Colors.white.withValues(alpha: .05) : AppColors.green.withValues(alpha: .14),
        border: Border.all(color: muted ? Colors.white.withValues(alpha: .10) : AppColors.green.withValues(alpha: .45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(TextSpan(children: [
              TextSpan(
                text: euros(value),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: muted ? AppColors.text : AppColors.green,
                  decoration: muted ? TextDecoration.lineThrough : null,
                  decorationColor: AppColors.muted,
                ),
              ),
              const TextSpan(text: '/mois', style: TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ])),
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
                    heightFactor: 1,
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
    final rows = <(AppIconData, String, String)>[
      if (bill.total != null) (AppIcons.receipt, 'Montant de la facture', euros(bill.total!)),
      if (bill.monthly != null && (bill.total == null || (bill.total! - bill.monthly!).abs() >= .01))
        (AppIcons.calendar, 'Abonnement mensuel', euros(bill.monthly!)),
      if (bill.planName != null && bill.planName!.trim().isNotEmpty) (AppIcons.tag, 'Offre', bill.planName!),
      if (bill.period != null) (AppIcons.calendar, 'Période', bill.period!),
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
                  AppIcon(rows[i].$1, size: 18, color: AppColors.text),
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
          tint: offer.highlight ? AppColors.green.withValues(alpha: .16) : null,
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
                    if (offer.partner) ...[
                      const SizedBox(height: 3),
                      const Text('Lien partenaire, sans surcoût. N\'influence pas le classement.',
                          style: TextStyle(color: AppColors.muted, fontSize: 11.5)),
                    ],
                  ],
                ),
              ),
              if (offer.monthlyPrice != null)
                Text('${euros(offer.monthlyPrice!)}/mois', style: const TextStyle(fontWeight: FontWeight.w900)),
              if (url != null) ...[
                const SizedBox(width: 4),
                const AppIcon(AppIcons.outward, color: AppColors.green, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// « Et maintenant ? » : l'étape suivante, toujours claire.
class _NextSteps extends StatelessWidget {
  const _NextSteps({required this.comparison, this.onScanAnother});

  final Comparison comparison;
  final VoidCallback? onScanAnother;

  @override
  Widget build(BuildContext context) {
    final steps = comparison.hasSavings
        ? const [
            (AppIcons.outward, 'Ouvre l’offre', 'Le bouton plus haut mène directement au site de l’opérateur.'),
            (AppIcons.document, 'Souscris en ligne', 'Pour l’énergie et la box, le nouveau fournisseur s’occupe souvent de résilier l’ancien contrat.'),
            (AppIcons.checkCircle, 'Vérifie l’économie', 'Scanne ta prochaine facture : on compare avant / après.'),
          ]
        : const [
            (AppIcons.shield, 'Garde ton contrat', 'Il est bien placé. Rien à faire de ton côté.'),
            (AppIcons.scan, 'Passe à la suivante', 'Box, mobile, assurance : une autre facture cache peut-être une économie.'),
          ];
    return LiquidGlass(
      radius: 24,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'ET MAINTENANT ?',
            style: TextStyle(fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w800, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: .08),
                      border: Border.all(color: Colors.white.withValues(alpha: .14)),
                    ),
                    child: AppIcon(steps[i].$1, size: 17, color: AppColors.text),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${i + 1}. ${steps[i].$2}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(steps[i].$3, style: const TextStyle(color: AppColors.muted, height: 1.35, fontSize: 13.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (onScanAnother != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: comparison.hasSavings
                  ? GlassButton(label: 'Scanner une autre facture', icon: AppIcons.scan, onTap: onScanAnother)
                  : GradientButton(label: 'Scanner une autre facture', icon: AppIcons.scan, onTap: onScanAnother),
            ),
        ],
      ),
    );
  }
}

/// Forfait mobile : volume de data retenu pour la comparaison, modifiable.
/// Box / mobile : la catégorie se corrige si la lecture s'est trompée.
class _PlanFacts extends StatefulWidget {
  const _PlanFacts({required this.bill, required this.comparison, required this.onVolume, required this.onCategory});

  final Bill bill;
  final Comparison comparison;
  final Future<void> Function(double? go, bool unlimited) onVolume;
  final Future<void> Function(String category) onCategory;

  @override
  State<_PlanFacts> createState() => _PlanFactsState();
}

class _PlanFactsState extends State<_PlanFacts> {
  static const _volumes = <double>[5, 20, 50, 100, 200, 350];
  bool _busy = false;

  Future<void> _run(Future<void> Function() f) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await f();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _go(double v) => '${v == v.roundToDouble() ? v.toInt() : v} Go';

  @override
  Widget build(BuildContext context) {
    final mobile = widget.bill.category == 'telecom_mobile';
    final c = widget.comparison;
    final current = c.dataUnlimited ? 'Illimité' : c.dataGo != null ? _go(c.dataGo!) : null;

    Widget chip(String label, bool selected, VoidCallback onTap) => Pressable(
          onTap: _busy ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: selected ? AppColors.green.withValues(alpha: .22) : Colors.white.withValues(alpha: .05),
              border: Border.all(color: selected ? AppColors.green : Colors.white.withValues(alpha: .12)),
            ),
            child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        );

    return LiquidGlass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mobile) ...[
            Row(
              children: [
                const Expanded(
                  child: Text('Ton forfait', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                if (_busy)
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Text(current ?? 'Volume inconnu',
                      style: TextStyle(
                          color: current == null ? AppColors.gold : AppColors.muted, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 4),
            const Text('On ne te propose que des forfaits avec au moins autant de data.',
                style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.35)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in _volumes)
                  chip(_go(v), !c.dataUnlimited && c.dataGo == v, () => _run(() => widget.onVolume(v, false))),
                chip('Illimité', c.dataUnlimited, () => _run(() => widget.onVolume(null, true))),
              ],
            ),
            const SizedBox(height: 4),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _busy
                  ? null
                  : () => _run(() => widget.onCategory(mobile ? 'telecom_internet' : 'telecom_mobile')),
              child: Text(
                mobile ? 'Ce n’est pas un forfait mobile ? C’est une box internet' : 'C’est plutôt un forfait mobile ?',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mutuelle : nombre de personnes couvertes (la référence est par personne).
class _PersonsPicker extends StatefulWidget {
  const _PersonsPicker({required this.current, required this.onPick});

  final int? current;
  final Future<void> Function(int persons) onPick;

  @override
  State<_PersonsPicker> createState() => _PersonsPickerState();
}

class _PersonsPickerState extends State<_PersonsPicker> {
  bool _busy = false;

  Future<void> _pick(int n) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onPick(n);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Personnes couvertes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              if (_busy)
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              else
                Text(widget.current == null ? 'À préciser' : '${widget.current}',
                    style: TextStyle(
                        color: widget.current == null ? AppColors.gold : AppColors.muted,
                        fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Toi, ton conjoint, tes enfants : tous ceux que le contrat couvre.',
              style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.35)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var n = 1; n <= 6; n++)
                Pressable(
                  onTap: _busy ? null : () => _pick(n),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 46,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: widget.current == n
                          ? AppColors.green.withValues(alpha: .22)
                          : Colors.white.withValues(alpha: .05),
                      border: Border.all(
                          color: widget.current == n ? AppColors.green : Colors.white.withValues(alpha: .12)),
                    ),
                    child: Text(n == 6 ? '6+' : '$n', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Propose d'activer les notifications, une seule fois (tant qu'iOS n'a pas eu de réponse).
class _AlertOptIn extends StatefulWidget {
  const _AlertOptIn({required this.watchesOffers});

  /// Catégorie où l'on surveille les offres (mobile, box, électricité).
  final bool watchesOffers;

  @override
  State<_AlertOptIn> createState() => _AlertOptInState();
}

class _AlertOptInState extends State<_AlertOptIn> {
  /// La surveillance est réservée à Premium : sans abonnement, la carte mène au paywall.
  late final Future<(bool, bool)> _state = () async {
    final premium = await BillService.instance.usage().then((u) => u.limit == null).catchError((_) => false);
    final canAsk = await NotificationService.canAsk();
    return (premium, canAsk);
  }();
  bool? _done;
  bool _busy = false;

  Future<void> _enable() async {
    setState(() => _busy = true);
    final ok = await NotificationService.enable();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = ok;
    });
  }

  Future<void> _subscribe() async {
    final ok = await showPaywall(context);
    if (!ok || !mounted) return;
    if (await NotificationService.canAsk()) await _enable();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(bool, bool)>(
      future: _state,
      builder: (context, snap) {
        final state = snap.data;
        if (state == null) return const SizedBox.shrink();
        final (premium, canAsk) = state;
        // Premium déjà autorisé (ou refusé) : rien à proposer.
        if (premium && !canAsk) return const SizedBox.shrink();
        if (_done != null) {
          return Text(
            _done! ? 'C’est noté : on te prévient dès qu’il y a du nouveau.' : 'D’accord, pas de notifications.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          );
        }
        return LiquidGlass(
          radius: 24,
          shadow: false,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const AppIcon(AppIcons.bell, size: 20, color: AppColors.green),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.watchesOffers ? 'Une offre moins chère sort ?' : 'Laisse MyFakt surveiller ta facture',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                widget.watchesOffers
                    ? 'On surveille les prix chaque jour et on te prévient si une offre équivalente devient moins chère, '
                        'si ton prix augmente ou si ton engagement se termine.'
                    : 'On te prévient si ton prix augmente et 30 jours avant la fin de ton engagement.',
                style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.35),
              ),
              const SizedBox(height: 12),
              premium
                  ? GlassButton(label: 'Activer les alertes', icon: AppIcons.bell, onTap: _busy ? null : _enable)
                  : GlassButton(label: 'Activer la surveillance · Premium', icon: AppIcons.bell, onTap: _busy ? null : _subscribe),
            ],
          ),
        );
      },
    );
  }
}
