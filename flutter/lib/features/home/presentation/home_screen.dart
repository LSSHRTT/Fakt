import 'package:flutter/material.dart';

import '../../../core/engagement/retention_counter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../data/dashboard_repository.dart';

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
              const _SavingsLoadingCard()
            else
              _NextActionCard(
                savings: savings,
                bills: bills,
                onShare: onShare,
                onScan: onScan,
              ),
            const SizedBox(height: 14),,
            const SizedBox(height: 24),
            if (!isPremium && (savings > 0 || scansLeft == 0))
              _PremiumCard(
                savings: savings,
                onTap: onGoPremium,
              )
            else if (isPremium)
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

class _SavingsLoadingCard extends StatelessWidget {
  const _SavingsLoadingCard();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      height: 218,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(Icons.savings_outlined, color: theme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tes économies arrivent ici',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Scanne ta première facture pour obtenir un montant réel, pas une estimation décorative.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            minHeight: 4,
            backgroundColor: theme.surfaceTop,
            valueColor: AlwaysStoppedAnimation(theme.primary),
          ),
        ],
      ),
    );
  }
}

class _NextActionCard extends StatelessWidget {
  const _NextActionCard({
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
    if (savings > 0) {
      return _SavingsHero(
        savings: savings,
        bills: bills,
        onShare: onShare,
        onScan: onScan,
      );
    }

    final theme = context.faktTheme;
    final firstScan = bills == 0;
    return FaktCard(
      tone: FaktCardTone.brand,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FaktIconBadge(
            icon: firstScan
                ? Icons.document_scanner_outlined
                : Icons.verified_rounded,
            color: theme.primary,
            size: 48,
          ),
          const SizedBox(height: 14),
          Text(
            firstScan ? 'Commence par une facture' : 'Tout est sous contrôle',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            firstScan
                ? 'Une photo suffit pour vérifier ton contrat et repérer une économie réelle.'
                : '$bills facture${bills > 1 ? 's' : ''} suivie${bills > 1 ? 's' : ''}. Aucun potentiel d’économie détecté pour le moment.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FaktButton(
            onPressed: onScan,
            icon: Icons.document_scanner_outlined,
            label: firstScan ? 'Scanner ma première facture' : 'Scanner une autre facture',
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
