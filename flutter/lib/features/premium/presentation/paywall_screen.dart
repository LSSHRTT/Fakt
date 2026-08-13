import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/visual_signature.dart';

/// Écran Premium (paywall) — orienté conversion, mais honnête : l'accroche
/// d'aversion à la perte n'utilise que les **vraies** économies déjà repérées
/// (`savingsFound`). Piloté par `onSubscribe` -> testable sans store.
/// `embedded` : true quand affiché comme onglet (pas de flèche retour).
class PaywallScreen extends StatefulWidget {
  final Future<void> Function(String plan)? onSubscribe;
  final Future<void> Function()? onRestore;
  final bool embedded;
  final int? savingsFound;
  const PaywallScreen({
    super.key,
    this.onSubscribe,
    this.onRestore,
    this.embedded = false,
    this.savingsFound,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen>
    with SingleTickerProviderStateMixin {
  String _plan = 'year';
  bool _busy = false;

  /// Révélation d'entrée du paywall : fondu + translation, bornée,
  /// transform/opacity uniquement, coupée si reduceMotion.
  late final AnimationController _reveal;

  /// Stages de révélation — créés une seule fois (pas de CurvedAnimation
  /// jetable à chaque build) et disposés avec l'état.
  late final CurvedAnimation _heroStage;
  late final CurvedAnimation _compareStage;
  late final CurvedAnimation _planStage;
  late final CurvedAnimation _roiStage;
  late final CurvedAnimation _ctaStage;
  late final CurvedAnimation _trustStage;
  late final CurvedAnimation _ribbonStage;

  @override
  void initState() {
    super.initState();
    _reveal = AnimationController(vsync: this, duration: AppMotion.entrance);
    _heroStage = _stage(0, .45);
    _compareStage = _stage(.08, .55);
    _planStage = _stage(.16, .65);
    _roiStage = _stage(.24, .72);
    _ctaStage = _stage(.3, .8);
    _trustStage = _stage(.38, .9);
    _ribbonStage = _stage(.45, .9);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _reveal.value = 1;
    } else {
      _reveal.forward();
    }
  }

  @override
  void dispose() {
    _heroStage.dispose();
    _compareStage.dispose();
    _planStage.dispose();
    _roiStage.dispose();
    _ctaStage.dispose();
    _trustStage.dispose();
    _ribbonStage.dispose();
    _reveal.dispose();
    super.dispose();
  }

  CurvedAnimation _stage(double start, double end) => CurvedAnimation(
        parent: _reveal,
        curve: Interval(start, end, curve: AppMotion.enter),
      );

  Widget _rise(Animation<double> anim, Widget child) => RepaintBoundary(
        child: FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, .04),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
      );

  Future<void> _subscribe() async {
    if (widget.onSubscribe == null) return;
    setState(() => _busy = true);
    try {
      await widget.onSubscribe!(_plan);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savings = widget.savingsFound;
    final hasSavings = savings != null && savings > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MyFakt Premium'),
        automaticallyImplyLeading: !widget.embedded,
      ),
      body: FaktBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _rise(_heroStage, _hero(context, hasSavings, savings)),
                    const SizedBox(height: 24),
                    _rise(
                      _compareStage,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const FaktSectionHeader(
                            eyebrow: 'Tout comprendre',
                            title:
                                'Gratuit pour commencer. Premium pour tout automatiser.',
                          ),
                          const SizedBox(height: 12),
                          FaktCard(child: _comparison(context)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _rise(
                      _planStage,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const FaktSectionHeader(
                            eyebrow: 'Ton abonnement',
                            title: 'Choisis ton rythme',
                            subtitle:
                                '7 jours offerts, puis annulation possible à tout moment.',
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final stacked =
                                  constraints.maxWidth < 350 ||
                                  MediaQuery.textScalerOf(context).scale(1) >
                                      1.15;
                              final month = _planCard(
                                context,
                                'month',
                                '4,99 €',
                                'par mois',
                                'sans engagement',
                                null,
                              );
                              final year = _planCard(
                                context,
                                'year',
                                '1,66 €',
                                'par mois',
                                'soit 19,99 € / an',
                                'MEILLEURE OFFRE',
                              );
                              if (stacked) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    month,
                                    const SizedBox(height: 14),
                                    year,
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: month),
                                  const SizedBox(width: 10),
                                  Expanded(child: year),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    if (hasSavings) ...[
                      const SizedBox(height: 16),
                      _rise(_roiStage, _roi(context, savings)),
                    ],
                    const SizedBox(height: 20),
                    _rise(
                      _ctaStage,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FaktButton(
                            onPressed: _subscribe,
                            loading: _busy,
                            icon: Icons.auto_awesome_rounded,
                            label: 'Essai gratuit de 7 jours',
                            tone: FaktButtonTone.premium,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _plan == 'year'
                                ? 'Puis 19,99 €/an. Annulable en 1 clic, à tout moment.'
                                : 'Puis 4,99 €/mois. Annulable en 1 clic, à tout moment.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _rise(_trustStage, _trust()),
                    if (widget.onRestore != null) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: _busy ? null : () => widget.onRestore!(),
                        child: const Text('Restaurer mes achats'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, bool hasSavings, int? savings) {
    final title = hasSavings
        ? 'Protège les $savings € déjà repérés'
        : 'Ton budget passe en pilote automatique';
    final subtitle = hasSavings
        ? 'MyFakt a trouvé ce potentiel réel. Premium surveille ensuite chaque contrat pour t’aider à le conserver.'
        : 'Scans, alertes, historique et décisions réunis dans un seul système de vigilance.';

    return FaktPageHero(
      eyebrow: 'MyFakt Premium',
      title: title,
      subtitle: subtitle,
      icon: Icons.auto_awesome_rounded,
      tone: FaktSceneTone.premium,
      showVisual: false,
      trailing: const FaktGlyphBadge(
        size: 72,
        icon: Icons.workspace_premium_rounded,
      ),
      footer: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          const FaktPill(
            label: '7 jours offerts',
            icon: Icons.bolt_rounded,
            color: AppColors.premium,
          ),
          const FaktPill(
            label: 'Annulation libre',
            icon: Icons.check_circle_outline_rounded,
            color: AppColors.accent,
          ),
          if (hasSavings)
            const FaktPill(
              label: 'Potentiel vérifié',
              icon: Icons.verified_outlined,
              color: AppColors.accent2,
            ),
        ],
      ),
    );
  }

  Widget _comparison(BuildContext context) {
    final theme = context.faktTheme;
    Widget row(String label, Widget free, Widget prem, {bool last = false}) =>
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: theme.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: theme.muted, fontSize: 12.5),
                ),
              ),
              SizedBox(width: 64, child: Center(child: free)),
              SizedBox(width: 64, child: Center(child: prem)),
            ],
          ),
        );
    final yes = Icon(Icons.check_rounded, color: theme.premium, size: 17);
    final no = Icon(
      Icons.close,
      color: theme.muted.withValues(alpha: .5),
      size: 16,
    );
    Widget t(String s, {bool premium = false}) => Text(
      s,
      style: TextStyle(
        color: premium ? theme.text : theme.muted,
        fontSize: 12.5,
        fontWeight: premium ? FontWeight.w700 : FontWeight.w500,
      ),
    );

    return Stack(
      children: [
        // Bande or verticale : met en valeur la colonne Premium du comparatif.
        Positioned.fill(
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.premium.withValues(alpha: .1),
                    theme.premium.withValues(alpha: .03),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: theme.premium.withValues(alpha: .18),
                ),
              ),
            ),
          ),
        ),
        Column(
          children: [
            Row(
              children: [
                const Expanded(child: SizedBox()),
                const SizedBox(
                  width: 64,
                  child: Center(
                    child: Text(
                      'Gratuit',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: Center(
                    child: Text(
                      'Premium',
                      style: TextStyle(
                        color: theme.premium,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            row('Scan & analyse', t('3 / mois'), t('illimité', premium: true)),
            row(
              'Lettres de résiliation',
              t('1 / mois'),
              t('illimité', premium: true),
            ),
            row('Alertes hausse de prix', no, yes),
            row('Surveillance 24/7', no, yes),
            row('Suivi des dépenses', no, yes, last: true),
          ],
        ),
      ],
    );
  }

  Widget _roi(BuildContext context, int savings) {
    final theme = context.faktTheme;
    return Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          theme.primary.withValues(alpha: .16),
          theme.primary.withValues(alpha: .04),
        ],
      ),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: theme.primary.withValues(alpha: .35)),
      boxShadow: [
        BoxShadow(
          color: theme.primary.withValues(alpha: .16),
          blurRadius: 18,
          spreadRadius: -6,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      children: [
        Icon(Icons.verified_outlined, color: theme.primary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                color: theme.text,
                fontSize: 12.5,
                height: 1.45,
              ),
              children: [
                const TextSpan(text: 'Premium se rembourse '),
                TextSpan(
                  text: 'dès ta 1ʳᵉ résiliation',
                  style: TextStyle(
                    color: theme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text:
                      ' : 19,99 €/an contre $savings € d\'économies trouvées.',
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  }

  Widget _trust() {
    final theme = context.faktTheme;
    Widget item(IconData i, String s) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(i, color: theme.primary, size: 13),
        const SizedBox(width: 4),
        Text(s, style: TextStyle(color: theme.muted, fontSize: 10.5)),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 13,
      runSpacing: 6,
      children: [
        item(Icons.lock_outline, 'Paiement sécurisé'),
        item(Icons.notifications_outlined, 'Rappel avant la fin'),
        item(Icons.block, 'Sans engagement'),
      ],
    );
  }

  Widget _planCard(
    BuildContext context,
    String id,
    String price,
    String per,
    String billed,
    String? ribbon,
  ) {
    final theme = context.faktTheme;
    final active = _plan == id;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Pressable(
      onTap: () => setState(() => _plan = id),
      scale: 0.97,
      child: AnimatedContainer(
        duration: reduceMotion ? Duration.zero : AppMotion.standard,
        curve: AppMotion.enter,
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 13),
        decoration: BoxDecoration(
          gradient: active
              ? LinearGradient(
                  colors: [
                    theme.premium.withValues(alpha: .18),
                    theme.premium.withValues(alpha: .04),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: active ? null : theme.surfaceLow,
          border: Border.all(
            color: active ? theme.premium : theme.border,
            width: active ? 1.6 : 1,
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: active
              ? AppShadows.glow(theme.premium, strength: .22)
              : const [],
        ),
        child: AnimatedScale(
          scale: active ? 1.02 : 1,
          duration: reduceMotion ? Duration.zero : AppMotion.standard,
          curve: AppMotion.enter,
          child: Column(
            children: [
              Visibility(
                visible: ribbon != null,
                maintainAnimation: true,
                maintainSize: true,
                maintainState: true,
                child: ScaleTransition(
                  scale: _ribbonStage,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.premium,
                          theme.premium.withValues(alpha: .78),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: theme.premium.withValues(alpha: .35),
                          blurRadius: 12,
                          spreadRadius: -3,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      ribbon ?? 'MEILLEURE OFFRE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.onPremium,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .7,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                price,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 23,
                  height: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(per, style: TextStyle(color: theme.muted, fontSize: 11)),
              const SizedBox(height: 5),
              Text(
                billed,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active ? theme.textSoft : theme.muted,
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
