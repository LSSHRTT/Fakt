import 'package:flutter/material.dart';

import '../../../core/engagement/retention_counter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/dashboard_repository.dart';
import '../domain/spending_summary.dart';

/// Accueil de Fakt : une seule décision visible à la fois, scanner puis agir.
/// `embedded` permet au shell de fournir la navigation basse sans empiler deux
/// Scaffold, tandis que les tests et les deep-links peuvent encore afficher
/// l'écran seul.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onGoPremium,
    this.embedded = false,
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

  final DashboardSummary? summary;
  final VoidCallback onScan;
  final VoidCallback onGoPremium;
  final bool embedded;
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

  @override
  Widget build(BuildContext context) {
    final shell = _content(context);
    if (embedded) {
      return SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            _brandHeader(context),
            Expanded(child: shell),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: _brandHeader(context),
      ),
      body: shell,
    );
  }

  Widget _brandHeader(BuildContext context) {
    return FaktBrandHeader(
      status: isPremium ? 'PREMIUM' : 'GRATUIT',
      onAction: onMenu ?? onAlerts,
      actionIcon: onMenu == null
          ? Icons.notifications_none_rounded
          : Icons.account_circle_outlined,
      actionTooltip: onMenu == null
          ? 'Surveillance des prix'
          : 'Ouvrir ton espace',
      badge: alertCount,
    );
  }

  Widget _content(BuildContext context) {
    final theme = context.faktTheme;
    final savings = (summary?.totalSavings ?? 0).round();
    final bills = summary?.billCount ?? 0;
    final firstName = summary?.firstName;
    final spending = summary?.spending;

    return FaktBackground(
      child: RefreshIndicator(
        onRefresh: onRefresh ?? () async {},
        color: theme.primary,
        backgroundColor: theme.surface,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 8, 20, embedded ? 128 : 32),
          children: [
            Text(
              firstName == null ? 'Bonjour.' : 'Bonjour $firstName.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Une photo suffit pour savoir où tu peux payer moins.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatusChip(
                  icon: Icons.verified_user_outlined,
                  label: loyaltyLabel(loyaltyDays),
                  color: theme.primary,
                ),
                if (streak >= 2)
                  _StatusChip(
                    icon: Icons.local_fire_department_rounded,
                    label: streakLabel(streak),
                    color: theme.premium,
                  ),
                if (!isPremium && scansLeft >= 0)
                  _StatusChip(
                    icon: scansLeft == 0
                        ? Icons.lock_outline_rounded
                        : Icons.bolt_rounded,
                    label: scansLeft == 0
                        ? 'Quota atteint'
                        : '$scansLeft scan${scansLeft > 1 ? 's' : ''} restant${scansLeft > 1 ? 's' : ''}',
                    color: scansLeft == 0 ? theme.premium : theme.muted,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            if (summary == null)
              Skeleton(
                height: 218,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              )
            else
              _SavingsHero(
                savings: savings,
                bills: bills,
                onShare: onShare,
                onScan: onScan,
              ),
            const SizedBox(height: 14),
            if (!embedded && !persistentScan) _InlineScanButton(onScan: onScan),
            const SizedBox(height: 14),
            _JourneyCard(),
            if (spending != null && !spending.isEmpty) ...[
              const SizedBox(height: 24),
              _SpendingPreview(
                spending: spending,
                isPremium: isPremium,
                onGoPremium: onGoPremium,
              ),
            ],
            const SizedBox(height: 24),
            if (!isPremium)
              _PremiumCard(
                savings: savings,
                onTap: onGoPremium,
              )
            else
              _ActivePremiumCard(onTap: onGoPremium),
            const SizedBox(height: 12),
            Text(
              'Tes données restent privées, chiffrées et supprimables à tout moment.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: .24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color == theme.muted ? theme.textSoft : color,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavingsHero extends StatelessWidget {
  const _SavingsHero({
    required this.savings,
    required this.bills,
    required this.onShare,
    required this.onScan,
  });

  final int savings;
  final int bills;
  final VoidCallback? onShare;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final progress = bills == 0
        ? 0.0
        : (bills / 5).clamp(.08, 1.0).toDouble();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [theme.surfaceHigh, theme.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.primary.withValues(alpha: .30)),
        boxShadow: AppShadows.glow(theme.primary, strength: .10),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -35,
            top: -42,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.primary.withValues(alpha: .09),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'TON POTENTIEL D’ÉCONOMIE',
                      style: TextStyle(
                        color: theme.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.auto_graph_rounded, color: theme.primary, size: 20),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$savings €',
                      style: TextStyle(
                        color: theme.text,
                        fontSize: 42,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.8,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('/ an', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  bills == 0
                      ? 'Scanne ta première facture pour obtenir un verdict concret.'
                      : '$bills facture${bills > 1 ? 's' : ''} analysée${bills > 1 ? 's' : ''} · estimation basée sur tes données',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: theme.surfaceTop,
                    valueColor: AlwaysStoppedAnimation(theme.primary),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onScan,
                        icon: const Icon(Icons.document_scanner_outlined, size: 18),
                        label: const Text('Scanner maintenant'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                        ),
                      ),
                    ),
                    if (savings > 0 && onShare != null) ...[
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Partager mes économies',
                        onPressed: onShare,
                        icon: const Icon(Icons.ios_share_rounded, size: 18),
                      ),
                    ],
                  ],
                ),
                if (savings > 0 && onShare != null) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: onShare,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(
                        'Partager mes économies',
                        style: TextStyle(
                          color: theme.textSoft,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineScanButton extends StatelessWidget {
  const _InlineScanButton({required this.onScan});
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onScan,
        icon: const Icon(Icons.document_scanner_outlined),
        label: const Text('Scanner une autre facture'),
      ),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    const steps = [
      (Icons.photo_camera_outlined, 'Capture'),
      (Icons.insights_outlined, 'Verdict'),
      (Icons.savings_outlined, 'Économie'),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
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
                  Icon(steps[i].$1, color: i == 2 ? theme.primary : theme.muted, size: 21),
                  const SizedBox(height: 7),
                  Text(steps[i].$2, style: Theme.of(context).textTheme.labelLarge),
                ],
              ),
            ),
            if (i != steps.length - 1)
              Icon(Icons.chevron_right_rounded, color: theme.borderStrong, size: 17),
          ],
        ],
      ),
    );
  }
}

class _SpendingPreview extends StatelessWidget {
  const _SpendingPreview({
    required this.spending,
    required this.isPremium,
    required this.onGoPremium,
  });

  final SpendingSummary spending;
  final bool isPremium;
  final VoidCallback onGoPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final categories = spending.byCategory.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ta vision budget', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Les catégories qui pèsent le plus dans ton année.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        FaktCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            children: [
              for (final category in categories) ...[
                _CategoryRow(category: category),
                if (category != categories.last) Divider(color: theme.border, height: 18),
              ],
              if (!isPremium) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onGoPremium,
                    icon: const Icon(Icons.lock_outline_rounded, size: 16),
                    label: const Text('Débloquer la vue complète'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(42)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category});
  final CategorySpending category;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final style = BillCategoryStyle.fromKey(category.category);
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: style.color.withValues(alpha: .13),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(style.icon, color: style.color, size: 17),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(style.label, style: Theme.of(context).textTheme.bodyMedium)),
        Text(
          '${category.annualizedEstimate.round()} €',
          style: TextStyle(color: theme.text, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 4),
        Text('/ an', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _PremiumCard extends StatelessWidget {
  const _PremiumCard({required this.savings, required this.onTap});
  final int savings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.premium.withValues(alpha: .28), theme.surfaceHigh],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: theme.premium.withValues(alpha: .42)),
          boxShadow: AppShadows.glow(theme.premium, strength: .08),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.premium.withValues(alpha: .20),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(Icons.workspace_premium_rounded, color: theme.premium, size: 25),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Passe en mode automatique', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 3),
                  Text(
                    savings > 0
                        ? 'Protège les $savings € déjà repérés avec la surveillance 24/7.'
                        : 'Alertes, scans illimités et suivi de tes contrats.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: theme.premium),
          ],
        ),
      ),
    );
  }
}

class _ActivePremiumCard extends StatelessWidget {
  const _ActivePremiumCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return FaktCard(
      tone: FaktCardTone.brand,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          Icon(Icons.verified_rounded, color: theme.primary, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Premium est actif', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text('Tout est débloqué. Continue à surveiller tes contrats.', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.primary),
        ],
      ),
    );
  }
}
