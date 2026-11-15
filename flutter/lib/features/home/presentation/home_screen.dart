import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/core/widgets/fakt_ui.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/core/widgets/provider_logo.dart';
import 'package:fakt/core/widgets/skeleton.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

/// Accueil Fakt — direction v6 « Nuit / Brume ».
///
/// La page raconte une seule chose, dans cet ordre : **combien tu as économisé**
/// (rouleau de chiffres, seul élément monumental de l'écran), ce que tu as
/// scanné (trois repères), où part ton argent (lignes de dépense à marque
/// fournisseur et mesure de teinte), puis l'ancre Premium.
///
/// Trois règles tenues ici :
/// - **rien n'est inventé** : chaque montant vient de `savings_actions` ou des
///   factures ; pas de tendance ni de « vs marché » sans donnée réelle ;
/// - **une teinte = une famille** : la couleur d'une ligne est celle de sa
///   catégorie, jamais décorative ;
/// - le scan ne vit pas ici : il est dans la pastille du dock (`FaktNavBar`).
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
    final data = summary;
    final savings = (data?.totalSavings ?? 0).toDouble();
    final failed = data == null && loadFailed;

    return Scaffold(
      backgroundColor: theme.canvas,
      body: FaktBackground(
        child: RefreshIndicator(
          onRefresh: onRefresh ?? () async {},
          color: theme.primary,
          backgroundColor: theme.surface,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.maxWidth < 390
                  ? AppSpace.md
                  : AppSpace.lg;
              final topInset = MediaQuery.paddingOf(context).top + 12;

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      topInset,
                      horizontal,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(child: _header(context, data)),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      AppSpace.lg,
                      horizontal,
                      embedded ? 164 : AppSpace.xxl,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(
                        _content(context, data, failed, savings),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // En-tête
  // -------------------------------------------------------------------------

  Widget _header(BuildContext context, DashboardSummary? data) {
    final theme = context.faktTheme;
    final name = (data?.firstName ?? '').trim();
    final bills = data?.billCount ?? 0;

    return FaktScreenHeader(
      eyebrow: 'Bonjour',
      title: name.isEmpty ? 'Ton compte' : name,
      subtitle: bills == 0
          ? 'Aucune facture pour le moment'
          : '$bills facture${bills > 1 ? 's' : ''} analysée${bills > 1 ? 's' : ''}',
      leading: _Avatar(initial: name.isEmpty ? '€' : name.substring(0, 1)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if ((data?.totalSavings ?? 0) > 0 && onShare != null)
            IconButton(
              onPressed: onShare,
              tooltip: 'Partager mes économies',
              icon: Icon(
                Icons.ios_share_rounded,
                size: 20,
                color: theme.textSoft,
              ),
            ),
          IconButton(
            onPressed: onAlerts,
            tooltip: 'Alertes',
            icon: Badge(
              isLabelVisible: alertCount > 0,
              backgroundColor: theme.danger,
              textColor: AppColors.white,
              label: Text(
                '$alertCount',
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                size: 21,
                color: theme.textSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Contenu
  // -------------------------------------------------------------------------

  List<Widget> _content(
    BuildContext context,
    DashboardSummary? data,
    bool failed,
    double savings,
  ) {
    final theme = context.faktTheme;

    if (data == null) {
      return [
        const SizedBox(height: AppSpace.lg),
        if (failed)
          _ErrorBlock(onRetry: onRefresh, detail: loadError)
        else
          const _SkeletonBlock(),
      ];
    }

    final spending = data.spending;
    final emptySpending = spending.byCategory.isEmpty;

    return [
      _Hero(
        savings: savings,
        bills: data.billCount,
        streak: streak,
        partial: data.partial,
      ),
      const SizedBox(height: AppSpace.lg),
      Row(
        children: [
          Expanded(
            child: FaktRepTile(
              value: '${data.billCount}',
              label: 'factures analysées',
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          Expanded(
            child: FaktRepTile(
              value: streak > 0 ? '$streak j' : '—',
              label: 'série',
              tone: streak > 0 ? theme.amber : null,
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          Expanded(
            child: FaktRepTile(
              value: isPremium ? '∞' : (scansLeft < 0 ? '—' : '$scansLeft'),
              label: 'scans restants',
              tone: !isPremium && scansLeft == 0 ? theme.coral : null,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpace.lg),
      FaktCard(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.md,
          AppSpace.md,
          AppSpace.md,
          AppSpace.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FaktSectionHeader(
              title: 'Tes dépenses',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FaktMoney(spending.totalAnnualized, size: 15, cents: false),
                  const SizedBox(width: 4),
                  Text(
                    '/ an',
                    style: context.mono(size: 11.5, color: theme.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            if (emptySpending)
              _EmptySpending(onScan: onScan)
            else ...[
              ..._spendingRows(context, spending.byCategory),
              _TotalLine(total: spending.totalAnnualized),
            ],
          ],
        ),
      ),
      if (!isPremium) ...[
        const SizedBox(height: AppSpace.lg),
        _PremiumAnchor(onTap: onGoPremium),
      ],
      if (onStockScan != null) ...[
        const SizedBox(height: AppSpace.sm),
        Pressable(
          onTap: onStockScan,
          borderRadius: BorderRadius.circular(AppRadius.xs),
          semanticLabel: 'Scanner un produit du stock',
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 16,
                  color: theme.muted,
                ),
                const SizedBox(width: 9),
                Text(
                  'Scanner un produit du stock',
                  style: context.mono(size: 12.5, color: theme.textSoft),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: theme.textSoft,
                ),
              ],
            ),
          ),
        ),
      ],
      const SizedBox(height: AppSpace.xxl),
      _FootNote(appVersion: appVersion),
    ];
  }

  List<Widget> _spendingRows(
    BuildContext context,
    List<CategorySpending> list,
  ) {
    final theme = context.faktTheme;
    final max = list.fold<double>(
      0,
      (a, b) => a > b.annualizedEstimate ? a : b.annualizedEstimate,
    );

    return list.take(5).map((e) {
      final style = BillCategoryStyle.fromKey(e.category);
      final hue = style.hueColor(theme);
      final ratio = max > 0
          ? (e.annualizedEstimate / max).clamp(0.06, 1.0).toDouble()
          : 0.06;
      final parts = e.count > 1 ? 'factures' : 'facture';

      return FaktLine(
        leading: ProviderLogo(
          providerName: e.providerName,
          size: 38,
          categoryIcon: style.icon,
          categoryHue: hue,
        ),
        label: style.label,
        note: e.providerName == null
            ? '${e.count} $parts · annualisé'
            : '${e.providerName} · ${e.count} $parts',
        amount: e.annualizedEstimate,
        cents: false,
        detail: _Measure(ratio: ratio, color: hue),
      );
    }).toList();
  }
}

// ---------------------------------------------------------------------------
// Pièces de l'Accueil
// ---------------------------------------------------------------------------

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: theme.primary.withValues(alpha: theme.isDark ? .16 : .12),
        border: Border.all(color: theme.primary.withValues(alpha: .28)),
      ),
      child: Text(
        initial.toUpperCase(),
        style: context.mono(
          size: 14,
          weight: FontWeight.w800,
          color: theme.primary,
          height: 1,
        ),
      ),
    );
  }
}

/// Le chiffre monumental et ce qui le qualifie — rien de plus.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.savings,
    required this.bills,
    required this.streak,
    required this.partial,
  });

  final double savings;
  final int bills;
  final int streak;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final perMonth = savings > 0 ? (savings / 12).round() : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.savings_outlined, size: 14, color: theme.primary),
            const SizedBox(width: 6),
            Text(
              'Économies réalisées',
              style: context.mono(size: 12.5, color: theme.muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FaktMoneyHero(amount: savings, size: 86),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            if (savings > 0)
              FaktChip(
                label: 'soit ${FaktMoney.group(perMonth)} € par mois',
                tone: FaktChipTone.trend,
                icon: Icons.arrow_upward_rounded,
              ),
            if (bills > 0)
              FaktChip(
                label:
                    '$bills facture${bills > 1 ? 's' : ''} suivie${bills > 1 ? 's' : ''}',
                dot: theme.teal,
              ),
            if (streak > 0)
              FaktChip(label: '$streak jours de suite', dot: theme.amber),
            if (partial)
              FaktChip(label: 'chiffres partiels', dot: theme.coral),
          ],
        ),
      ],
    );
  }
}

/// Mesure d'une ligne de dépense : une barre arrondie, dégradée dans sa teinte.
class _Measure extends StatelessWidget {
  const _Measure({required this.ratio, required this.color});

  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final reduce = context.faktReduceMotion;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          height: 5,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: ratio),
            duration: reduce ? Duration.zero : AppMotion.entrance,
            curve: AppMotion.enter,
            builder: (context, v, _) {
              final filled = (v.clamp(0.0, 1.0) * 100).round();
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (filled > 0)
                    Expanded(
                      flex: filled,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              color,
                              Color.lerp(color, AppColors.black, .22)!,
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (filled < 100)
                    Expanded(
                      flex: 100 - filled,
                      child: ColoredBox(
                        color: theme.isDark
                            ? Colors.white.withValues(alpha: .07)
                            : theme.border.withValues(alpha: .7),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TotalLine extends StatelessWidget {
  const _TotalLine({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.border)),
      ),
      child: Row(
        children: [
          Text(
            'Total annualisé',
            style: context.mono(size: 12.5, color: theme.textSoft),
          ),
          const Spacer(),
          FaktMoney(total, size: 15, cents: false),
        ],
      ),
    );
  }
}

class _EmptySpending extends StatelessWidget {
  const _EmptySpending({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Pressable(
      onTap: onScan,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      semanticLabel: 'Scanner ma première facture',
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: theme.primary.withValues(alpha: theme.isDark ? .08 : .06),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: theme.primary.withValues(alpha: .22)),
        ),
        child: Row(
          children: [
            Icon(Icons.add_rounded, size: 18, color: theme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Scanne ta première facture pour voir où part ton argent.',
                style: context.mono(
                  size: 12.5,
                  color: theme.textSoft,
                  height: 1.4,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 15, color: theme.primary),
          ],
        ),
      ),
    );
  }
}

/// Ancre Premium : l'ambre n'apparaît nulle part ailleurs sur cet écran.
class _PremiumAnchor extends StatelessWidget {
  const _PremiumAnchor({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return FaktCard(
      tone: FaktCardTone.premium,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PremiumBadge(),
              const Spacer(),
              FaktMoney(29, size: 13, cents: false, color: theme.premium),
              const SizedBox(width: 4),
              Text(
                'par an',
                style: context.mono(size: 11, color: theme.muted),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text('Surveillance continue', style: context.faktTitle(size: 19)),
          const SizedBox(height: 5),
          Text(
            'Chaque hausse de prix est détectée et vérifiée pour toi.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.sm),
          const _Benefit('Détection et vérification de chaque hausse'),
          const _Benefit('Historique complet et export comptable'),
          const _Benefit('Lettres de résiliation illimitées'),
          const SizedBox(height: AppSpace.md),
          FaktButton(
            label: 'Activer la surveillance',
            tone: FaktButtonTone.premium,
            icon: Icons.shield_outlined,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.check_rounded, size: 14, color: theme.premium),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              style: context.mono(
                size: 12.5,
                color: theme.textSoft,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FootNote extends StatelessWidget {
  const _FootNote({required this.appVersion});

  final String appVersion;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      children: [
        Text(
          'Tes données sont chiffrées et supprimables à tout moment.',
          textAlign: TextAlign.center,
          style: context.mono(size: 11.5, color: theme.muted, height: 1.5),
        ),
        if (appVersion.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(appVersion, style: context.mono(size: 10, color: theme.muted2)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// États
// ---------------------------------------------------------------------------

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: 118, height: 11),
          SizedBox(height: AppSpace.md),
          Skeleton(width: 214, height: 64),
          SizedBox(height: AppSpace.md),
          Skeleton(width: 240, height: 26),
          SizedBox(height: AppSpace.lg),
          Skeleton(height: 84),
          SizedBox(height: AppSpace.xs),
          Skeleton(height: 44),
        ],
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.onRetry, this.detail});

  final Future<void> Function()? onRetry;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final shown = detail == null
        ? null
        : (detail!.length > 120 ? '${detail!.substring(0, 120)}…' : detail!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FaktNotice(
          tone: FaktNoticeTone.warning,
          title: 'Impossible de charger ton relevé',
          message: 'Vérifie ta connexion, puis réessaie.',
          action: shown == null
              ? null
              : Text(
                  shown,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.mono(size: 10, color: theme.muted2),
                ),
        ),
        const SizedBox(height: AppSpace.md),
        FaktButton.secondary(
          label: 'Réessayer',
          icon: Icons.refresh_rounded,
          onPressed: onRetry == null ? null : () => onRetry!(),
        ),
      ],
    );
  }
}
