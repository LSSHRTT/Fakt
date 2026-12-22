import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../services/bill_service.dart' show ProblemKind, ScanUsage;
import '../services/billing_service.dart';
import '../services/store_platform.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/liquid_glass.dart';
import '../ui/mascot.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import '../services/analytics.dart';

/// Pourquoi le paywall s'ouvre : l'accroche s'adapte, sans jamais inventer.
enum PaywallReason {
  /// Les analyses gratuites du mois sont épuisées.
  quota,

  /// Ouvert par l'utilisateur (accueil, compte).
  browse,
}

/// Ouvre le paywall. Renvoie vrai si l'abonnement a été validé.
Future<bool> showPaywall(
  BuildContext context, {
  PaywallReason reason = PaywallReason.browse,
  double savingsFound = 0,
  int? freeLimit,
  DateTime? resetsOn,
}) async {
  final ok = await Navigator.of(context).push<bool>(
    smoothRoute<bool>(
      PaywallScreen(reason: reason, savingsFound: savingsFound, freeLimit: freeLimit, resetsOn: resetsOn),
      fullscreenDialog: true,
    ),
  );
  return ok ?? false;
}

/// MyFakt Premium, « le gardien de tes factures » : surveillance quotidienne des prix,
/// alertes (offre moins chère, hausse, fin d'engagement) et quota mensuel.
/// Prix lus dans l'App Store.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({
    super.key,
    this.reason = PaywallReason.browse,
    this.savingsFound = 0,
    this.freeLimit,
    this.resetsOn,
    this.loadOffers,
    this.purchase,
    this.restore,
  });

  final PaywallReason reason;

  /// Économies déjà trouvées (€/an), pour une accroche honnête.
  final double savingsFound;
  final int? freeLimit;

  /// Date de retour des analyses gratuites (dite clairement, règle de cohérence).
  final DateTime? resetsOn;

  /// Injectables pour les tests ; par défaut, l'App Store.
  final Future<List<PremiumOffer>> Function()? loadOffers;
  final Future<PurchaseOutcome> Function(PremiumOffer offer)? purchase;
  final Future<PurchaseOutcome> Function()? restore;

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  late Future<List<PremiumOffer>> _offers = _load();

  @override
  void initState() {
    super.initState();
    Analytics.log('paywall_viewed');
  }
  String? _selected;
  bool _buying = false;
  bool _restoring = false;
  bool _done = false;

  Future<List<PremiumOffer>> _load() {
    final f = (widget.loadOffers ?? BillingService.instance.loadOffers)();
    f.then((offers) {
      if (!mounted || _selected != null) return;
      final yearly = offers.where((o) => o.yearly);
      setState(() => _selected = (yearly.isNotEmpty ? yearly.first : offers.first).id);
    }).catchError((_) {});
    return f;
  }

  Future<void> _buy(PremiumOffer offer) async {
    HapticFeedback.mediumImpact();
    _currentOffer = offer;
    Analytics.log('purchase_started', {'yearly': offer.yearly});
    setState(() => _buying = true);
    final outcome = await (widget.purchase ?? BillingService.instance.buy)(offer);
    if (!mounted) return;
    setState(() => _buying = false);
    _handle(outcome);
  }

  Future<void> _restore() async {
    HapticFeedback.selectionClick();
    setState(() => _restoring = true);
    final outcome = await (widget.restore ?? BillingService.instance.restore)();
    if (!mounted) return;
    setState(() => _restoring = false);
    _handle(outcome);
  }

  void _handle(PurchaseOutcome outcome) {
    Analytics.log('purchase_result', {'result': outcome.result.name});
    switch (outcome.result) {
      case PurchaseResult.success:
        HapticFeedback.heavyImpact();
        setState(() => _done = true);
      case PurchaseResult.cancelled:
        break;
      case PurchaseResult.failed:
        HapticFeedback.heavyImpact();
        _problem(ProblemKind.payment, retryLabel: 'Réessayer', message: 'Aucun montant n’a été débité.', onRetry: () {
          final offer = _currentOffer;
          if (offer != null) _buy(offer);
        });
      case PurchaseResult.unverified:
        HapticFeedback.mediumImpact();
        _problem(ProblemKind.paymentPending, retryLabel: 'Restaurer', onRetry: _restore);
      case PurchaseResult.nothingToRestore:
        _toast('Aucun abonnement à restaurer sur ce ${StorePlatform.current.accountName}.');
    }
  }

  PremiumOffer? _currentOffer;

  /// Le pire moment (un paiement qui échoue) : ce qu'il faut vérifier, une
  /// action pour réessayer et le support à portée de main.
  Future<void> _problem(ProblemKind kind, {required String retryLabel, required VoidCallback onRetry, String? message}) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .55),
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LiquidGlass(
            radius: 32,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: SingleChildScrollView(
              child: ProblemView(
                kind: kind,
                compact: true,
                message: message,
                retryLabel: retryLabel,
                onRetry: () {
                  Navigator.of(sheet).pop();
                  onRetry();
                },
                onBack: () => Navigator.of(sheet).pop(),
                backLabel: 'Fermer',
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Text(text, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        intensity: .9,
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOutCubic,
            child: _done ? _Welcome(onClose: () => Navigator.of(context).pop(true)) : _offerView(),
          ),
        ),
      ),
    );
  }

  Widget _offerView() {
    return FutureBuilder<List<PremiumOffer>>(
      future: _offers,
      builder: (context, snap) {
        final offers = snap.data;
        final selected = offers?.where((o) => o.id == _selected).firstOrNull;
        final compact = MediaQuery.sizeOf(context).height < 740;
        return Column(
          children: [
            _TopBar(
              restoring: _restoring,
              onRestore: _restoring || _buying ? null : _restore,
              onClose: () => Navigator.of(context).pop(false),
            ),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                children: [
                  // Ce qu'on achète d'abord (les avantages), puis les formules, juste au-dessus du bouton.
                  Reveal(child: Center(child: Mascot(mood: MascotMood.celebrate, size: compact ? 56 : 84))),
                  Reveal(index: 1, child: _Headline(reason: widget.reason, savings: widget.savingsFound, freeLimit: widget.freeLimit, resetsOn: widget.resetsOn)),
                  SizedBox(height: compact ? 14 : 18),
                  const Reveal(index: 2, child: _Benefits()),
                  SizedBox(height: compact ? 14 : 18),
                  if (snap.hasError)
                    _Unavailable(onRetry: () => setState(() => _offers = _load()))
                  else if (offers == null)
                    const Column(children: [
                      Skeleton(height: 92, radius: 24),
                      SizedBox(height: 12),
                      Skeleton(height: 76, radius: 24),
                    ])
                  else
                    for (var i = 0; i < offers.length; i++) ...[
                      Reveal(
                        index: 3 + i,
                        child: _PlanCard(
                          offer: offers[i],
                          selected: offers[i].id == _selected,
                          saving: _savingPercent(offers),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selected = offers[i].id);
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  const SizedBox(height: 14),
                  _Legal(trial: selected?.trialDays != null),
                ],
              ),
            ),
            if (selected != null)
              _CheckoutBar(offer: selected, busy: _buying, onBuy: _buying || _restoring ? null : () => _buy(selected)),
          ],
        );
      },
    );
  }

  /// Économie réelle de l'annuel par rapport à 12 mensualités (« −30 % »).
  int? _savingPercent(List<PremiumOffer> offers) {
    final y = offers.where((o) => o.yearly).firstOrNull;
    final m = offers.where((o) => !o.yearly).firstOrNull;
    if (y == null || m == null || m.rawPrice <= 0) return null;
    final p = ((1 - y.rawPrice / (m.rawPrice * 12)) * 100).floor();
    return p >= 5 ? p : null;
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onRestore, required this.onClose, required this.restoring});

  final VoidCallback? onRestore;
  final VoidCallback onClose;
  final bool restoring;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 14, 0),
      child: Row(
        children: [
          TextButton(
            onPressed: onRestore,
            style: TextButton.styleFrom(foregroundColor: AppColors.muted, minimumSize: const Size(44, 44)),
            child: Text(restoring ? 'Restauration…' : 'Restaurer',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const Spacer(),
          GlassIconButton(icon: AppIcons.close, tooltip: 'Fermer', onTap: onClose),
        ],
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.reason, required this.savings, this.freeLimit, this.resetsOn});

  final PaywallReason reason;
  final double savings;
  final int? freeLimit;
  final DateTime? resetsOn;

  @override
  Widget build(BuildContext context) {
    final found = savings >= 1;
    final euros = '${savings.round()} €';
    final back = resetsOn != null ? ' Elles reviennent ${firstOfMonthLabel(resetsOn!)}.' : '';
    final highlight = found
        ? 'Tu as déjà repéré $euros d’économies par an.'
        : StorePlatform.current.isAndroid
        ? 'Regroupe les factures de ton foyer dans MyFakt.'
        : 'Tu scannes une fois, MyFakt surveille tes factures toute l’année.';
    final sub = switch (reason) {
      PaywallReason.quota =>
        'Tes ${freeLimit ?? ScanUsage.freeScansPerMonth} analyses du mois sont utilisées.$back $highlight',
      PaywallReason.browse => highlight,
    };
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (r) => AppGradients.primary.createShader(r),
          child: const Text(
            'Le gardien de tes factures',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1.4, height: 1.05, color: Colors.white),
          ),
        ),
        const SizedBox(height: 10),
        Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.45, fontSize: 15)),
      ],
    );
  }
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  static List<(AppIconData, String, String)> get _items => !StorePlatform.current.isAndroid ? const [
    (AppIcons.bell, 'Alerte offre moins chère', 'Prix relevés chaque jour.'),
    (AppIcons.stats, 'Hausses de prix repérées', 'Dès la facture suivante.'),
    (AppIcons.calendar, 'Rappel avant chaque échéance', '30 jours avant la fin d’engagement.'),
    (AppIcons.scan, 'Jusqu’à ${ScanUsage.premiumScansPerMonth} analyses par mois', 'Pour toi et ton foyer.'),
  ] : [
    (AppIcons.scan, 'Jusqu’à ${ScanUsage.premiumScansPerMonth} analyses par mois', 'Pour toi et ton foyer.'),
    (AppIcons.energy, 'Toutes tes factures', 'Électricité, gaz, box, mobile, assurances.'),
    (AppIcons.shield, 'Sans engagement', StorePlatform.current.cancelHint),
  ];

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white.withValues(alpha: .08),
                    border: Border.all(color: Colors.white.withValues(alpha: .12)),
                  ),
                  alignment: Alignment.center,
                  child: AppIcon(_items[i].$1, size: 19, color: AppColors.text),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_items[i].$2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      const SizedBox(height: 1),
                      Text(_items[i].$3, style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.3)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.offer, required this.selected, required this.onTap, this.saving});

  final PremiumOffer offer;
  final bool selected;
  final VoidCallback onTap;
  final int? saving;

  @override
  Widget build(BuildContext context) {
    final badge = offer.yearly && saving != null ? 'Meilleure offre · −$saving %' : null;
    return Semantics(
      selected: selected,
      button: true,
      label: offer.yearly ? 'Annuel, ${offer.price} par an' : 'Mensuel, ${offer.price} par mois',
      child: Pressable(
        onTap: onTap,
        scale: .98,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: selected ? AppColors.green : Colors.transparent,
              width: 2,
            ),
            boxShadow: selected
                ? [BoxShadow(color: AppColors.green.withValues(alpha: .28), blurRadius: 24, spreadRadius: -4)]
                : null,
          ),
          child: LiquidGlass(
            radius: 23,
            shadow: false,
            tint: selected ? AppColors.green.withValues(alpha: .16) : null,
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
            child: Row(
              children: [
                _Radio(on: selected),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badge != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(badge,
                              style: const TextStyle(
                                  color: AppColors.background, fontWeight: FontWeight.w800, fontSize: 11.5)),
                        ),
                        const SizedBox(height: 7),
                      ],
                      Text(offer.yearly ? 'Annuel' : 'Mensuel',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: offer.price, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                        TextSpan(
                            text: '/${offer.period}',
                            style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13)),
                      ]),
                    ),
                    if (offer.yearly) ...[
                      const SizedBox(height: 2),
                      Text('soit ${offer.perMonth}/mois',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: on ? AppGradients.primary : null,
        border: Border.all(color: on ? Colors.transparent : Colors.white.withValues(alpha: .3), width: 1.6),
      ),
      alignment: Alignment.center,
      child: on ? const AppIcon(AppIcons.check, size: 15, color: AppColors.background, strokeWidth: 2.6) : null,
    );
  }
}

/// Bouton d'achat toujours visible, avec le prix et la période juste dessous.
class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.offer, required this.busy, required this.onBuy});

  final PremiumOffer offer;
  final bool busy;
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) {
    final trial = offer.trialDays;
    final terms = trial != null
        // L'essai est déjà annoncé sur le bouton : ici, seulement ce qui suit.
        ? 'Puis ${offer.price}/${offer.period}. Sans engagement.'
        : '${offer.price}/${offer.period}, renouvelé automatiquement. Sans engagement.';
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GradientButton(
            label: trial != null ? 'Essayer $trial jours gratuits' : 'Passer à Premium',
            busy: busy,
            onTap: onBuy,
          ),
          const SizedBox(height: 9),
          Text(terms,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Legal extends StatelessWidget {
  const _Legal({required this.trial});

  /// Une offre d'essai est proposée : on précise quand le paiement tombe.
  final bool trial;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.45);
    return Column(
      children: [
        Text(
          StorePlatform.current.legal(trial: trial),
          textAlign: TextAlign.center,
          style: small,
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            _LegalLink(label: 'Conditions d’utilisation', url: AppConfig.cguUrl),
            _LegalLink(label: 'Confidentialité', url: AppConfig.privacyUrl),
          ],
        ),
      ],
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => openLink(context, url),
      style: TextButton.styleFrom(foregroundColor: AppColors.text, minimumSize: const Size(44, 40)),
      child: Text(label,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          const AppIcon(AppIcons.cloudOff, size: 26, color: AppColors.muted),
          const SizedBox(height: 8),
          const Text('Offres indisponibles', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            '${_capitalize(StorePlatform.current.storeName)} ne répond pas pour le moment. Vérifie ta connexion, puis réessaie.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(onPressed: onRetry, child: const Text('Réessayer')),
              TextButton(
                onPressed: () => openLink(context, AppConfig.supportUrl),
                child: const Text('Contacter le support'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Après l'achat : Fakto saute de joie, confettis.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: IgnorePointer(child: ConfettiBurst())),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Mascot(mood: MascotMood.celebrate, size: 130),
                const SizedBox(height: 10),
                const Text('Bienvenue dans Premium',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1.1)),
                const SizedBox(height: 10),
                const Text(
                  'Tu peux faire jusqu’à ${ScanUsage.premiumScansPerMonth} analyses par mois, en comptant celles déjà faites ce mois-ci.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, height: 1.45, fontSize: 15),
                ),
                const SizedBox(height: 26),
                GradientButton(label: 'C’est parti', onTap: onClose),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// « l’App Store » → « L’App Store » (début de phrase).
String _capitalize(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
