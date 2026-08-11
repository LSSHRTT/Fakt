import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/engagement/retention_counter.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/reveal.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/dashboard_repository.dart';
import '../domain/spending_summary.dart';

class HomeScreen extends StatelessWidget {
  final DashboardSummary? summary;
  final VoidCallback onScan;
  final VoidCallback onGoPremium;
  final VoidCallback? onMenu;
  final bool persistentScan;
  final bool isPremium;
  final int scansLeft;
  final int loyaltyDays;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onAlerts;
  final int alertCount;
  final int streak;
  final VoidCallback? onShare;
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onGoPremium,
    this.onMenu,
    this.persistentScan = false,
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

    final theme = context.faktTheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 54,
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Center(
                child: Text(
                  '€',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Fakt.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                letterSpacing: -.3,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: theme.surfaceHigh,

                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: theme.border),
              ),
              child: Text(
                isPremium ? 'PREMIUM' : 'GRATUIT',
                style: TextStyle(
                  color: isPremium ? AppColors.premium : AppColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .4,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (onMenu != null)
            IconButton(
              tooltip: 'Ouvrir le menu',
              onPressed: onMenu,
              icon: const Icon(Icons.menu_rounded),
            )
          else if (onAlerts != null)
            _AlertsBell(count: alertCount, onTap: onAlerts!),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: persistentScan
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onScan,
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: const Text('Scanner une facture'),
                ),
              ),
            )
          : null,
      body: FaktBackground(
        child: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: onRefresh ?? () async {},
            color: Theme.of(context).colorScheme.primary,
            backgroundColor: theme.surfaceHigh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              // Le bouton flottant du shell recouvre le bas : on garde une
              // marge de lecture confortable sans dupliquer le CTA.
              children: [
                ...staggered([
                // Header éditorial — pas de gros eyebrow pill
                Text(
                  firstName == null ? 'Bonjour.' : 'Bonjour $firstName.',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.5,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ton copilote factures. Une photo, un verdict, une économie.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _LoyaltyChip(days: loyaltyDays),
                    if (streak >= 2) _StreakChip(streak: streak),
                    if (!isPremium && scansLeft >= 0)
                      FaktPill(
                        icon: scansLeft == 0
                            ? Icons.lock_outline_rounded
                            : Icons.bolt_rounded,
                        label: scansLeft == 0
                            ? 'Quota atteint'
                            : '$scansLeft scan${scansLeft > 1 ? 's' : ''} restant${scansLeft > 1 ? 's' : ''}',
                        color: scansLeft == 0
                            ? AppColors.premium
                            : AppColors.muted,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                if (summary == null)
                  Skeleton(
                    height: 196,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  )
                else
                  _DashCard(savings: savings, bills: bills, onShare: onShare),
                const SizedBox(height: 12),
                if (onMenu == null && !persistentScan)
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: onScan,
                      icon: const Icon(Icons.document_scanner_outlined, size: 18),
                      label: const Text('Scanner une facture'),
                    ),
                  ),
                // Le CTA persistant du shell reste la seule action principale.
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    'PDF ou photo · chiffré · supprimable à tout moment',
                    style: TextStyle(color: AppColors.muted2, fontSize: 11.5),
                  ),
                ),
                const SizedBox(height: 22),
                _ScanJourney(theme: theme),
                if (spending != null && !spending.isEmpty) ...[
                  const SizedBox(height: 22),
                  FaktSectionHeader(
                    eyebrow: 'Vue annuelle',
                    title: 'Dépenses estimées',
                    subtitle: 'Annualisé à partir de tes factures.',
                  ),
                  const SizedBox(height: 10),
                  _SpendingCard(
                    spending: spending,
                    isPremium: isPremium,
                    onGoPremium: onGoPremium,
                  ),
                ],
                const SizedBox(height: 22),
                FaktSectionHeader(
                  eyebrow: 'Surveillance',
                  title: 'Ne rate plus une hausse',
                  trailing: TextButton(
                    onPressed: onGoPremium,
                    child: const Text('Voir Premium'),
                  ),
                ),
                const SizedBox(height: 10),
                _PromoBanner(onTap: onGoPremium),
                ]),
                const SizedBox(height: 96),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanJourney extends StatelessWidget {
  const _ScanJourney({required this.theme});

  final FaktTheme theme;
  @override
  Widget build(BuildContext context) {
    const steps = [
      (Icons.photo_camera_outlined, 'Scanne', '1 tap'),
      (Icons.receipt_long_outlined, 'Lis', 'montant & contrat'),
      (Icons.tune_rounded, 'Compare', 'vs marché'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: theme.surfaceLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Icon(
                    steps[i].$1,
                    color: i == 2 ? AppColors.accent : AppColors.muted,
                    size: 20,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    steps[i].$2,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    steps[i].$3,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (i != steps.length - 1)
              const Padding(
                padding: EdgeInsets.only(bottom: 18),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.borderStrong,
                  size: 16,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _AlertsBell extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _AlertsBell({required this.count, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Surveillance des prix',
          onPressed: onTap,
          icon: const Icon(Icons.notifications_none_rounded, size: 22),
        ),
        if (count > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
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
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StreakChip extends StatelessWidget {
  final int streak;
  const _StreakChip({required this.streak});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.premium.withValues(alpha: .34)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            color: AppColors.premium,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            streakLabel(streak),
            style: const TextStyle(
              color: AppColors.premium,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoyaltyChip extends StatelessWidget {
  final int days;
  const _LoyaltyChip({required this.days});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: AppColors.muted,
            size: 14,
          ),
          const SizedBox(width: 6),
          Text(
            loyaltyLabel(days),
            style: const TextStyle(
              color: AppColors.textSoft,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashCard extends StatelessWidget {
  final int savings;
  final int bills;
  final VoidCallback? onShare;
  const _DashCard({required this.savings, required this.bills, this.onShare});

  @override
  Widget build(BuildContext context) {
    final progress = bills == 0 ? 0.0 : (bills / 5).clamp(0.08, 1.0);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 2, color: AppColors.accent),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.accent.withValues(alpha: .22),
                          ),
                        ),
                        child: const Text(
                          'ÉCONOMIES / AN',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .5,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (savings > 0)
                        const Text(
                          'estimation TTC',
                          style: TextStyle(
                            color: AppColors.muted2,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$savings €',
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                          height: 1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '/ an',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    bills == 0
                        ? 'Scanne ta première facture pour estimer.'
                        : '$bills facture${bills > 1 ? 's' : ''} analysée${bills > 1 ? 's' : ''} · calcul vs prix marché',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 4,
                      backgroundColor: AppColors.surfaceHigh,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        bills == 0
                            ? 'À découvrir'
                            : '${(progress * 100).round()}% exploré',
                        style: const TextStyle(
                          color: AppColors.muted2,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        bills == 0
                            ? '5 catégories suivies'
                            : 'Objectif : 5 catégories',
                        style: const TextStyle(
                          color: AppColors.muted2,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  if (savings > 0 && onShare != null) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: onShare,
                      borderRadius: BorderRadius.circular(8),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.ios_share_rounded,
                            size: 14,
                            color: AppColors.muted,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Partager mes économies',
                            style: TextStyle(
                              color: AppColors.textSoft,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
    final theme = context.faktTheme;
    final top = spending.byCategory.take(4).toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.table_rows_outlined,
                color: AppColors.muted,
                size: 16,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Détail par catégorie',
                  style: TextStyle(
                    color: AppColors.textSoft,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!isPremium)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        color: AppColors.muted,
                        size: 10,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Premium',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Estimation annualisée à partir de tes factures.',
            style: TextStyle(color: AppColors.muted2, fontSize: 11.5),
          ),
          const SizedBox(height: 12),
          Stack(
            children: [
              Column(children: top.map((c) => _row(c)).toList()),
              if (!isPremium)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.surfaceLow.withValues(alpha: .0),
                          AppColors.surfaceLow.withValues(alpha: .92),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (isPremium) ...[
            const Divider(height: 20, color: AppColors.border),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total estimé',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                Text(
                  '${spending.totalAnnualized.round()} € / an',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onGoPremium,
                icon: const Icon(Icons.workspace_premium_rounded, size: 16),
                label: const Text('Débloquer le détail'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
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
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: style.color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(style.icon, color: style.color, size: 15),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              style.label,
              style: const TextStyle(fontSize: 13, color: AppColors.textSoft),
            ),
          ),
          Text(
            '${c.annualizedEstimate.round()} €',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.text,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            '/ an',
            style: TextStyle(color: AppColors.muted2, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _PromoBanner({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.premium.withValues(alpha: .26)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.premium.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.radar_rounded,
                color: AppColors.premium,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Surveillance auto',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: AppColors.text,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Alerte si un tarif grimpe. Sans bruit, utile.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.muted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
