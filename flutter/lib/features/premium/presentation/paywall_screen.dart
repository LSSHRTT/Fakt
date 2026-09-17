import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/pressable.dart';

/// Écran Premium (paywall v10 — refonte « data-first »).
///
/// Orienté conversion et honnêteté : l'accroche d'aversion à la perte
/// n'utilise que les **vraies** économies déjà repérées (`savingsFound`).
/// Piloté par `onSubscribe` → testable sans store.
///
/// Identité visuelle fintech utilitaire (bleu acier / slate), cohérente avec
/// le reste de l'app. Les containers structurés organisent les sections
/// clés (comparatif, plans) sans surcharge décorative.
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

  late final AnimationController _reveal;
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

    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _rise(_heroStage, _HeroSection(hasSavings: hasSavings, savings: savings)),
                const SizedBox(height: 24),
                _rise(
                  _compareStage,
                  const _ComparisonSection(),
                ),
                const SizedBox(height: 24),
                _rise(
                  _planStage,
                  _PlanSelectionSection(
                    selectedPlan: _plan,
                    onPlanSelected: (id) => setState(() => _plan = id),
                    ribbonAnimation: _ribbonStage,
                  ),
                ),
                if (hasSavings) ...[
                  const SizedBox(height: 16),
                  _rise(_roiStage, _RoiSection(savings: savings)),
                ],
                const SizedBox(height: 20),
                _rise(
                  _ctaStage,
                  _CtaSection(
                    plan: _plan,
                    busy: _busy,
                    onSubscribe: _subscribe,
                  ),
                ),
                const SizedBox(height: 14),
                _rise(_trustStage, const _TrustBadges()),
                if (widget.onRestore != null) ...[
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton(
                      onPressed: _busy ? null : () => widget.onRestore!(),
                      child: const Text('Restaurer mes achats'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.embedded) {
      return Column(
        children: [
          const SafeArea(
            top: true,
            bottom: false,
            child: SizedBox.shrink(),
          ),
          Expanded(child: body),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('MyFakt Premium')),
      body: body,
    );
  }
}

// ---------------------------------------------------------------------------
// Sections décomposées pour lisibilité et testabilité
// ---------------------------------------------------------------------------

class _HeroSection extends StatelessWidget {
  final bool hasSavings;
  final int? savings;

  const _HeroSection({required this.hasSavings, required this.savings});

  @override
  Widget build(BuildContext context) {
    final title = hasSavings
        ? 'Protège les $savings € déjà repérés'
        : 'Ton budget passe en pilote automatique';
    final subtitle = hasSavings
        ? 'MyFakt a trouvé ce potentiel réel. Premium surveille ensuite chaque contrat pour t’aider à le conserver.'
        : 'Scans, alertes, historique et décisions réunis dans un seul système de vigilance.';

    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'MyFakt Premium',
          style: TextStyle(
            color: theme.premium,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: .7,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: TextStyle(
            color: theme.text,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(
            color: theme.muted,
            fontSize: 13,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: theme.premium.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Icon(
            Icons.workspace_premium_rounded,
            color: theme.premium,
            size: 30,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              label: const Text('7 jours offerts'),
              avatar: const Icon(Icons.bolt_rounded, size: 14),
              backgroundColor: AppColors.premium,
            ),
            Chip(
              label: const Text('Annulation libre'),
              avatar: const Icon(Icons.check_circle_outline_rounded, size: 14),
              backgroundColor: AppColors.accent,
            ),
            if (hasSavings)
              Chip(
                label: const Text('Potentiel vérifié'),
                avatar: const Icon(Icons.verified_outlined, size: 14),
                backgroundColor: AppColors.success,
              ),
          ],
        ),
      ],
    );
  }
}

class _ComparisonSection extends StatelessWidget {
  const _ComparisonSection();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(
          eyebrow: 'Tout comprendre',
          title: 'Gratuit pour commencer. Premium pour tout automatiser.',
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: theme.surfaceLow.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: const _ComparisonTable(),
          ),
        ),
      ],
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final yes = Icon(Icons.check_rounded, color: theme.premium, size: 17);
    final no = Icon(
      Icons.close,
      color: theme.muted.withValues(alpha: .45),
      size: 16,
    );

    Widget label(String s, {bool premium = false}) => Text(
          s,
          style: TextStyle(
            color: premium ? theme.text : theme.muted,
            fontSize: 12.5,
            fontWeight: premium ? FontWeight.w700 : FontWeight.w500,
          ),
        );

    Widget row(String text, Widget free, Widget prem, {bool last = false}) =>
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: theme.border.withValues(alpha: .5))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(color: theme.textSoft, fontSize: 12.5),
                ),
              ),
              SizedBox(width: 64, child: Center(child: free)),
              SizedBox(width: 64, child: Center(child: prem)),
            ],
          ),
        );

    return Stack(
      children: [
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
                    theme.premium.withValues(alpha: .08),
                    theme.premium.withValues(alpha: .02),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
          ),
        ),
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  const Expanded(child: SizedBox()),
                  SizedBox(
                    width: 64,
                    child: Center(
                      child: Text(
                        'Gratuit',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                          color: theme.muted,
                          letterSpacing: .4,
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
                          fontSize: 11,
                          letterSpacing: .4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            row('Scan & analyse', label('3 / mois'), label('illimité', premium: true)),
            row('Lettres de résiliation', label('1 / mois'), label('illimité', premium: true)),
            row('Alertes hausse de prix', no, yes),
            row('Surveillance 24/7', no, yes),
            row('Suivi des dépenses', no, yes, last: true),
          ],
        ),
      ],
    );
  }
}

class _PlanSelectionSection extends StatelessWidget {
  final String selectedPlan;
  final ValueChanged<String> onPlanSelected;
  final Animation<double> ribbonAnimation;

  const _PlanSelectionSection({
    required this.selectedPlan,
    required this.onPlanSelected,
    required this.ribbonAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(
          eyebrow: 'Ton abonnement',
          title: 'Choisis ton rythme',
          subtitle: '7 jours offerts, puis annulation possible à tout moment.',
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth < 340 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.15;
            final month = _PlanCard(
              id: 'month',
              price: '4,99 €',
              per: 'par mois',
              billed: 'sans engagement',
              ribbon: null,
              isSelected: selectedPlan == 'month',
              onTap: () => onPlanSelected('month'),
              ribbonAnimation: ribbonAnimation,
            );
            final year = _PlanCard(
              id: 'year',
              price: '1,66 €',
              per: 'par mois',
              billed: 'soit 19,99 € / an',
              ribbon: 'MEILLEURE OFFRE',
              isSelected: selectedPlan == 'year',
              onTap: () => onPlanSelected('year'),
              ribbonAnimation: ribbonAnimation,
            );
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  month,
                  const SizedBox(height: 12),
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
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String id;
  final String price;
  final String per;
  final String billed;
  final String? ribbon;
  final bool isSelected;
  final VoidCallback onTap;
  final Animation<double> ribbonAnimation;

  const _PlanCard({
    required this.id,
    required this.price,
    required this.per,
    required this.billed,
    required this.ribbon,
    required this.isSelected,
    required this.onTap,
    required this.ribbonAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: AnimatedContainer(
        duration: reduceMotion ? Duration.zero : AppMotion.standard,
        curve: AppMotion.enter,
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 13),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    theme.premium.withValues(alpha: .14),
                    theme.premium.withValues(alpha: .03),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : theme.surfaceLow.withValues(alpha: .6),
          border: Border.all(
            color: isSelected ? theme.premium : theme.border,
            width: isSelected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: isSelected
              ? AppShadows.glow(theme.premium, strength: .18)
              : const [],
        ),
        child: AnimatedScale(
          scale: isSelected ? 1.02 : 1,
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
                  scale: ribbonAnimation,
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
                          color: theme.premium.withValues(alpha: .30),
                          blurRadius: 10,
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
                  color: isSelected ? theme.textSoft : theme.muted,
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoiSection extends StatelessWidget {
  final int savings;

  const _RoiSection({required this.savings});

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.surfaceLow.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.primary.withValues(alpha: .35)),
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
                    text: " : 19,99 €/an contre $savings € d'économies trouvées.",
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CtaSection extends StatelessWidget {
  final String plan;
  final bool busy;
  final VoidCallback onSubscribe;

  const _CtaSection({
    required this.plan,
    required this.busy,
    required this.onSubscribe,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: busy ? null : onSubscribe,
          icon: busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome_rounded),
          label: const Text('Essai gratuit de 7 jours'),
        ),
        const SizedBox(height: 10),
        Text(
          plan == 'year'
              ? 'Puis 19,99 €/an. Annulable en 1 clic, à tout moment.'
              : 'Puis 4,99 €/mois. Annulable en 1 clic, à tout moment.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.faktTheme.muted,
              ),
        ),
      ],
    );
  }
}

class _TrustBadges extends StatelessWidget {
  const _TrustBadges();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    Widget item(IconData i, String s) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(i, color: theme.muted, size: 13),
            const SizedBox(width: 4),
            Text(s, style: TextStyle(color: theme.muted, fontSize: 10.5)),
          ],
        );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 6,
      children: [
        item(Icons.lock_outline, 'Paiement sécurisé'),
        item(Icons.notifications_outlined, 'Rappel avant la fin'),
        item(Icons.block, 'Sans engagement'),
      ],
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
