import 'package:flutter/material.dart';

import '../../../core/engagement/retention_counter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../data/dashboard_repository.dart';
import '../domain/spending_summary.dart';

/// Accueil de Fakt : une seule décision visible à la fois, scanner puis agir.
/// `embedded` permet au shell de fournir la navigation basse sans empiler
/// deux Scaffold.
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
    final theme = context.faktTheme;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 16, 0),
        child: Row(
          children: [
            Text(
              'Fakt.',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 22,
                color: theme.text,
                letterSpacing: -.3,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (onAlerts != null)
              _HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                badge: alertCount,
                tooltip: 'Surveillance des prix',
                onTap: onAlerts!,
              ),
            if (onMenu != null) ...[
              const SizedBox(width: 8),
              _HeaderIconButton(
                icon: Icons.tune_rounded,
                tooltip: 'Ouvrir ton espace',
                onTap: onMenu!,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final theme = context.faktTheme;
    final width = MediaQuery.sizeOf(context).width;
    final savings = (summary?.totalSavings ?? 0).round();
    final bills = summary?.billCount ?? 0;
    final firstName = summary?.firstName ?? 'toi';
    final spending = summary?.spending.byCategory ?? const [];
    return FaktBackground(
      tone: FaktBackgroundTone.brand,
      child: RefreshIndicator(
        onRefresh: onRefresh ?? () async {},
        color: theme.primary,
        backgroundColor: theme.surface,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(24, 8, 24, embedded ? 132 : 32),
          children: [
            // Eyebrow : date courante (éditorial style).
            _DateEyebrow(),
            const SizedBox(height: 18),
            // H1 éditorial : "Bonjour {firstName}, vous avez *économisé*"
            _GreetingLine(firstName: firstName),
            const SizedBox(height: 24),
            // Hero number monumental (Fraunces serif).
            FaktHeroNumber(value: '$savings', size: 96),
            const SizedBox(height: 8),
            Text(
              '€ sur l’année · $bills factures analysées',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: theme.muted,
                letterSpacing: .2,
              ),
            ),
            const SizedBox(height: 24),
            _Hairline(),
            const SizedBox(height: 24),
            // Dépenses par catégorie — minimaliste et honnête.
            _SectionTitle(
              'Dépenses annualisées',
              hint: spending.isEmpty ? 'Bientôt alimenté par tes scans' : null,
            ),
            const SizedBox(height: 12),
            if (spending.isEmpty)
              _SpendingEmpty(onScan: onScan)
            else
              ..._spendingRows(spending),
            const SizedBox(height: 24),
            if (!embedded && onGoPremium != null && !isPremium)
              _PremiumCompactRow(savings: savings, onTap: onGoPremium!),
            if (!embedded && !isPremium) const SizedBox(height: 6),
            if (width < 380)
              const SizedBox.shrink()
            else
              Text(
                'Données privées, chiffrées, supprimables à tout moment.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: theme.muted2,
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _spendingRows(List<CategorySpending> spending) {
    final max = spending
        .map((e) => e.annualizedEstimate)
        .fold<double>(0, (a, b) => a > b ? a : b);
    return spending.take(4).map((e) {
      final ratio = max > 0 ? (e.annualizedEstimate / max).clamp(0.04, 1.0) : 0.1;
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: _SpendingRow(
          label: _categoryLabel(e.category),
          annual: e.annualizedEstimate,
          ratio: ratio,
        ),
      );
    }).toList();
  }
}

String _categoryLabel(String key) => switch (key) {
      'telecom_internet' => 'Internet',
      'telecom_mobile' => 'Mobile',
      'energie_electricite' => 'Électricité',
      'energie_gaz' => 'Gaz',
      'assurance_auto' => 'Assurance auto',
      'assurance_habitation' => 'Habitation',
      'assurance_sante' => 'Santé',
      'banque' => 'Banque',
      'eau' => 'Eau',
      _ => 'Autres',
    };

class _HomeGreeting extends StatelessWidget {
  const _HomeGreeting({
    required this.firstName,
    required this.onScan,
  });

  final String? firstName;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TABLEAU DE BORD',
                style: TextStyle(
                  color: theme.primary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                firstName == null ? 'Bonjour.' : 'Bonjour $firstName.',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Repère une économie en quelques secondes.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: 'Scanner une facture',
          child: IconButton(
            tooltip: 'Scanner une facture',
            onPressed: onScan,
            icon: const Icon(Icons.document_scanner_outlined, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: theme.primary,
              foregroundColor: theme.onPrimary,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusRail extends StatelessWidget {
  const _StatusRail({
    required this.loyaltyDays,
    required this.streak,
    required this.scansLeft,
    required this.isPremium,
  });

  final int loyaltyDays;
  final int streak;
  final int scansLeft;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final items = <Widget>[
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
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            items[i],
            if (i != items.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _QuickActionRow extends StatelessWidget {
  const _QuickActionRow({required this.onScan, required this.onAlerts});

  final VoidCallback onScan;
  final VoidCallback? onAlerts;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickAction(
            icon: Icons.document_scanner_outlined,
            label: 'Nouveau scan',
            onTap: onScan,
          ),
        ),
        if (onAlerts != null) ...[
          const SizedBox(width: 10),
          Expanded(
            child: _QuickAction(
              icon: Icons.notifications_none_rounded,
              label: 'Mes alertes',
              onTap: onAlerts,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Material(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              children: [
                Icon(icon, color: theme.primary, size: 19),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.text,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: theme.muted,
                  size: 13,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: .3)),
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
        borderRadius: BorderRadius.circular(AppRadius.xxl),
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
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      theme.primary.withValues(alpha: .25),
                      theme.primary.withValues(alpha: .04),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: theme.primary.withValues(alpha: .35),
                  ),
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
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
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
            label: firstScan
                ? 'Scanner ma première facture'
                : 'Scanner une autre facture',
            tone: FaktButtonTone.primary,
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
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.primary.withValues(alpha: .18),
            theme.surface,
            theme.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        border: Border.all(color: theme.primary.withValues(alpha: .5)),
        boxShadow: [
          BoxShadow(
            color: theme.primary.withValues(alpha: .25),
            blurRadius: 36,
            spreadRadius: -8,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'ÉCONOMIE DÉTECTÉE',
                  style: TextStyle(
                    color: theme.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: theme.primary.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Icon(
                    Icons.auto_graph_rounded,
                    color: theme.primary,
                    size: 17,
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
                  style: TextStyle(
                    color: theme.text,
                    fontSize: 44,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.8,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '/ an',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: theme.muted,
                  ),
                ),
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
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onScan,
                    icon: const Icon(Icons.document_scanner_outlined, size: 18),
                    label: const Text('Scanner maintenant'),
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.primary,
                      foregroundColor: theme.onPrimary,
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ),
                if (savings > 0 && onShare != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Partager mes économies',
                    onPressed: onShare,
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    style: IconButton.styleFrom(
                      backgroundColor: theme.surfaceHigh,
                      foregroundColor: theme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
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
                      color: theme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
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
      borderRadius: BorderRadius.circular(AppRadius.xxl),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.premium.withValues(alpha: .22),
              theme.surface,
            ],
          ),
          borderRadius: BorderRadius.circular(AppRadius.xxl),
          border: Border.all(color: theme.premium.withValues(alpha: .55)),
          boxShadow: [
            BoxShadow(
              color: theme.premium.withValues(alpha: .25),
              blurRadius: 30,
              spreadRadius: -6,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.premium.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: theme.premium.withValues(alpha: .35),
                ),
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                color: theme.premium,
                size: 25,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Passe en mode automatique',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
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
      tone: FaktCardTone.premium,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          Icon(Icons.verified_rounded, color: theme.premium, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Premium est actif',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'Tout est débloqué. Continue à surveiller tes contrats.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.premium),
        ],
      ),
    );
  }
}

// ============================================================================
// Design system v2 : composants éditoriaux ajoutés pour la refonte.
// ============================================================================

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.badge = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(color: theme.border, width: 1),
            ),
            alignment: Alignment.center,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 18, color: theme.textSoft),
                if (badge > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: theme.danger,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontSize: 9,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateEyebrow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final now = DateTime.now();
    final months = [
      'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
    ];
    return Text(
      '${months[now.month - 1]} ${now.year}',
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: theme.muted2,
        letterSpacing: 1.6,
      ),
    );
  }
}

class _GreetingLine extends StatelessWidget {
  const _GreetingLine({required this.firstName});
  final String firstName;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return RichText(
      text: TextSpan(
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: theme.text,
          fontSize: 22,
          height: 1.22,
        ),
        children: [
          TextSpan(text: 'Bonjour $firstName, vous avez '),
          TextSpan(
            text: 'économisé',
            style: TextStyle(
              fontStyle: FontStyle.italic,
              color: theme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const TextSpan(text: '.'),
        ],
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      width: 48,
      color: context.faktTheme.border,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.hint});
  final String title;
  final String? hint;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: theme.muted2,
              letterSpacing: 1.6,
            ),
          ),
        ),
        if (hint != null)
          Text(
            hint!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: theme.muted2,
            ),
          ),
      ],
    );
  }
}

class _SpendingRow extends StatelessWidget {
  const _SpendingRow({
    required this.label,
    required this.annual,
    required this.ratio,
  });
  final String label;
  final double annual;
  final double ratio;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final annualText = annual >= 1000
        ? '${(annual / 1000).toStringAsFixed(1)} k€'
        : '${annual.toStringAsFixed(0)} €';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: theme.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$annualText / an',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: theme.text,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 4,
            color: theme.surfaceLow,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(color: theme.primary),
            ),
          ),
        ),
      ],
    );
  }
}

class _SpendingEmpty extends StatelessWidget {
  const _SpendingEmpty({required this.onScan});
  final VoidCallback onScan;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Pressable(
        onTap: onScan,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.surface,
            border: Border.all(color: theme.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.camera_alt_rounded, color: theme.primary, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Scanne ta première facture pour commencer.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: theme.textSoft,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: theme.muted2, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _PremiumCompactRow extends StatelessWidget {
  const _PremiumCompactRow({
    required this.savings,
    required this.onTap,
  });
  final int savings;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.surface,
          border: Border.all(color: theme.premium.withValues(alpha: .5)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.workspace_premium_rounded, color: theme.premium, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                savings > 0
                    ? 'Premium illimité — protège tes $savings € d’économie.'
                    : 'Premium — scans et alertes illimités.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: theme.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: theme.premium, size: 18),
          ],
        ),
      ),
    );
  }
}
