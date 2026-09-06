import 'package:flutter/material.dart';

import 'package:fakt/features/home/core/theme/app_theme.dart';
import 'package:fakt/features/home/core/theme/bill_category_style.dart';
import 'package:fakt/features/home/core/widgets/fakt_brand.dart';
import 'package:fakt/features/home/core/widgets/fakt_ui.dart';
import 'package:fakt/features/home/core/widgets/glass_pane.dart';
import 'package:fakt/features/home/core/widgets/premium_teaser.dart';
import 'package:fakt/features/home/core/widgets/pressable.dart';
import 'package:fakt/features/home/core/widgets/reveal.dart';
import 'package:fakt/features/home/core/widgets/skeleton.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

/// Accueil Fakt — layout fintech utilitaire.
///
/// Hiérarchie recentrée sur l'efficacité :
/// 1. KPI principal (économies) en carte compacte, chiffre tabulaire,
///    CTA scan aligné à droite pour un accès immédiat sans rupture de flux.
/// 2. Métriques secondaires en grille 2×2 sobre (factures, série, quota,
///    fidélité) — lisibles d'un coup d'œil, pas de décor superflu.
/// 3. Actions rapides discrètes (alertes, partage) en chips outline.
/// 4. Dépenses annualisées en liste dense, barres minimales, montants
///    alignés à droite en chiffres tabulaires.
/// 5. Conversion Premium en fin de scroll, ton utilitaire (« ce que ça
///    débloque ») plutôt qu'émotionnel.
///
/// Palette : vert finance (#0A8754) comme primaire, neutres ardoise pour le
/// texte, fonds blancs/cassés. Pas de verre dépoli décoratif, pas de halo,
/// pas d'animation gratuite — chaque pixel sert la lecture ou l'action.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onGoPremium,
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
    final header = _UtilHeader(
      onAlerts: onAlerts,
      alertCount: alertCount,
      isPremium: isPremium,
    );
    final body = _content(context);

    if (embedded) {
      return SafeArea(
        top: true,
        bottom: false,
        child: Column(children: [header, Expanded(child: body)]),
      );
    }

    return Scaffold(
      appBar: PreferredSize(preferredSize: const Size.fromHeight(56), child: header),
      body: body,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _UtilScanFab(onPressed: onScan),
    );
  }

  Widget _content(BuildContext context) {
    final loading = summary == null;
    final savings = (summary?.totalSavings ?? 0).round();
    final bills = summary?.billCount ?? 0;
    final firstName = summary?.firstName ?? 'toi';
    final spending = summary?.spending.byCategory ?? const [];

    return RefreshIndicator(
      onRefresh: onRefresh ?? () async {},
      color: _kPrimary,
      backgroundColor: Colors.white,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 12, 16, embedded ? 120 : 32),
        children: staggered([
          // ── KPI principal ──────────────────────────────────────────────
          if (loading)
            loadFailed
                ? _UtilErrorCard(onRetry: onRefresh, detail: loadError, version: appVersion)
                : _UtilHeroSkeleton(version: appVersion)
          else
            _UtilKpiCard(
              firstName: firstName,
              savings: savings,
              bills: bills,
              onScan: onScan,
              partial: summary?.partial ?? false,
            ),

          // ── Métriques secondaires ──────────────────────────────────────
          if (!loading && !loadFailed) ...[
            const SizedBox(height: 16),
            _UtilMetricsGrid(
              bills: bills,
              streak: streak,
              scansLeft: scansLeft,
              loyaltyDays: loyaltyDays,
              isPremium: isPremium,
            ),
          ],

          // ── Actions rapides ────────────────────────────────────────────
          const SizedBox(height: 16),
          _UtilQuickActions(
            onAlerts: onAlerts,
            alertCount: alertCount,
            onShare: onShare,
            bills: bills,
          ),

          // ── Confidentialité (une ligne, pas un bloc) ───────────────────
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Données chiffrées · supprimables à tout moment',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: _kMuted),
            ),
          ),

          // ── Dépenses annualisées ───────────────────────────────────────
          const SizedBox(height: 24),
          _UtilSectionTitle(
            'Dépenses annualisées',
            hint: spending.isEmpty ? 'En attente de scans' : null,
          ),
          const SizedBox(height: 10),
          if (spending.isEmpty && !loading)
            _UtilSpendingEmpty(onScan: onScan)
          else if (!loading)
            ..._utilSpendingRows(spending),

          // ── Conversion Premium ─────────────────────────────────────────
          if (!isPremium) ...[
            const SizedBox(height: 28),
            _UtilPremiumCta(onTap: onGoPremium),
          ],
        ]),
      ),
    );
  }

  List<Widget> _utilSpendingRows(List<CategorySpending> spending) {
    final max = spending.fold<double>(0, (a, b) => a > b.annualizedEstimate ? a : b.annualizedEstimate);
    return spending.take(5).map((e) {
      final ratio = max > 0 ? (e.annualizedEstimate / max).clamp(0.04, 1.0).toDouble() : 0.08;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _UtilSpendingRow(style: _spendingStyle(e.category), annual: e.annualizedEstimate, ratio: ratio),
      );
    }).toList();
  }
}

BillCategoryStyle _spendingStyle(String key) => BillCategoryStyle.fromKey(
      switch (key) {
        'energie_electricite' => 'electricite',
        'energie_gaz' => 'gaz',
        _ => key,
      },
    );

// ============================================================================
// Palette fintech utilitaire
// ============================================================================

const _kPrimary = Color(0xFF0A8754); // vert finance
const _kPrimarySoft = Color(0xFFE8F5EE);
const _kText = Color(0xFF1B2A33);
const _kTextSoft = Color(0xFF4A5D68);
const _kMuted = Color(0xFF8C9BA5);
const _kBorder = Color(0xFFE2E8EC);
const _kSurface = Color(0xFFF7F9FA);
const _kWarning = Color(0xFFD97706);
const _kDanger = Color(0xFFDC2626);

// ============================================================================
// Header utilitaire
// ============================================================================

class _UtilHeader extends StatelessWidget {
  const _UtilHeader({required this.onAlerts, required this.alertCount, required this.isPremium});
  final VoidCallback? onAlerts;
  final int alertCount;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _kBorder)),
      ),
      child: Row(
        children: [
          const FaktLogo(size: 26),
          const Spacer(),
          if (isPremium)
            Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E6),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFFE5C76B)),
              ),
              child: const Text('PREMIUM',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF92740C), letterSpacing: .8)),
            ),
          IconButton(
            onPressed: onAlerts,
            icon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text('$alertCount', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
              child: const Icon(Icons.notifications_none_rounded, size: 22, color: _kTextSoft),
            ),
            tooltip: 'Alertes',
            splashRadius: 20,
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// KPI Card — le chiffre qui compte, compact et aligné
// ============================================================================

class _UtilKpiCard extends StatelessWidget {
  const _UtilKpiCard({
    required this.firstName,
    required this.savings,
    required this.bills,
    required this.onScan,
    this.partial = false,
  });

  final String firstName;
  final int savings;
  final int bills;
  final VoidCallback onScan;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bonjour $firstName',
            style: const TextStyle(fontSize: 14, color: _kMuted, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Économies réalisées',
                      style: const TextStyle(fontSize: 12, color: _kMuted, letterSpacing: .4),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$savings €',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: _kPrimary,
                        height: 1,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$bills factures analysées',
                      style: const TextStyle(fontSize: 12, color: _kTextSoft),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: onScan,
                icon: const Icon(Icons.document_scanner_outlined, size: 18),
                label: const Text('Scanner'),
                style: FilledButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          if (partial) ...[
            const SizedBox(height: 10),
            const Text(
              'Chiffres partiels — certaines sources n\'ont pas répondu.',
              style: TextStyle(fontSize: 11, color: _kWarning),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================================
// Grille de métriques secondaires
// ============================================================================

class _UtilMetricsGrid extends StatelessWidget {
  const _UtilMetricsGrid({
    required this.bills,
    required this.streak,
    required this.scansLeft,
    required this.loyaltyDays,
    required this.isPremium,
  });

  final int bills;
  final int streak;
  final int scansLeft;
  final int loyaltyDays;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final scanLabel = isPremium ? 'Illimités' : scansLeft < 0 ? '—' : '$scansLeft restants';
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.4,
      children: [
        _UtilMetricTile(icon: Icons.receipt_long_rounded, label: 'Factures', value: '$bills', color: _kPrimary),
        if (streak > 0)
          _UtilMetricTile(icon: Icons.local_fire_department_rounded, label: 'Série', value: '$streak j', color: _kWarning)
        else
          _UtilMetricTile(icon: Icons.trending_up_rounded, label: 'Objectif', value: 'En cours', color: _kMuted),
        _UtilMetricTile(icon: Icons.document_scanner_outlined, label: 'Scans', value: scanLabel, color: _kPrimary),
        if (loyaltyDays > 0)
          _UtilMetricTile(icon: Icons.loyalty_rounded, label: 'Membre', value: '$loyaltyDays j', color: const Color(0xFF92740C))
        else
          _UtilMetricTile(icon: Icons.shield_outlined, label: 'Statut', value: isPremium ? 'Premium' : 'Gratuit', color: _kMuted),
      ],
    );
  }
}

class _UtilMetricTile extends StatelessWidget {
  const _UtilMetricTile({required this.icon, required this.label, required this.value, required this.color});
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: _kMuted, letterSpacing: .3)),
                const SizedBox(height: 2),
                Text(value,
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: _kText, fontFeatures: const [FontFeature.tabularFigures()])),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Actions rapides (outline, compactes)
// ============================================================================

class _UtilQuickActions extends StatelessWidget {
  const _UtilQuickActions({required this.onAlerts, required this.onShare, required this.alertCount, required this.bills});
  final VoidCallback? onAlerts;
  final VoidCallback? onShare;
  final int alertCount;
  final int bills;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: _UtilActionChip(
          icon: Icons.notifications_none_rounded,
          label: 'Alertes',
          badge: alertCount,
          onTap: onAlerts,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _UtilActionChip(
          icon: Icons.ios_share_rounded,
          label: 'Partager',
          badge: 0,
          onTap: bills > 0 ? onShare : null,
        ),
      ),
    ]);
  }
}

class _UtilActionChip extends StatelessWidget {
  const _UtilActionChip({required this.icon, required this.label, required this.badge, this.onTap});
  final IconData icon;
  final String label;
  final int badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: Pressable(
        onTap: onTap,
        scale: .97,
        borderRadius: BorderRadius.circular(8),
        semanticLabel: label,
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _kBorder),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: enabled ? _kTextSoft : _kMuted),
                    const SizedBox(width: 6),
                    Text(label,
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600, color: enabled ? _kText : _kMuted)),
                  ],
                ),
              ),
              if (badge > 0)
                Positioned(
                  top: -3,
                  right: -3,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: _kDanger, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Titre de section
// ============================================================================

class _UtilSectionTitle extends StatelessWidget {
  const _UtilSectionTitle(this.title, {this.hint});
  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: _kTextSoft, letterSpacing: .6)),
        const Spacer(),
        if (hint != null)
          Text(hint!, style: const TextStyle(fontSize: 11, color: _kMuted)),
      ],
    );
  }
}

// ============================================================================
// Ligne de dépense — dense, tabulaire, barre minimale
// ============================================================================

class _UtilSpendingRow extends StatelessWidget {
  const _UtilSpendingRow({required this.style, required this.annual, required this.ratio});
  final BillCategoryStyle style;
  final double annual;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final annualText = annual >= 1000
        ? '${(annual / 1000).toStringAsFixed(1)} k€'
        : '${annual.toStringAsFixed(0)} €';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          style.avatar(size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(style.label,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600, color: _kText)),
                    ),
                    Text(annualText,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _kText,
                            fontFeatures: [FontFeature.tabularFigures()])),
                    const Text(' /an', style: TextStyle(fontSize: 11, color: _kMuted)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Container(
                    height: 3,
                    color: _kSurface,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: ratio,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: style.color),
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

class _UtilSpendingEmpty extends StatelessWidget {
  const _UtilSpendingEmpty({required this.onScan});
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onScan,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: _kPrimarySoft,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _kPrimary.withValues(alpha: .2)),
        ),
        child: const Row(
          children: [
            Icon(Icons.document_scanner_rounded, size: 18, color: _kPrimary),
            SizedBox(width: 10),
            Expanded(
              child: Text('Scanne ta première facture pour commencer.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _kPrimary)),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: _kPrimary),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Premium CTA — ton utilitaire
// ============================================================================

class _UtilPremiumCta extends StatelessWidget {
  const _UtilPremiumCta({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5C76B)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.workspace_premium_rounded, size: 20, color: Color(0xFF92740C)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Débloquer la surveillance continue',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kText)),
                  const SizedBox(height: 3),
                  Text('Alertes prix illimitées · historique complet · export comptable',
                      style: TextStyle(fontSize: 12, color: _kTextSoft, height: 1.35)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF92740C)),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// États skeleton / erreur
// ============================================================================

class _UtilHeroSkeleton extends StatelessWidget {
  const _UtilHeroSkeleton({this.version = ''});
  final String version;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Skeleton(width: 120, height: 12),
          const SizedBox(height: 16),
          const Skeleton(width: 160, height: 40),
          const SizedBox(height: 12),
          const Skeleton(width: 200, height: 10),
          const SizedBox(height: 16),
          const Skeleton(height: 48, borderRadius: BorderRadius.all(Radius.circular(8))),
          if (version.isNotEmpty) ...[
            const SizedBox(height: 12),
            Center(child: Text(version, style: const TextStyle(fontSize: 10, color: _kMuted))),
          ],
        ],
      ),
    );
  }
}

class _UtilErrorCard extends StatelessWidget {
  const _UtilErrorCard({required this.onRetry, this.detail, this.version = ''});
  final Future<void> Function()? onRetry;
  final String? detail;
  final String version;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cloud_off_rounded, size: 20, color: _kWarning),
              SizedBox(width: 8),
              Text('Chargement impossible',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kText)),
            ],
          ),
          const SizedBox(height: 8),
          Text('Vérifie ta connexion et réessaie.',
              style: TextStyle(fontSize: 13, color: _kTextSoft, height: 1.4)),
          if (detail != null && detail!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(detail!.length > 120 ? '${detail!.substring(0, 120)}…' : detail!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: _kMuted, height: 1.3)),
          ],
          if (version.isNotEmpty) ...[
            const SizedBox(height: 6),
            Center(child: Text(version, style: const TextStyle(fontSize: 10, color: _kMuted))),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onRetry == null ? null : () => onRetry!(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
              style: FilledButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// FAB scan (mode standalone)
// ============================================================================

class _UtilScanFab extends StatelessWidget {
  const _UtilScanFab({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Scanner une facture',
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.document_scanner_outlined, size: 20),
        label: const Text('Scan'),
        style: FilledButton.styleFrom(
          backgroundColor: _kPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(100, 52),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 2,
        ),
      ),
    );
  }
}