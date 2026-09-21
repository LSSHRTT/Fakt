import 'package:flutter/material.dart';
import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/core/widgets/fakt_brand.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/core/widgets/skeleton.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

/// Accueil Fakt — design moderne blanc/vert.
///
/// Hiérarchie claire :
/// 1. Header épuré avec logo et notifications
/// 2. Hero card avec économies annuelles (vert émeraude)
/// 3. Métriques rapides (factures, série, scans)
/// 4. Dépenses par catégorie avec barres de progression
/// 5. Teaser premium si non-premium
/// 6. FAB scan flottant
///
/// Design minimaliste, espacement généreux, vert émeraude comme accent principal.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onGoPremium,
    required this.onStockScan,
    this.embedded = false,
    this.summary,
    this.isPremium = false,
    this.scansLeft = -1,
    this.loyaltyDays = 0,
    this.onRefresh,
    this.onAlerts,
    this.alertCount = 0,
    this.streak = 0,
    this.onShare,
    this.loadFailed = false,
    this.loadError,
    this.appVersion = '',
  });

  final DashboardSummary? summary;
  final VoidCallback onScan;
  final VoidCallback onGoPremium;
  final VoidCallback? onStockScan;
  final bool embedded;
  final bool isPremium;
  final int scansLeft;
  final int loyaltyDays;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onAlerts;
  final int alertCount;
  final int streak;
  final VoidCallback? onShare;
  final bool loadFailed;
  final String? loadError;
  final String appVersion;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Scaffold(
      backgroundColor: theme.canvas,
      body: RefreshIndicator(
        onRefresh: onRefresh ?? () async {},
        color: theme.primary,
        backgroundColor: theme.surface,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.lg,
                embedded ? 12 : 24,
                AppSpace.lg,
                embedded ? 120 : AppSpace.xxl,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _Header(
                    onAlerts: onAlerts,
                    alertCount: alertCount,
                    isPremium: isPremium,
                  ),
                  const SizedBox(height: AppSpace.xl),
                  if (summary == null)
                    loadFailed
                        ? _ErrorCard(
                            onRetry: onRefresh,
                            detail: loadError,
                            version: appVersion,
                          )
                        : const _HeroSkeleton()
                  else
                    _SavingsHero(
                      firstName: summary?.firstName ?? 'toi',
                      savings: (summary?.totalSavings ?? 0).round(),
                      bills: summary?.billCount ?? 0,
                      onScan: onScan,
                      onStockScan: onStockScan,
                      partial: summary?.partial ?? false,
                    ),
                  if (summary != null && !loadFailed) ...[
                    const SizedBox(height: AppSpace.md),
                    _MetricStrip(
                      bills: summary?.billCount ?? 0,
                      streak: streak,
                      scansLeft: scansLeft,
                      isPremium: isPremium,
                    ),
                    const SizedBox(height: AppSpace.xl),
                    _SectionHeader(
                      'Dépenses annualisées',
                      hint: (summary?.spending.byCategory ?? const []).isEmpty
                          ? 'En attente de scans'
                          : null,
                    ),
                    const SizedBox(height: AppSpace.md),
                    if ((summary?.spending.byCategory ?? const []).isEmpty)
                      _SpendingEmpty(onScan: onScan)
                    else
                      ..._spendingRows(summary!.spending.byCategory),
                    if (!isPremium) ...[
                      const SizedBox(height: AppSpace.xl),
                      _PremiumTeaser(onTap: onGoPremium),
                    ],
                    const SizedBox(height: AppSpace.lg),
                    const _PrivacyFooter(),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _ScanFab(onPressed: onScan),
    );
  }

  List<Widget> _spendingRows(List<CategorySpending> spending) {
    final max = spending.fold<double>(
      0,
      (a, b) => a > b.annualizedEstimate ? a : b.annualizedEstimate,
    );
    return spending.take(5).map((e) {
      final ratio = max > 0
          ? (e.annualizedEstimate / max).clamp(0.05, 1.0).toDouble()
          : 0.05;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.md),
        child: _SpendingRow(
          style: _spendingStyle(e.category),
          annual: e.annualizedEstimate,
          ratio: ratio,
        ),
      );
    }).toList();
  }

  BillCategoryStyle _spendingStyle(String key) =>
      BillCategoryStyle.fromKey(switch (key) {
        'energie_electricite' => 'electricite',
        'energie_gaz' => 'gaz',
        _ => key,
      });
}

class _Header extends StatelessWidget {
  const _Header({
    required this.onAlerts,
    required this.alertCount,
    required this.isPremium,
  });

  final VoidCallback? onAlerts;
  final int alertCount;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Row(
      children: [
        const FaktLogo(size: 32),
        const SizedBox(width: AppSpace.sm),
        const FaktWordmark(fontSize: 20),
        if (isPremium) ...[
          const SizedBox(width: AppSpace.sm),
          _StatusBadge(label: 'PREMIUM', color: theme.premium),
        ],
        const Spacer(),
        IconButton(
          onPressed: onAlerts,
          tooltip: 'Alertes',
          icon: Badge(
            isLabelVisible: alertCount > 0,
            label: Text(
              '$alertCount',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Icon(
              Icons.notifications_none_rounded,
              size: 24,
              color: theme.textSoft,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: color.withValues(alpha: .40)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: .8,
          color: color,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _SavingsHero extends StatelessWidget {
  const _SavingsHero({
    required this.firstName,
    required this.savings,
    required this.bills,
    required this.onScan,
    required this.onStockScan,
    this.partial = false,
  });

  final String firstName;
  final int savings;
  final int bills;
  final VoidCallback onScan;
  final VoidCallback onStockScan;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.primary.withValues(alpha: .08),
            theme.primary.withValues(alpha: .02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        border: Border.all(color: theme.primary.withValues(alpha: .20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bonjour $firstName',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: theme.text,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Économies réalisées',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: theme.muted,
                  letterSpacing: .6,
                ),
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            '$savings €',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: theme.primary,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            '$bills factures analysées',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: theme.textSoft,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          if (partial) ...[
            const SizedBox(height: AppSpace.md),
            Container(
              padding: const EdgeInsets.all(AppSpace.sm),
              decoration: BoxDecoration(
                color: theme.warning.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: theme.warning.withValues(alpha: .30)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: theme.warning),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      'Chiffres partiels — certaines sources n\'ont pas répondu.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: theme.warning,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          Text(
            bills == 0
                ? 'Analyse gratuite — résultat en moins d\'une minute.'
                : 'Continue à scanner pour cumuler tes économies.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: theme.textSoft,
                ),
          ),
          const SizedBox(height: AppSpace.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onScan,
              icon: const Icon(Icons.document_scanner_outlined, size: 20),
              label: Text(
                bills == 0 ? 'Scanner ma facture' : 'Scanner une facture',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.onPrimary,
                minimumSize: const Size.fromHeight(52),
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onStockScan,
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
              label: const Text('Scanner un produit (Stock)'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.primary,
                side: BorderSide(color: theme.primary.withValues(alpha: .40)),
                minimumSize: const Size.fromHeight(48),
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {this.hint});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.text,
                fontWeight: FontWeight.w700,
              ),
        ),
        const Spacer(),
        if (hint != null)
          Text(
            hint!,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: theme.muted,
                ),
          ),
      ],
    );
  }
}

class _SpendingRow extends StatelessWidget {
  const _SpendingRow({
    required this.style,
    required this.annual,
    required this.ratio,
  });

  final BillCategoryStyle style;
  final double annual;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final annualText = annual >= 1000
        ? '${(annual / 1000).toStringAsFixed(1)} k€'
        : '${annual.toStringAsFixed(0)} €';

    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        children: [
          style.avatar(size: 36),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        style.label,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: theme.text,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    Text(
                      annualText,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: theme.text,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    Text(
                      ' /an',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: theme.muted,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.surfaceHigh,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: ratio,
                    child: Container(
                      decoration: BoxDecoration(
                        color: style.color,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendingEmpty extends StatelessWidget {
  const _SpendingEmpty({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Pressable(
      onTap: onScan,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.lg),
        decoration: BoxDecoration(
          color: theme.primary.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: theme.primary.withValues(alpha: .20)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpace.sm),
              decoration: BoxDecoration(
                color: theme.primary.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                Icons.document_scanner_rounded,
                size: 20,
                color: theme.primary,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text(
                'Scan ta première facture pour commencer.',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: theme.primary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: theme.primary),
          ],
        ),
      ),
    );
  }
}

class _PremiumTeaser extends StatelessWidget {
  const _PremiumTeaser({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.lg),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.premium.withValues(alpha: .12),
              theme.premium.withValues(alpha: .04),
            ],
          ),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: theme.premium.withValues(alpha: .35)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.premium.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                size: 24,
                color: theme.premium,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Débloquer la surveillance continue',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: theme.text,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  Text(
                    'Alertes prix illimitées · historique complet · export comptable',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: theme.textSoft,
                          height: 1.35,
                        ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 24, color: theme.premium),
          ],
        ),
      ),
    );
  }
}

class _PrivacyFooter extends StatelessWidget {
  const _PrivacyFooter();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline_rounded, size: 14, color: theme.muted),
          const SizedBox(width: AppSpace.xs),
          Text(
            'Données chiffrées · supprimables à tout moment',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: theme.muted,
                ),
          ),
        ],
      ),
    );
  }
}

class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Skeleton(width: 120, height: 16),
          const SizedBox(height: AppSpace.lg),
          const Skeleton(width: 180, height: 56),
          const SizedBox(height: AppSpace.md),
          const Skeleton(width: 200, height: 14),
          const SizedBox(height: AppSpace.lg),
          const Skeleton(height: 52),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.onRetry, this.detail, this.version = ''});

  final Future<void> Function()? onRetry;
  final String? detail;
  final String version;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpace.sm),
                decoration: BoxDecoration(
                  color: theme.warning.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(Icons.cloud_off_rounded, size: 20, color: theme.warning),
              ),
              const SizedBox(width: AppSpace.sm),
              Text(
                'Chargement impossible',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: theme.text,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            'Vérifie ta connexion et réessaie.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: theme.textSoft,
                ),
          ),
          if (detail != null && detail!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.sm),
            Text(
              detail!.length > 120 ? '${detail!.substring(0, 120)}…' : detail!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: theme.muted,
                    height: 1.3,
                  ),
            ),
          ],
          if (version.isNotEmpty) ...[
            const SizedBox(height: AppSpace.sm),
            Center(
              child: Text(
                version,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: theme.muted,
                    ),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onRetry == null ? null : () => onRetry!(),
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: const Text('Réessayer'),
              style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.onPrimary,
                minimumSize: const SizeFromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricStrip extends StatelessWidget {
  const _MetricStrip({
    required this.bills,
    required this.streak,
    required this.scansLeft,
    required this.isPremium,
  });

  final int bills;
  final int streak;
  final int scansLeft;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final scanLabel = isPremium
        ? 'Illimités'
        : scansLeft < 0
            ? '—'
            : '$scansLeft restants';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MetricItem(
              label: 'Factures',
              value: '$bills',
              icon: Icons.receipt_long_rounded,
            ),
          ),
          Container(width: 1, height: 32, color: theme.border),
          Expanded(
            child: _MetricItem(
              label: streak > 0 ? 'Série' : 'Objectif',
              value: streak > 0 ? '$streak j' : 'En cours',
              icon: streak > 0
                  ? Icons.local_fire_department_rounded
                  : Icons.trending_up_rounded,
            ),
          ),
          Container(width: 1, height: 32, color: theme.border),
          Expanded(
            child: _MetricItem(
              label: 'Scans',
              value: scanLabel,
              icon: Icons.document_scanner_outlined,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Column(
      children: [
        Icon(icon, size: 18, color: theme.primary),
        const SizedBox(height: AppSpace.xs),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.text,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: theme.muted,
                letterSpacing: .4,
              ),
          maxLines: 1,
        ),
      ],
    );
  }
}

class _ScanFab extends StatelessWidget {
  const _ScanFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Semantics(
      button: true,
      label: 'Scanner une facture',
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.document_scanner_outlined, size: 22),
        label: const Text('Scan'),
        style: FilledButton.styleFrom(
          backgroundColor: theme.primary,
          foregroundColor: theme.onPrimary,
          minimumSize: const Size(110, 56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          elevation: 0,
          shadowColor: theme.primary.withValues(alpha: .30),
        ),
      ),
    );
  }
}
