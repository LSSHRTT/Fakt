import 'package:flutter/material.dart';
import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/core/widgets/fakt_ui.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/core/widgets/skeleton.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

/// Accueil Fakt — « Bordereau ».
///
/// La page se lit comme un relevé : en-tête de document, sections numérotées,
/// chiffre imprimé à l'encre avec sceau, lignes à conducteurs pointillés,
/// total annuel au filet. Aucune carte flottante, aucune ombre douce.
///
/// L'action de scan n'est pas ici : elle vit dans le bandeau du pied de page
/// (`FaktNavBar`), à sa place définitive et toujours atteignable.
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
    final savings = (data?.totalSavings ?? 0).round();
    final failed = data == null && loadFailed;

    return Scaffold(
      backgroundColor: theme.canvas,
      body: RefreshIndicator(
        onRefresh: onRefresh ?? () async {},
        color: theme.primary,
        backgroundColor: theme.surface,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth < 390
                ? AppSpace.md
                : AppSpace.lg;
            final topInset = MediaQuery.paddingOf(context).top + 14;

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
                  sliver: SliverToBoxAdapter(
                    child: FaktScreenHeader(
                      title: 'Relevé de tes',
                      emphasis: 'économies',
                      eyebrow: 'Ton bordereau',
                      subtitle: _subtitle(data),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (savings > 0 && onShare != null)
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
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    AppSpace.lg,
                    horizontal,
                    embedded ? 132 : AppSpace.xxl,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      if (data == null)
                        failed
                            ? _ErrorBlock(
                                onRetry: onRefresh,
                                detail: loadError,
                              )
                            : const _SkeletonBlock()
                      else ...[
                        FaktSectionHeader(
                          index: '01',
                          title: 'Total des économies',
                          trailing: Text(
                            '12 mois',
                            style: context.mono(
                              size: 9,
                              caps: true,
                              color: theme.muted,
                            ),
                          ),
                        ),
                        _Figure(
                          savings: savings,
                          partial: data.partial,
                        ),
                        const SizedBox(height: AppSpace.xs),
                        _Reps(
                          bills: data.billCount,
                          streak: streak,
                          scansLeft: scansLeft,
                          isPremium: isPremium,
                        ),
                        const SizedBox(height: AppSpace.xl),
                        FaktSectionHeader(
                          index: '02',
                          title: 'Dépenses annualisées',
                          trailing: data.spending.byCategory.isEmpty
                              ? null
                              : FaktCountUpText(
                                  value: data.spending.totalAnnualized,
                                  suffix: ' €',
                                  style: context.mono(
                                    size: 12,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                        ),
                        const SizedBox(height: AppSpace.xs),
                        if (data.spending.byCategory.isEmpty)
                          _SpendingEmpty(onScan: onScan)
                        else ...[
                          ..._spendingRows(context, data.spending.byCategory),
                          _TotalLine(
                            total: data.spending.totalAnnualized,
                            count: data.spending.byCategory.length,
                          ),
                        ],
                        if (!isPremium) ...[
                          const SizedBox(height: AppSpace.xl),
                          FaktSectionHeader(
                            index: '03',
                            title: 'Surveillance',
                            trailing: Text(
                              'Premium',
                              style: context.mono(
                                size: 9,
                                caps: true,
                                color: theme.premium,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          _PremiumBlock(onTap: onGoPremium),
                        ],
                        if (onStockScan != null) ...[
                          const SizedBox(height: AppSpace.md),
                          Pressable(
                            onTap: onStockScan,
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                            semanticLabel: 'Scanner un produit',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Text(
                                    'SCANNER UN PRODUIT (STOCK)',
                                    style: context.mono(
                                      size: 9.5,
                                      weight: FontWeight.w700,
                                      caps: true,
                                      color: theme.textSoft,
                                    ),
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
                        const SizedBox(height: AppSpace.xl),
                        _FootNote(appVersion: appVersion),
                      ],
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _subtitle(DashboardSummary? data) {
    final name = (data?.firstName ?? '').trim();
    final bills = data?.billCount ?? 0;
    final head = name.isEmpty ? 'Ton compte' : name;
    return '$head · $bills facture${bills > 1 ? 's' : ''}';
  }

  List<Widget> _spendingRows(BuildContext context, List<CategorySpending> list) {
    final max = list.fold<double>(
      0,
      (a, b) => a > b.annualizedEstimate ? a : b.annualizedEstimate,
    );
    return list.take(5).map((e) {
      final ratio = max > 0
          ? (e.annualizedEstimate / max).clamp(0.04, 1.0).toDouble()
          : 0.04;
      return FaktLine(
        label: _label(e.category),
        value: e.annualizedEstimate >= 1000
            ? (e.annualizedEstimate / 1000).toStringAsFixed(1).replaceAll('.', ',')
            : e.annualizedEstimate.toStringAsFixed(0),
        unit: e.annualizedEstimate >= 1000 ? 'k€' : '€',
        note: '${e.count} pièce${e.count > 1 ? 's' : ''} · annualisé',
        detail: _Measure(ratio: ratio),
      );
    }).toList();
  }

  String _label(String key) => BillCategoryStyle.fromKey(switch (key) {
    'energie_electricite' => 'electricite',
    'energie_gaz' => 'gaz',
    _ => key,
  }).label;
}

// ---------------------------------------------------------------------------
// En-tête, chiffre, repères
// ---------------------------------------------------------------------------

class _Figure extends StatelessWidget {
  const _Figure({
    required this.savings,
    required this.partial,
  });

  final int savings;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final perMonth = savings > 0 ? (savings / 12).round() : 0;

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FaktHeroNumber.count(countTo: savings, size: 76),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: savings > 0
                            ? 'soit ${FaktCountUpText.formatNumber(perMonth)} € / mois'
                            : 'aucune économie enregistrée',
                        style: context.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          caps: true,
                          color: theme.primary,
                        ),
                      ),
                      TextSpan(
                        text: savings > 0
                            ? '  ·  constaté sur tes factures'
                            : '  ·  scanne ta première facture',
                        style: context.mono(
                          size: 9.5,
                          caps: true,
                          color: theme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (partial) ...[
                  const SizedBox(height: 8),
                  Text(
                    'CHIFFRES PARTIELS — CERTAINES SOURCES N’ONT PAS RÉPONDU',
                    style: context.mono(
                      size: 9,
                      weight: FontWeight.w700,
                      caps: true,
                      color: theme.warning,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (savings > 0) const FaktStamp(size: 66),
        ],
      ),
    );
  }
}

class _Reps extends StatelessWidget {
  const _Reps({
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
    final scans = isPremium ? '∞' : (scansLeft < 0 ? '—' : '$scansLeft');

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.border),
          bottom: BorderSide(color: theme.border),
        ),
      ),
      child: Row(
        children: [
          _Rep(value: '$bills', label: 'factures analysées'),
          _RepDivider(),
          _Rep(value: streak > 0 ? '$streak j' : '—', label: 'série'),
          _RepDivider(),
          _Rep(value: scans, label: 'scans restants', last: true),
        ],
      ),
    );
  }
}

class _Rep extends StatelessWidget {
  const _Rep({required this.value, required this.label, this.last = false});

  final String value;
  final String label;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          last ? 12 : 0,
          11,
          0,
          11,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.mono(size: 16, weight: FontWeight.w500),
            ),
            const SizedBox(height: 5),
            Text(
              label.toUpperCase(),
              maxLines: 2,
              style: context.mono(
                size: 8.5,
                caps: true,
                color: theme.muted,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RepDivider extends StatelessWidget {
  const _RepDivider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 34, color: context.faktTheme.border);
}

// ---------------------------------------------------------------------------
// Mesure, total
// ---------------------------------------------------------------------------

/// Mesure imprimée : un segment vert sur une règle, pas une barre arrondie.
class _Measure extends StatelessWidget {
  const _Measure({required this.ratio});

  final double ratio;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final reduce = context.faktReduceMotion;

    return Padding(
      padding: const EdgeInsets.only(top: 3, bottom: 9),
      child: SizedBox(
        height: 3,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: ratio),
          duration: reduce ? Duration.zero : AppMotion.entrance,
          curve: AppMotion.enter,
          builder: (context, v, _) {
            final filled = (v.clamp(0.0, 1.0) * 100).round();
            return Row(
              children: [
                if (filled > 0)
                  Expanded(
                    flex: filled,
                    child: ColoredBox(color: theme.primary),
                  ),
                if (filled < 100)
                  Expanded(
                    flex: 100 - filled,
                    child: ColoredBox(color: theme.border),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TotalLine extends StatelessWidget {
  const _TotalLine({required this.total, required this.count});

  final double total;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Text(
            'TOTAL ANNUEL · $count POSTE${count > 1 ? 'S' : ''}',
            style: context.mono(
              size: 9.5,
              weight: FontWeight.w700,
              caps: true,
              color: theme.textSoft,
            ),
          ),
          const Spacer(),
          Text(
            '${FaktCountUpText.formatNumber(total)} €',
            style: context.mono(size: 14, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Blocs
// ---------------------------------------------------------------------------

class _SpendingEmpty extends StatelessWidget {
  const _SpendingEmpty({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Pressable(
      onTap: onScan,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      semanticLabel: 'Scanner ma première facture',
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(border: Border.all(color: theme.border)),
        child: Row(
          children: [
            Icon(Icons.add_rounded, size: 16, color: theme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'SCAN TA PREMIÈRE FACTURE POUR VOIR OÙ PART TON ARGENT',
                style: context.mono(
                  size: 9.5,
                  weight: FontWeight.w700,
                  caps: true,
                  color: theme.textSoft,
                  height: 1.4,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 14, color: theme.primary),
          ],
        ),
      ),
    );
  }
}

class _PremiumBlock extends StatelessWidget {
  const _PremiumBlock({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return GlassPane(
      accent: theme.premium,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HORS ABONNEMENT · 29 € / AN',
            style: context.mono(
              size: 9,
              weight: FontWeight.w700,
              caps: true,
              color: theme.premium,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Chaque hausse de prix est détectée et vérifiée pour toi. '
            'Historique complet, export comptable, lettres illimitées.',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: theme.textSoft,
            ),
          ),
          const SizedBox(height: 14),
          FaktButton(
            label: 'Activer la surveillance',
            tone: FaktButtonTone.premium,
            onPressed: onTap,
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
          'DONNÉES CHIFFRÉES · SUPPRIMABLES À TOUT MOMENT',
          textAlign: TextAlign.center,
          style: context.mono(
            size: 8.5,
            caps: true,
            color: theme.muted2,
            height: 1.6,
          ),
        ),
        if (appVersion.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            appVersion,
            style: context.mono(size: 8.5, caps: true, color: theme.muted2),
          ),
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
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Skeleton(width: 130, height: 9),
          SizedBox(height: AppSpace.md),
          Skeleton(width: 210, height: 58),
          SizedBox(height: AppSpace.md),
          Skeleton(width: 240, height: 9),
          SizedBox(height: AppSpace.xl),
          Skeleton(height: 34),
          SizedBox(height: AppSpace.md),
          Skeleton(height: 34),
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
                  style: context.mono(size: 9, color: theme.muted2),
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
