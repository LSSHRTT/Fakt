import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/engagement/retention_counter.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/reveal.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/visual_signature.dart';
import '../data/dashboard_repository.dart';
import '../domain/spending_summary.dart';

/// Accueil = tableau de bord. Le bouton « Scanner » reste le TAP 1 du parcours.
/// La synthèse (économies trouvées, factures) vient de vraies données.
class HomeScreen extends StatelessWidget {
  final DashboardSummary? summary;
  final VoidCallback onScan;
  final VoidCallback onGoPremium;
  final bool isPremium;
  final int scansLeft; // -1 = illimité (premium)
  final int loyaltyDays; // jours depuis la 1ʳᵉ ouverture (compteur de fidélité)
  final Future<void> Function()? onRefresh;
  final VoidCallback? onAlerts; // ouvre le feed de surveillance
  final int alertCount; // alertes non lues (badge)
  final int streak; // série de scans en cours
  final VoidCallback? onShare; // partage des économies (viralité)
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onGoPremium,
    this.summary,
    this.isPremium = false,
    this.scansLeft = -1,
    this.loyaltyDays = 0,
    this.onRefresh,
    this.onAlerts,
    this.alertCount = 0,
    this.streak = 0,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final savings = (summary?.totalSavings ?? 0).round();
    final bills = summary?.billCount ?? 0;
    final firstName = summary?.firstName;
    final spending = summary?.spending;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        centerTitle: false,
        title: const FaktWordmark(fontSize: 22),
        actions: [
          if (onAlerts != null)
            _AlertsBell(count: alertCount, onTap: onAlerts!),
          const SizedBox(width: 8),
        ],
      ),
      body: FaktBackground(
        child: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: onRefresh ?? () async {},
            color: AppColors.accent,
            backgroundColor: AppColors.surfaceHigh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
              children: staggered([
                const Text(
                  'TON COPILOTE BUDGET',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  firstName == null
                      ? 'Bonjour, on fait le point ?'
                      : 'Bonjour $firstName, on fait le point ?',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Un scan suffit pour transformer une facture compliquée en décision claire.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _LoyaltyChip(days: loyaltyDays),
                    if (streak >= 2) _StreakChip(streak: streak),
                  ],
                ),
                const SizedBox(height: 18),
                if (summary == null)
                  Skeleton(
                    height: 184,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  )
                else
                  _DashCard(savings: savings, bills: bills, onShare: onShare),
                const SizedBox(height: 16),
                FaktButton(
                  onPressed: onScan,
                  icon: Icons.document_scanner_rounded,
                  label: 'Scanner une facture',
                ),
                const SizedBox(height: 10),
                Text(
                  'PDF ou photo · analyse sécurisée · résultat en quelques secondes',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (!isPremium && scansLeft >= 0) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: Pressable(
                      onTap: scansLeft == 0 ? onGoPremium : null,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: FaktPill(
                        icon: scansLeft == 0
                            ? Icons.lock_outline_rounded
                            : Icons.bolt_rounded,
                        label: scansLeft == 0
                            ? 'Quota atteint · Passe en illimité →'
                            : '$scansLeft scan${scansLeft > 1 ? 's' : ''} gratuit${scansLeft > 1 ? 's' : ''} restant${scansLeft > 1 ? 's' : ''}',
                        color: scansLeft == 0
                            ? AppColors.premium
                            : AppColors.accent,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                const _ScanJourney(),
                if (spending != null && !spending.isEmpty) ...[
                  const SizedBox(height: 24),
                  const FaktSectionHeader(
                    eyebrow: 'Vue d’ensemble',
                    title: 'Tes dépenses',
                    subtitle:
                        'Une lecture annuelle simple, catégorie par catégorie.',
                  ),
                  const SizedBox(height: 12),
                  _SpendingCard(
                    spending: spending,
                    isPremium: isPremium,
                    onGoPremium: onGoPremium,
                  ),
                ],
                const SizedBox(height: 24),
                const FaktSectionHeader(
                  eyebrow: 'Protection continue',
                  title: 'Ne laisse plus un tarif grimper en silence',
                ),
                const SizedBox(height: 12),
                _PromoBanner(onTap: onGoPremium),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le parcours résumé en trois verbes : rassure sur l'effort et rend la
/// promesse produit immédiatement scannable.
class _ScanJourney extends StatelessWidget {
  const _ScanJourney();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (Icons.document_scanner_rounded, 'Scanne', 'Photo ou PDF'),
      (Icons.auto_awesome_rounded, 'Comprends', 'Lecture claire'),
      (Icons.savings_outlined, 'Décide', 'Action concrète'),
    ];

    Widget step(int i, {required bool horizontal}) {
      final badge = FaktIconBadge(
        icon: steps[i].$1,
        size: 38,
        color: i == 2 ? AppColors.accent2 : AppColors.accent,
      );
      final copy = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: horizontal
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Text(
            steps[i].$2,
            textAlign: horizontal ? TextAlign.left : TextAlign.center,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            steps[i].$3,
            textAlign: horizontal ? TextAlign.left : TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontSize: 10.5),
          ),
        ],
      );
      if (horizontal) {
        return Row(
          children: [
            badge,
            const SizedBox(width: 12),
            Expanded(child: copy),
          ],
        );
      }
      return Column(children: [badge, const SizedBox(height: 8), copy]);
    }

    return FaktCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final vertical =
              constraints.maxWidth < 330 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3;
          if (vertical) {
            return Column(
              children: [
                for (var i = 0; i < steps.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: step(i, horizontal: true),
                  ),
                  if (i != steps.length - 1)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 3),
                      child: Icon(
                        Icons.arrow_downward_rounded,
                        color: AppColors.borderStrong,
                        size: 15,
                      ),
                    ),
                ],
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                Expanded(child: step(i, horizontal: false)),
                if (i != steps.length - 1)
                  const Padding(
                    padding: EdgeInsets.only(top: 18),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.borderStrong,
                      size: 16,
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Cloche d'accès au feed de surveillance, avec pastille de compteur.
class _AlertsBell extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _AlertsBell({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Surveillance des prix',
      onPressed: onTap,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_none_rounded, color: AppColors.text),
          if (count > 0)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 16),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  count > 9 ? '9+' : '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Chip « série de scans » (🔥) — récompense positive de l'activité régulière.
class _StreakChip extends StatelessWidget {
  final int streak;
  const _StreakChip({required this.streak});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.premium.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.premium.withValues(alpha: .30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔥', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Text(
            streakLabel(streak),
            style: const TextStyle(
              color: AppColors.premium,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Petit badge de fidélité : « Tu protèges ton budget depuis X jours ».
/// Ancre la relation dans la durée (rétention) — données locales, honnête.
class _LoyaltyChip extends StatelessWidget {
  final int days;
  const _LoyaltyChip({required this.days});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.accent2.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent2.withValues(alpha: .30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.shield_outlined, color: AppColors.accent2, size: 16),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              loyaltyLabel(days),
              style: const TextStyle(
                color: AppColors.accent2,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte héros : total des économies (compteur animé) + barre de progression.
class _DashCard extends StatelessWidget {
  final int savings;
  final int bills;
  final VoidCallback? onShare;
  const _DashCard({required this.savings, required this.bills, this.onShare});

  @override
  Widget build(BuildContext context) {
    final progress = bills == 0 ? 0.0 : (bills / 5).clamp(0.08, 1.0);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      label: '$savings euros d’économies trouvées par an sur $bills factures',
      container: true,
      child: FaktScene(
        tone: FaktSceneTone.brand,
        minHeight: 230,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final stackHeader =
                    constraints.maxWidth < 360 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.2;
                final identity = Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FaktIconBadge(icon: Icons.savings_outlined, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ÉCONOMIES TROUVÉES',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.05,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bills == 0
                                ? 'Ton potentiel apparaîtra ici'
                                : '$bills facture${bills > 1 ? 's' : ''} passée${bills > 1 ? 's' : ''} au crible',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
                final period = savings > 0
                    ? const FaktPill(
                        label: 'par an',
                        color: AppColors.accent2,
                        compact: true,
                      )
                    : null;

                if (stackHeader) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      identity,
                      if (period != null) ...[
                        const SizedBox(height: AppSpace.sm),
                        Align(alignment: Alignment.centerRight, child: period),
                      ],
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: identity),
                    if (period != null) ...[
                      const SizedBox(width: AppSpace.sm),
                      period,
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: savings.toDouble()),
              duration: reduceMotion ? Duration.zero : AppMotion.entrance,
              curve: AppMotion.enter,
              builder: (_, v, __) => Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                children: [
                  Text(
                    '${v.round()} €',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: AppColors.text,
                      fontSize: 46,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 7),
                    child: Text(
                      '/ an',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final stackProgress =
                    constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.3;
                final bar = ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: reduceMotion ? Duration.zero : AppMotion.entrance,
                    curve: AppMotion.enter,
                    builder: (_, v, __) => LinearProgressIndicator(
                      value: v,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: .07),
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.accent,
                      ),
                    ),
                  ),
                );
                final label = Text(
                  bills == 0
                      ? 'À découvrir'
                      : '${(progress * 100).round()}% exploré',
                  style: Theme.of(context).textTheme.labelMedium,
                );

                if (stackProgress) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      bar,
                      const SizedBox(height: AppSpace.sm),
                      Align(alignment: Alignment.centerRight, child: label),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: bar),
                    const SizedBox(width: 12),
                    label,
                  ],
                );
              },
            ),
            const SizedBox(height: 7),
            Text(
              bills == 0
                  ? 'Commence par ton abonnement le plus cher.'
                  : 'Continue avec une autre catégorie pour élargir la vue.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (savings > 0 && onShare != null) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: onShare,
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: const Text('Partager mes économies'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Carte « Suivi des dépenses » (fonctionnalité Premium). Premium : détail par
/// catégorie (estimation annualisée, données réelles). Gratuit : aperçu flouté
/// + CTA. On n'invente rien — tout vient des factures scannées.
class _SpendingCard extends StatelessWidget {
  final SpendingSummary spending;
  final bool isPremium;
  final VoidCallback onGoPremium;
  const _SpendingCard({
    required this.spending,
    required this.isPremium,
    required this.onGoPremium,
  });

  @override
  Widget build(BuildContext context) {
    final top = spending.byCategory.take(4).toList();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pie_chart_outline,
                color: AppColors.accent2,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Suivi des dépenses',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              if (!isPremium)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.premium.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        color: AppColors.premium,
                        size: 12,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Premium',
                        style: TextStyle(
                          color: AppColors.premium,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Estimation annualisée à partir de tes factures scannées.',
            style: TextStyle(color: AppColors.muted, fontSize: 11.5),
          ),
          const SizedBox(height: 14),
          // Le détail est flouté pour les non-premium (teaser honnête).
          Stack(
            children: [
              Column(children: top.map((c) => _row(c)).toList()),
              if (!isPremium)
                Positioned.fill(
                  child: ClipRect(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.surface.withValues(alpha: .55),
                            AppColors.surface.withValues(alpha: .92),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (isPremium) ...[
            const Divider(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total estimé',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                Text(
                  '${spending.totalAnnualized.round()} € / an',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onGoPremium,
              icon: const Icon(Icons.workspace_premium, size: 18),
              label: const Text('Débloquer le suivi des dépenses'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.premium,
                foregroundColor: const Color(0xFF1A1303),
                minimumSize: const Size.fromHeight(46),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(CategorySpending c) {
    final style = BillCategoryStyle.fromKey(c.category);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(style.icon, color: style.color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(style.label, style: const TextStyle(fontSize: 13.5)),
          ),
          Text(
            '${c.annualizedEstimate.round()} € / an',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

/// Bannière promo Premium (or).
class _PromoBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _PromoBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: FaktCard(
        tone: FaktCardTone.premium,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const FaktIconBadge(
              icon: Icons.radar_rounded,
              color: AppColors.premium,
              size: 48,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Surveillance automatique',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'MyFakt veille sur tes tarifs et t’alerte lorsqu’un prix grimpe.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.arrow_forward_rounded,
              color: AppColors.premium,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
