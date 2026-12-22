import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../bill_advice.dart';
import '../models.dart';
import '../services/bill_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart' show CategoryBadge, billMoney;
import 'paywall_screen.dart';
import 'share_card.dart';
import '../ui/app_icons.dart';
import '../ui/mascot.dart';
import '../services/analytics.dart';

/// Une décision principale, les justificatifs puis les outils facultatifs.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.billId,
    this.bill,
    this.comparison,
    this.onCompared,
    this.onDelete,
    this.onScanAnother,
  });

  final String billId;
  final Bill? bill;
  final Comparison? comparison;
  final void Function(Bill bill, Comparison comparison)? onCompared;

  /// Appelés après la fermeture de l'écran (la suppression propose « Annuler »).
  final ValueChanged<Bill>? onDelete;
  final VoidCallback? onScanAnother;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late Future<(Bill, Comparison)> _data = _load();
  bool _correcting = false;
  // Les confettis ne partent que juste après une analyse, pas en revenant
  // consulter une ancienne facture.
  late final bool _fresh = widget.comparison != null;

  @override
  void initState() {
    super.initState();
    _data.then((d) => Analytics.log('result_viewed', {
          'fresh': _fresh,
          'category': d.$1.category,
          'savings': d.$2.hasSavings,
        })).catchError((_) {});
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
    final result = (fresh ? null : widget.comparison) ?? await service.compare(widget.billId);
    // Un résultat en cache ne doit jamais rouvrir le partage d’un gain incertain.
    final comparison = switch (bill) {
      _ when bill.currency != 'EUR' => const Comparison(available: false, reason: 'unsupported_currency'),
      _ when bill.partial => const Comparison(available: false, reason: 'partial'),
      _ when bill.scan?.hasConflict == true => const Comparison(available: false, reason: 'check_bill'),
      _ => result,
    };
    if (mounted && (fresh || widget.bill == null || widget.comparison == null)) {
      widget.onCompared?.call(bill, comparison);
    }
    return (bill, comparison);
  }

  /// Après une correction (volume, catégorie) : relit la facture et recompare.
  Future<void> _correct(Bill bill, Future<void> Function() change) async {
    if (_correcting) return;
    setState(() => _correcting = true);
    try {
      await change();
      if (!mounted) return;
      // Si la relecture échoue, l'ancien gain n'est plus valable pour le lot.
      widget.onCompared?.call(bill, Comparison.unavailable);
      final next = _load(fresh: true);
      setState(() => _data = next);
      await next;
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _correcting = false);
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
            if (_correcting) {
              return const PopScope(
                canPop: false,
                child: Center(child: CircularProgressIndicator()),
              );
            }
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
    if (snap.connectionState != ConnectionState.done || (!snap.hasData && !snap.hasError)) {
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
          onRetry: () => setState(() => _data = _load(fresh: true)),
          onBack: () => Navigator.of(context).pop(),
        ),
      );
    }
    final (bill, comparison) = snap.data!;
    final retry = bill.currency != 'EUR' || bill.partial ||
        comparison.reason == 'partial' || comparison.reason == 'check_bill';
    void scanAnother() {
      Navigator.of(context).pop();
      widget.onScanAnother?.call();
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: [
        Reveal(child: _Header(bill: bill)),
        const SizedBox(height: 18),
        Reveal(
          index: 1,
          offset: 40,
          child: _DecisionCard(
            bill: bill,
            comparison: comparison,
            onRescan: widget.onScanAnother == null ? null : scanAnother,
            onRetry: () => setState(() => _data = _load(fresh: true)),
          ),
        ),
        if (!retry && (bill.category == 'telecom_mobile' || bill.category == 'telecom_internet')) ...[
          const SizedBox(height: 16),
          Reveal(
            index: 3,
            child: _PlanFacts(
              bill: bill,
              comparison: comparison,
              onVolume: (go, unlimited) => _correct(
                bill,
                () => BillService.instance.setDataVolume(bill.id, go: go, unlimited: unlimited),
              ),
              onCategory: (cat) => _correct(bill, () => BillService.instance.setCategory(bill.id, cat)),
            ),
          ),
        ],
        if (!retry && bill.category == 'assurance_sante') ...[
          const SizedBox(height: 16),
          Reveal(
            index: 3,
            child: _PersonsPicker(
              current: comparison.persons,
              onPick: (n) => _correct(bill, () => BillService.instance.setInsuredPersons(bill.id, n)),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Reveal(index: 4, child: _Details(bill: bill)),
        if ((_fresh && !retry) || comparison.hasSavings || widget.onScanAnother != null)
          ExpansionTile(
            title: const Text('Autres actions', style: TextStyle(fontSize: 14)),
            childrenPadding: const EdgeInsets.only(bottom: 12),
            children: [
              if (comparison.hasSavings)
                GlassButton(
                  label: 'Partager mon estimation', icon: AppIcons.share,
                  onTap: () => showShareSavings(context, bill: bill, savings: comparison.bestSavings),
                ),
              if (_fresh && !retry) ...[
                const SizedBox(height: 12),
                _AlertOptIn(watchesOffers: const {'telecom_mobile', 'telecom_internet', 'electricite'}.contains(bill.category)),
              ],
              if (widget.onScanAnother != null) ...[
                const SizedBox(height: 12),
                GlassButton(label: 'Scanner une autre facture', icon: AppIcons.scan, onTap: scanAnother),
              ],
            ],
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
                [
                  categoryLabel(bill.category),
                  if (bill.total != null && bill.scan?.hasConflict != true) billMoney(bill, bill.total!),
                ].join(' · '),
                style: const TextStyle(color: AppColors.muted),
              ),
              if (bill.scan case final scan?) ...[
                const SizedBox(height: 4),
                Text(scan.summary, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DecisionCard extends StatelessWidget {
  const _DecisionCard({required this.bill, required this.comparison, required this.onRetry, this.onRescan});

  final Bill bill;
  final Comparison comparison;
  final VoidCallback onRetry;
  final VoidCallback? onRescan;

  @override
  Widget build(BuildContext context) {
    final c = comparison;
    if (bill.currency != 'EUR') {
      return _notice(
        'Devise non prise en charge',
        'MyFakt compare uniquement les contrats en euros. Les montants ci-dessous gardent la devise de ta facture.',
      );
    }
    if (bill.partial || c.reason == 'partial' || c.reason == 'check_bill') {
      final partial = bill.partial || c.reason == 'partial';
      final conflict = bill.scan?.conflictHint;
      return _notice(
        partial ? 'Lecture partielle' : conflict != null ? 'Lecture à vérifier' : 'Montant à vérifier',
        partial
            ? 'Certaines pages manquent. Vérifie le total et la période ci-dessous. Pour comparer, importe le récapitulatif et le détail de cette facture ensemble.'
            : conflict == null
                ? 'Je ne peux pas confirmer le coût de cette facture. Vérifie la devise, le total TTC et les dates avant de relancer la lecture.'
                : '$conflict À l’import, utilise « Choisir les pages » pour isoler le récapitulatif et son détail.',
        action: onRescan == null ? null : GradientButton(label: 'Importer à nouveau', icon: AppIcons.scan, onTap: onRescan),
      );
    }
    if (c.needsDataVolume) {
      return _notice('Combien de Go dans ton forfait ?', 'Indique le volume prévu dans ton forfait, même si tu en consommes moins.');
    }
    if (c.needsPersons) {
      return _notice('Combien de personnes couvertes ?', 'Précise-le pour préparer une demande de tarif adaptée à ton foyer.');
    }
    if (c.hasSavings) return _offer(context, c.offers.single);
    if (c.reason == 'keep' && c.wellPositioned) {
      return _notice('Garde ton contrat', 'Parmi les offres comparables que j’ai pu vérifier, aucune ne te fait gagner au moins 1 € sur 12 mois.');
    }
    if (c.reason == 'engaged') {
      final end = frDate(bill.engagementEnd);
      return _notice('Vérifie ton engagement', 'Ton engagement est encore en cours${end == null ? '' : ' jusqu’au $end'}. Demande le montant des frais de départ avant de changer.');
    }
    if (c.reason == null) {
      return _notice('Comparaison à relancer', 'La facture est enregistrée. Réessaie sans la scanner à nouveau.',
        action: GradientButton(label: 'Relancer la comparaison', icon: AppIcons.refresh, onTap: onRetry));
    }
    if (c.reason == 'insufficient_bill_data' && bill.category == 'electricite') {
      return _notice(
        'Complète la lecture',
        '${_comparisonLimit()} Importe la facture détaillée avec le récapitulatif et la page « Détail de ma consommation » si elle est disponible.',
        action: onRescan == null ? null : GradientButton(label: 'Importer la facture détaillée', icon: AppIcons.scan, onTap: onRescan),
      );
    }
    final discount = c.reason == 'uncertain_discount';
    final request = discount
        ? 'Bonjour, pouvez-vous me confirmer le montant mensuel TTC après remise, la date de fin de la remise et le tarif qui suivra ? Je souhaite connaître le coût total des 12 prochains mois, sans changement de contrat.'
        : quoteRequest(bill, c);
    return _notice(
      discount ? 'Vérifie ta remise' : bill.category == 'eau' ? 'Fais vérifier ton relevé' : 'Demande un tarif plus bas',
      discount
          ? 'Je ne peux pas confirmer le prix sur 12 mois avec cette remise. Envoie ce message à ton opérateur.'
          : '${_comparisonLimit()} Envoie ce message à ton service client.',
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText(request, style: const TextStyle(fontSize: 14, height: 1.45)),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Copier le message',
            icon: AppIcons.document,
            onTap: () async {
              try {
                await Clipboard.setData(ClipboardData(text: request));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message copié. Colle-le dans ton espace client.')));
                }
              } catch (_) {
                if (context.mounted) showError(context, 'Sélectionne le texte pour le copier manuellement.');
              }
            },
          ),
        ],
      ),
    );
  }

  String _comparisonLimit() {
    if (comparison.reason == 'insufficient_bill_data') {
      if (bill.category == 'electricite') {
        if ((bill.powerKva ?? 0) <= 0) return 'Il manque la puissance souscrite en kVA pour comparer les tarifs.';
        if (bill.tariffLabel == null) return 'L’option tarifaire ne permet pas de confirmer un tarif équivalent.';
        if ((bill.kwh ?? 0) <= 0) return 'Il manque la consommation facturée en kWh.';
        if (bill.tariffOption == 'heures_creuses' && (bill.peakKwh == null || bill.offpeakKwh == null)) {
          return 'Il manque le détail des kWh en heures pleines et en heures creuses.';
        }
        return 'Il faut un montant TTC et une période d’au moins 28 jours pour estimer le coût annuel.';
      }
      if (bill.category == 'telecom_mobile' || bill.category == 'telecom_internet') {
        if ((bill.monthly ?? 0) <= 0) return 'Le tarif mensuel hors frais ponctuels n’est pas confirmé.';
        if (bill.category == 'telecom_internet') return 'La technologie de ta box reste à confirmer pour comparer à service égal.';
      }
    }
    return 'Aucune économie vérifiable pour le moment.';
  }

  Widget _notice(String title, String subtitle, {Widget? action}) => LiquidGlass(
    radius: 28,
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5)),
        const SizedBox(height: 8),
        Text(subtitle, style: const TextStyle(color: AppColors.muted, height: 1.45)),
        if (action != null) ...[const SizedBox(height: 16), action],
      ],
    ),
  );

  Widget _offer(BuildContext context, Offer offer) {
    final gain = comparison.bestSavings;
    final energy = bill.category == 'electricite';
    final consumption = bill.kwh == null ? 'ta consommation' : '${quantity(bill.kwh!)} kWh';
    final box = bill.category == 'telecom_internet';
    return LiquidGlass(
      radius: 28,
      tint: AppColors.green.withValues(alpha: .1),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(children: [
            Expanded(child: Text('Économie estimée sur 12 mois',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.muted))),
            Mascot(mood: MascotMood.celebrate, size: 56),
          ]),
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: CountUp(
                value: gain,
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 720),
                format: (v) => euros(v),
                style: const TextStyle(fontSize: 43, fontWeight: FontWeight.w800,
                    letterSpacing: -1.7, height: 1.15, color: AppColors.greenLight),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text('Soit ${euros(gain / 12)} de moins par mois en moyenne.'),
          const SizedBox(height: 18),
          Text(offer.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          if (offer.label != null) Text(offer.label!, style: const TextStyle(color: AppColors.muted, height: 1.4)),
          const SizedBox(height: 16),
          _cost('Contrat actuel sur 12 mois', comparison.annualUser!),
          if (!energy)
            Text('Tarif retenu · ${euros(comparison.annualUser! / 12)} × 12 mois',
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 6),
          _cost('Avec ${offer.name} sur 12 mois', offer.annualPrice!),
          const SizedBox(height: 12),
          Text(
            energy
                ? 'Estimation à puissance et option identiques, à partir de $consumption sur la période facturée. La projection sur 12 mois ne corrige pas les variations saisonnières.'
                : box
                    ? 'Promotions et frais connus inclus. Vérifie le débit, l’éligibilité et les frais de départ avant de souscrire.'
                    : 'À volume de données au moins égal. Vérifie ton éligibilité, la couverture et les frais de SIM et de départ avant de souscrire.',
            style: const TextStyle(color: AppColors.muted, height: 1.4, fontSize: 13),
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: energy ? 'Vérifier le devis' : 'Vérifier cette offre',
            icon: AppIcons.outward, onTap: () => openLink(context, offer.url!),
          ),
          const SizedBox(height: 10),
          Text(
            'Prix relevé le ${frDate(offer.checkedAt)}. Frais non renseignés exclus.'
            '${offer.partner ? ' Lien partenaire. MyFakt peut percevoir une commission sans influencer le choix.' : ''}',
            textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _cost(String label, double cost) => Row(
    children: [
      Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
      const SizedBox(width: 8),
      Flexible(child: Text(euros(cost), textAlign: TextAlign.end,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
    ],
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final rows = <(AppIconData, String, String, String)>[
      if (bill.total != null) (AppIcons.receipt, 'Total TTC', billMoney(bill, bill.total!), 'amount_ttc'),
      if ((bill.creditDue ?? 0) > 0) (AppIcons.receipt, 'Crédit en ta faveur', billMoney(bill, bill.creditDue!), 'credit_due'),
      if (bill.kwh != null) (AppIcons.stats, 'Consommation', '${quantity(bill.kwh!)} kWh', 'energy_kwh'),
      if (bill.peakKwh != null) (AppIcons.sun, 'Heures pleines', '${quantity(bill.peakKwh!)} kWh', 'energy_hp_kwh'),
      if (bill.offpeakKwh != null) (AppIcons.clock, 'Heures creuses', '${quantity(bill.offpeakKwh!)} kWh', 'energy_hc_kwh'),
      if (bill.powerKva != null) (AppIcons.tag, 'Puissance', '${quantity(bill.powerKva!)} kVA', 'power_kva'),
      if (bill.tariffLabel != null) (AppIcons.tag, 'Option tarifaire', bill.tariffLabel!, 'option_type'),
      if (bill.monthly != null && (bill.scan?.hasConflict == true || bill.total == null || (bill.total! - bill.monthly!).abs() >= .01))
        (AppIcons.calendar, 'Abonnement lu', billMoney(bill, bill.monthly!), 'subscription_monthly'),
      if (bill.planName != null && bill.planName!.trim().isNotEmpty) (AppIcons.tag, 'Offre', bill.planName!, 'plan_name'),
      if (bill.period != null) (AppIcons.calendar, 'Période', bill.period!,
          bill.periodStart != null && bill.periodEnd != null ? 'period' : 'issue_date'),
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rows[i].$2, style: const TextStyle(color: AppColors.muted)),
                        if (bill.scan?.source(rows[i].$4) case final source?)
                          Text(source, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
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
            const Text('La comparaison conserve au moins ce volume de données.',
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
          const Text('Compte toutes les personnes couvertes par ce contrat.',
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

/// Propose les alertes sur les appareils pris en charge.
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
    final premium = await BillService.instance.usage().then((u) => u.isPremium).catchError((_) => false);
    final canAsk = await NotificationService.canAsk();
    return (premium, canAsk);
  }();
  bool? _done;
  bool _busy = false;

  Future<void> _enable() async {
    setState(() => _busy = true);
    final ok = await NotificationService.enable();
    Analytics.log('alerts_enabled', {'ok': ok});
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
        // Pas de promesse Android sans le canal FCM configuré.
        if (!canAsk && (premium || NotificationService.android)) return const SizedBox.shrink();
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
