import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fakt/core/format/money.dart';
import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/core/widgets/fakt_brand.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/core/widgets/reveal.dart';
import 'package:fakt/core/widgets/skeleton.dart';
import 'package:fakt/features/price_watch/data/price_alerts_repository.dart';

/// Onglet Budget (v5) : centre de pilotage des économies.
///
/// Hiérarchie éditoriale :
/// 1. UN chiffre monumental (économies estimées) ; les autres repères restent
///    des chips compactes.
/// 2. L'ancre de conversion Premium (gratuit uniquement) : la surveillance
///    automatique est la promesse-maîtresse de l'abonnement.
/// 3. Les alertes qui méritent une action (cartes compactes, filtres en un
///    geste, entrée en cascade unique au chargement).
/// 4. Les repères détaillés sous un seul grand en-tête « Repères financiers ».
///
/// L'écran sert les deux modes : onglet intégré (Budget) et route autonome
/// « Centre d'alertes ».
class PriceAlertsScreen extends StatefulWidget {
  const PriceAlertsScreen({
    super.key,
    PriceAlertsRepository? repository,
    this.embedded = false,
    this.alertCount = 0,
    this.isPremium = false,
    this.onGoPremium,
  }) : _repo = repository;

  final PriceAlertsRepository? _repo;
  final bool embedded;
  final int alertCount;

  /// Statut d'abonnement : masque l'ancre de conversion quand actif.
  final bool isPremium;

  /// Ouvre le paywall. `null` (route standalone, tests) → aucune ancre.
  final VoidCallback? onGoPremium;

  @override
  State<PriceAlertsScreen> createState() => _PriceAlertsScreenState();
}

class _PriceAlertsScreenState extends State<PriceAlertsScreen> {
  late final PriceAlertsRepository _repo =
      widget._repo ?? PriceAlertsRepository();
  late Future<_HubData> _future;
  bool _unreadOnly = false;
  String? _selectedType;
  bool _markingAllRead = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_HubData> _load() async {
    final alerts = await _repo.list();
    final overview = await _repo.financialOverview();
    return _HubData(
      alerts: alerts,
      overview: overview,
      usedLegacyFeed: _repo.lastFeedUsedLegacy,
      alertFeedFailed: _repo.lastFeedFailed,
    );
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    await future;
  }

  Future<void> _dismiss(PriceAlert alert) async {
    await _repo.dismiss(alert.id);
    if (!mounted) return;
    if (!_repo.lastActionSucceeded) {
      _showActionFailure();
      return;
    }
    await _refresh();
  }

  Future<void> _markRead(PriceAlert alert) async {
    await _repo.markRead(alert.id);
    if (!mounted) return;
    if (!_repo.lastActionSucceeded) {
      _showActionFailure();
      return;
    }
    await _refresh();
  }

  Future<void> _markAllRead() async {
    if (_markingAllRead) return;
    setState(() => _markingAllRead = true);
    await _repo.markAllSeen();
    if (!mounted) return;
    setState(() => _markingAllRead = false);
    if (!_repo.lastActionSucceeded) {
      _showActionFailure();
      return;
    }
    await _refresh();
  }

  Future<void> _openAlert(PriceAlert alert) async {
    final destination = _safeDestination(alert.deepLink);
    if (destination == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cette destination n’est pas autorisée.')),
      );
      return;
    }

    // Les routes sont locales : l'utilisateur ne doit jamais être bloqué par
    // une mutation distante. L'état d'action sera retenté au prochain refresh.
    unawaited(_repo.action(alert.id));
    final uri = Uri.parse(destination);
    if (uri.path == '/alertes') {
      final type = uri.queryParameters['type'];
      if (type != null && type.isNotEmpty) {
        setState(() => _selectedType = type);
      }
      return;
    }
    await context.push(destination);
    if (mounted) await _refresh();
  }

  void _showActionFailure() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Action non enregistrée. Vérifie ta connexion puis réessaie.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final content = RefreshIndicator(
      onRefresh: _refresh,
      color: theme.primary,
      backgroundColor: theme.surfaceHigh,
      child: FutureBuilder<_HubData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingView();
          }
          final data = snapshot.data ?? const _HubData();
          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.maxWidth < 390
                  ? AppSpace.md
                  : AppSpace.lg;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  AppSpace.sm,
                  horizontal,
                  AppSpace.xxxl,
                ),
                children: _buildContentChildren(context, data),
              );
            },
          );
        },
      ),
    );

    if (widget.embedded) {
      // Structure alignée sur l'onglet Factures (référence) :
      // CustomScrollView + slivers, header inline dans le scroll (pas d'overlay).
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _refresh,
            color: theme.primary,
            backgroundColor: theme.surfaceHigh,
            child: FutureBuilder<_HubData>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const _LoadingView();
                }
                final data = snapshot.data ?? const _HubData();
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontal = constraints.maxWidth < 390
                        ? AppSpace.md
                        : AppSpace.lg;
                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            MediaQuery.paddingOf(context).top + 10,
                            horizontal,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            // Notifications gérées nativement par iOS : pas de bouton in-app.
                            child: const FaktBrandHeader(status: 'BUDGET'),
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            AppSpace.sm,
                            horizontal,
                            AppSpace.xxxl,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate(
                              _buildContentChildren(context, data),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Centre d’alertes')),
      body: content,
    );
  }

  List<Widget> _buildContentChildren(BuildContext context, _HubData data) {
    final unreadCount = data.alerts.where((a) => a.isUnread).length;
    final types = data.alerts.map((a) => a.type).toSet().toList()..sort();
    if (_selectedType != null && !types.contains(_selectedType)) {
      _selectedType = null;
    }

    final filtered = data.alerts.where((alert) {
      if (_unreadOnly && !alert.isUnread) return false;
      if (_selectedType != null && alert.type != _selectedType) return false;
      return true;
    }).toList();

    final hero = _BudgetHero(
      embedded: widget.embedded,
      unread: unreadCount,
      overview: data.overview,
      onScan: widget.embedded ? () => context.push('/scan') : null,
    );

    final premiumTeaser = _buildPremiumTeaser();
    final heading = _buildAlertsHeading(unreadCount, data.alerts.length);
    final filters = _buildFilters(data, unreadCount, types);

    return [
      ...staggered([hero, heading, filters]),
      const SizedBox(height: AppSpace.lg),
      _buildAlertsList(context, filtered, data),
      if (premiumTeaser != null) premiumTeaser,
      const SizedBox(height: AppSpace.xxxl),
      _FinancialSections(overview: data.overview),
    ];
  }

  Widget? _buildPremiumTeaser() {
    final onGoPremium = widget.onGoPremium;
    if (widget.isPremium || onGoPremium == null) return null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm),
      child: _PremiumTeaser(onGoPremium: onGoPremium),
    );
  }

  Widget _buildAlertsHeading(int unreadCount, int totalCount) {
    return _SectionHeader(
      eyebrow: 'Pilotage',
      title: widget.embedded ? 'À surveiller' : 'Alertes',
      subtitle: totalCount == 0
          ? null
          : '$unreadCount non lue${unreadCount > 1 ? 's' : ''} sur $totalCount',
      trailing: _markingAllRead && unreadCount > 0
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : unreadCount > 0
          ? TextButton.icon(
              onPressed: _markAllRead,
              icon: const Icon(Icons.done_all_rounded, size: 16),
              label: const Text('Tout lire'),
            )
          : null,
    );
  }

  Widget _buildFilters(_HubData data, int unreadCount, List<String> types) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.alerts.isNotEmpty)
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              _FilterChip(
                label: 'Toutes',
                selected: !_unreadOnly,
                onTap: () => setState(() => _unreadOnly = false),
              ),
              _FilterChip(
                label: 'Non lues ($unreadCount)',
                selected: _unreadOnly,
                onTap: () => setState(() => _unreadOnly = true),
              ),
              for (final type in types)
                _FilterChip(
                  label: _alertTypeLabel(type),
                  icon: _alertIcon(type),
                  selected: _selectedType == type,
                  onTap: () => setState(
                    () => _selectedType = _selectedType == type ? null : type,
                  ),
                ),
            ],
          ),
        if (data.usedLegacyFeed) ...[
          const SizedBox(height: AppSpace.md),
          _InfoNotice(
            title: 'Mode de compatibilité',
            message:
                'Le nouveau centre n’est pas encore disponible côté serveur. '
                'Les anciennes alertes de prix restent accessibles.',
          ),
        ],
        if (data.alertFeedFailed) ...[
          const SizedBox(height: AppSpace.md),
          _InfoNotice(
            title: 'Alertes temporairement indisponibles',
            message:
                'Les autres vues restent utilisables. Tire vers le bas pour réessayer.',
            action: TextButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAlertsList(
    BuildContext context,
    List<PriceAlert> filtered,
    _HubData data,
  ) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    Widget slotFor(PriceAlert alert, int index) {
      final card = _AlertCard(
        alert: alert,
        onDismiss: () => _dismiss(alert),
        onRead: alert.isUnread ? () => _markRead(alert) : null,
        onOpen: _safeDestination(alert.deepLink) == null
            ? null
            : () => _openAlert(alert),
      );
      if (index >= 3 || reduceMotion) return card;
      return FadeSlideIn(
        delay: Duration(milliseconds: 140 + 35 * index),
        duration: const Duration(milliseconds: 260),
        offset: 12,
        child: card,
      );
    }

    final slots = <Widget>[
      if (filtered.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.md),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      data.alerts.isEmpty
                          ? Icons.notifications_none_rounded
                          : Icons.filter_alt_off_rounded,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      data.alerts.isEmpty
                          ? 'Aucune alerte'
                          : 'Aucune alerte pour ce filtre',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.alerts.isEmpty
                          ? 'Les alertes générées à partir de tes données apparaîtront ici.'
                          : 'Modifie les filtres pour retrouver les autres alertes.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
      else
        for (var i = 0; i < filtered.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.md),
            child: slotFor(filtered[i], i),
          ),
    ];

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: slots,
    );
    if (reduceMotion) return column;

    return RepaintBoundary(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: Alignment.topLeft,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        ),
        child: KeyedSubtree(
          key: ValueKey(
            'alerts-$_unreadOnly-$_selectedType-${filtered.length}',
          ),
          child: column,
        ),
      ),
    );
  }
}

// ============================================================================
// Hero Budget
// ============================================================================

class _BudgetHero extends StatelessWidget {
  const _BudgetHero({
    required this.embedded,
    required this.unread,
    required this.overview,
    this.onScan,
  });

  final bool embedded;
  final int unread;
  final FinancialOverview overview;
  final VoidCallback? onScan;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final estimated = _eurTotal(overview.savings.estimatedByCurrency);
    final confirmed = _eurTotal(overview.savings.confirmedByCurrency);

    // Hero compact : titre + montant sur une ligne, chips réduits.
    return GlassPane(
      radius: AppRadius.xl,
      accent: theme.success,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              FaktGlyphBadge(
                size: 28,
                icon: embedded
                    ? Icons.account_balance_wallet_outlined
                    : Icons.notifications_active_outlined,
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  embedded
                      ? 'Ton budget'
                      : 'Alertes et repères',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              _CountUpHero(
                value: estimated.round(),
                size: 32,
                color: theme.success,
                suffix: '/an',
              ),
            ],
          ),
          if (embedded && onScan != null && estimated <= 0) ...[
            const SizedBox(height: AppSpace.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onScan,
                icon: const Icon(Icons.document_scanner_outlined, size: 16),
                label: const Text('Scanner ma première facture'),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.primary,
                  foregroundColor: theme.onPrimary,
                  minimumSize: const Size.fromHeight(40),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: AppSpace.sm),
            Row(
              children: [
                Expanded(
                  child: _HeroChipCompact(
                    icon: Icons.notifications_active_outlined,
                    value: '$unread',
                    label: 'à traiter',
                    color: unread > 0 ? theme.warning : theme.success,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HeroChipCompact(
                    icon: Icons.verified_outlined,
                    value: eurosSmart(confirmed),
                    label: 'confirmées',
                    color: theme.primary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CountUpHero extends StatelessWidget {
  const _CountUpHero({
    required this.value,
    required this.size,
    required this.color,
    this.suffix,
  });

  final int value;
  final double size;
  final Color color;
  final String? suffix;

  Widget _number(String v, double size, Color color, String? suffix) {
    return Text.rich(
      TextSpan(
        text: v,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w800,
          color: color,
          height: 1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        children: [
          TextSpan(
            text: '€',
            style: TextStyle(
              fontSize: size * 0.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          if (suffix != null)
            TextSpan(
              text: suffix,
              style: TextStyle(
                fontSize: size * 0.22,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return _number('$value', size, color, suffix);
    }
    return RepaintBoundary(
      child: TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: value),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => _number('$v', size, color, suffix),
      ),
    );
  }
}

double _eurTotal(Map<String, double> totals) => totals['EUR'] ?? 0;

class _HeroChip extends StatelessWidget {
  const _HeroChip({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: .32)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: theme.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: theme.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Version compacte du chip hero pour l'allègement visuel du Budget.
class _HeroChipCompact extends StatelessWidget {
  const _HeroChipCompact({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: .32)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: theme.text,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(fontSize: 10, color: theme.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Composants UI réutilisables
// ============================================================================

class _SubHeader extends StatelessWidget {
  const _SubHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      children: [
        Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: theme.primary,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: theme.muted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final color = selected ? theme.primary : theme.textSoft;
    return Pressable(
      onTap: onTap,
      scale: .96,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      semanticLabel: 'Filtrer : $label',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? theme.primary.withValues(alpha: .16)
              : theme.surfaceLow.withValues(alpha: .6),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected
                ? theme.primary.withValues(alpha: .5)
                : theme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.onDismiss,
    required this.onOpen,
    required this.onRead,
  });

  final PriceAlert alert;
  final VoidCallback onDismiss;
  final VoidCallback? onOpen;
  final VoidCallback? onRead;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final color = _alertColor(theme, alert.type);
    final date = alert.createdAt;
    final showDelta =
        alert.storage == AlertStorage.legacyPriceAlerts &&
        alert.deltaMonthly != 0;

    return Semantics(
      container: true,
      child: Pressable(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(theme.radii.lg),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FaktGlyphBadge(icon: _alertIcon(alert.type), size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AlertTitleRow(
                        title: alert.displayTitle,
                        isUnread: alert.isUnread,
                        theme: theme,
                      ),
                      if (showDelta)
                        _AlertDeltaRow(alert: alert, theme: theme)
                      else if (alert.displayBody.isNotEmpty)
                        _AlertBodyText(body: alert.displayBody, theme: theme),
                      const SizedBox(height: 10),
                      _AlertMetaRow(type: alert.type, date: date, color: color),
                      const SizedBox(height: 8),
                      _AlertActionsRow(
                        onOpen: onOpen,
                        onRead: onRead,
                        onDismiss: onDismiss,
                        deepLink: alert.deepLink,
                      ),
                    ],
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

class _AlertTitleRow extends StatelessWidget {
  const _AlertTitleRow({
    required this.title,
    required this.isUnread,
    required this.theme,
  });

  final String title;
  final bool isUnread;
  final FaktTheme theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        if (isUnread) ...[
          const SizedBox(width: 6),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: theme.success,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
  }
}

class _AlertDeltaRow extends StatelessWidget {
  const _AlertDeltaRow({required this.alert, required this.theme});

  final PriceAlert alert;
  final FaktTheme theme;

  @override
  Widget build(BuildContext context) {
    final isIncrease = alert.deltaMonthly > 0;
    final deltaColor = isIncrease ? theme.danger : theme.success;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                isIncrease
                    ? Icons.trending_up_rounded
                    : Icons.trending_down_rounded,
                size: 20,
                color: deltaColor,
              ),
              const SizedBox(width: 5),
              Text(
                '${alert.deltaMonthly >= 0 ? '+' : ''}'
                '${eurosSmart(alert.deltaMonthly)}/mois',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: deltaColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${eurosSmart(alert.previousMonthly)} → '
            '${eurosSmart(alert.currentMonthly)} par mois',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AlertBodyText extends StatelessWidget {
  const _AlertBodyText({required this.body, required this.theme});

  final String body;
  final FaktTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        body,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: theme.muted),
      ),
    );
  }
}

class _AlertMetaRow extends StatelessWidget {
  const _AlertMetaRow({
    required this.type,
    required this.date,
    required this.color,
  });

  final String type;
  final DateTime? date;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(
                label: Text(_alertTypeLabel(type)),
                visualDensity: VisualDensity.compact,
                backgroundColor: color.withValues(alpha: .10),
                side: BorderSide(color: color.withValues(alpha: .32)),
              ),
              if (date != null)
                Text(
                  _formatDate(context, date ?? DateTime.now()),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.muted2),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AlertActionsRow extends StatelessWidget {
  const _AlertActionsRow({
    required this.onOpen,
    required this.onRead,
    required this.onDismiss,
    required this.deepLink,
  });

  final VoidCallback? onOpen;
  final VoidCallback? onRead;
  final VoidCallback onDismiss;
  final String deepLink;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onOpen != null)
          _TinyFilledButton(
            onPressed: onOpen,
            label: _destinationLabel(deepLink),
          ),
        if (onRead != null) ...[
          const SizedBox(width: 6),
          Tooltip(
            message: 'Marquer comme lue',
            child: IconButton.outlined(
              onPressed: onRead,
              icon: const Icon(Icons.mark_email_read_outlined, size: 18),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
        const Spacer(),
        Tooltip(
          message: 'Ignorer',
          child: IconButton.outlined(
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
    );
  }
}

class _TinyFilledButton extends StatelessWidget {
  const _TinyFilledButton({required this.onPressed, required this.label});

  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: theme.primary,
        foregroundColor: theme.onPrimary,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
      ),
      child: Text(label),
    );
  }
}

// ============================================================================
// Sections financières
// ============================================================================

class _FinancialSections extends StatefulWidget {
  const _FinancialSections({required this.overview});

  final FinancialOverview overview;

  @override
  State<_FinancialSections> createState() => _FinancialSectionsState();
}

class _FinancialSectionsState extends State<_FinancialSections> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
            child: Row(
              children: [
                Expanded(
                  child: _SectionHeader(
                    eyebrow: 'Vue d’ensemble',
                    title: 'Repères financiers',
                    subtitle: _expanded
                        ? 'Des constats datés, sans extrapolation.'
                        : 'Afficher les échéances, économies et tendances.',
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: theme.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_expanded) ...[
          if (widget.overview.isPartiallyUnavailable) ...[
            const SizedBox(height: AppSpace.md),
            _InfoNotice(
              title: 'Données partielles',
              message:
                  'Une source est indisponible ou pas encore déployée. '
                  'Seules les données récupérées sont affichées.',
            ),
          ],
          const SizedBox(height: AppSpace.xl),
          _DeadlinesSection(
            deadlines: widget.overview.deadlines,
            available: widget.overview.billsAvailable,
          ),
          const SizedBox(height: AppSpace.xxl),
          _SavingsSection(
            summary: widget.overview.savings,
            estimatesAvailable: widget.overview.savingsActionsAvailable,
            confirmedAvailable: widget.overview.confirmedSavingsAvailable,
          ),
          const SizedBox(height: AppSpace.xxl),
          _PriceTrendsSection(
            trends: widget.overview.priceTrends,
            billsAvailable: widget.overview.billsAvailable,
            marketAvailable: widget.overview.marketHistoryAvailable,
          ),
        ],
      ],
    );
  }
}

class _DeadlinesSection extends StatelessWidget {
  const _DeadlinesSection({required this.deadlines, required this.available});

  final List<BillDeadline> deadlines;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final relevant =
        deadlines
            .where(
              (item) =>
                  !item.date.isBefore(today.subtract(const Duration(days: 30))),
            )
            .toList()
          ..sort((a, b) {
            final aOverdue = a.date.isBefore(today);
            final bOverdue = b.date.isBefore(today);
            if (aOverdue != bOverdue) return aOverdue ? 1 : -1;
            return aOverdue
                ? b.date.compareTo(a.date)
                : a.date.compareTo(b.date);
          });
    final visible = relevant.take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SubHeader(label: 'Échéances'),
        const SizedBox(height: AppSpace.md),
        if (!available)
          const _UnavailableCard(label: 'Factures indisponibles')
        else if (visible.isEmpty)
          const _NoDataCard(
            label: 'Aucune échéance datée dans tes factures récentes.',
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0) const Divider(indent: 18, endIndent: 18),
                  _DeadlineRow(deadline: visible[i], today: today),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _DeadlineRow extends StatelessWidget {
  const _DeadlineRow({required this.deadline, required this.today});

  final BillDeadline deadline;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final style = BillCategoryStyle.fromKey(deadline.category);
    final days = _dateOnly(deadline.date).difference(today).inDays;
    final overdue = days < 0;
    final timing = overdue
        ? 'Dépassée de ${-days} j'
        : days == 0
        ? 'Aujourd’hui'
        : 'Dans $days j';
    final accent = overdue ? theme.warning : style.color;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 42,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        deadline.kind == DeadlineKind.payment
                            ? 'Échéance de paiement'
                            : 'Fin d’engagement',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(timing),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: (overdue ? theme.warning : theme.success)
                          .withValues(alpha: .10),
                      side: BorderSide(
                        color: (overdue ? theme.warning : theme.success)
                            .withValues(alpha: .32),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${style.label}${deadline.provider == null ? '' : ' · ${deadline.provider}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.muted),
                ),
                const SizedBox(height: AppSpace.xs),
                Row(
                  children: [
                    Icon(Icons.event_rounded, size: 13, color: accent),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(context, deadline.date),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: theme.textSoft,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SavingsSection extends StatelessWidget {
  const _SavingsSection({
    required this.summary,
    required this.estimatesAvailable,
    required this.confirmedAvailable,
  });

  final SavingsSummary summary;
  final bool estimatesAvailable;
  final bool confirmedAvailable;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SubHeader(label: 'Économies'),
        const SizedBox(height: AppSpace.md),
        _SavingsJourneyCard(summary: summary),
        const SizedBox(height: AppSpace.sm),
        _SavingsTotalsCard(
          summary: summary,
          estimatesAvailable: estimatesAvailable,
          confirmedAvailable: confirmedAvailable,
        ),
      ],
    );
  }
}

class _SavingsJourneyCard extends StatelessWidget {
  const _SavingsJourneyCard({required this.summary});

  final SavingsSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final steps = <(IconData, String, Color)>[
      (
        Icons.search_rounded,
        '${summary.suggestedCount} repérée${summary.suggestedCount > 1 ? 's' : ''}',
        theme.success,
      ),
      (
        Icons.pending_actions_rounded,
        '${summary.inProgressCount} en cours',
        theme.warning,
      ),
      (
        Icons.task_alt_rounded,
        '${summary.completedCount} terminée${summary.completedCount > 1 ? 's' : ''}',
        theme.primary,
      ),
      (
        Icons.verified_rounded,
        '${summary.confirmedCount} confirmée${summary.confirmedCount > 1 ? 's' : ''}',
        theme.success,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suivi des actions',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Chaque opportunité passe par un suivi jusqu’à sa confirmation.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < steps.length; i++) ...[
                  if (i > 0) const Expanded(child: _JourneyConnector()),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: steps[i].$3.withValues(alpha: .14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: steps[i].$3.withValues(alpha: .4),
                            ),
                          ),
                          child: Icon(
                            steps[i].$1,
                            size: 16,
                            color: steps[i].$3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          steps[i].$2,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: theme.textSoft,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _JourneyConnector extends StatelessWidget {
  const _JourneyConnector();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Container(height: 2, color: theme.border),
    );
  }
}

class _SavingsTotalsCard extends StatelessWidget {
  const _SavingsTotalsCard({
    required this.summary,
    required this.estimatesAvailable,
    required this.confirmedAvailable,
  });

  final SavingsSummary summary;
  final bool estimatesAvailable;
  final bool confirmedAvailable;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _SavingsColumn(
                icon: Icons.lightbulb_outline_rounded,
                title: 'Estimées',
                color: theme.success,
                totals: summary.estimatedByCurrency,
                count: summary.estimatedCount,
                available: estimatesAvailable,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Container(width: 1, color: theme.border),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: _SavingsColumn(
                icon: Icons.verified_outlined,
                title: 'Confirmées',
                color: theme.primary,
                totals: summary.confirmedByCurrency,
                count: summary.confirmedCount,
                available: confirmedAvailable,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavingsColumn extends StatelessWidget {
  const _SavingsColumn({
    required this.icon,
    required this.title,
    required this.color,
    required this.totals,
    required this.count,
    required this.available,
  });

  final IconData icon;
  final String title;
  final Color color;
  final Map<String, double> totals;
  final int count;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!available)
          Text(
            'Source indisponible ou non déployée.',
            style: TextStyle(color: theme.warning, fontSize: 14, height: 1.35),
          )
        else if (totals.isEmpty)
          Text(
            'Aucun montant enregistré.',
            style: TextStyle(color: theme.muted, fontSize: 14, height: 1.35),
          )
        else
          for (final total in totals.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                _amount(total.value, total.key),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ),
        const SizedBox(height: 6),
        Text(
          '$count entrée${count > 1 ? 's' : ''}',
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}

class _PriceTrendsSection extends StatelessWidget {
  const _PriceTrendsSection({
    required this.trends,
    required this.billsAvailable,
    required this.marketAvailable,
  });

  final List<PriceTrend> trends;
  final bool billsAvailable;
  final bool marketAvailable;

  @override
  Widget build(BuildContext context) {
    final visible = trends.take(10).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SubHeader(label: 'Évolution des prix'),
        const SizedBox(height: AppSpace.md),
        if (!billsAvailable || !marketAvailable)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Text(
              [
                    if (!billsAvailable) 'factures',
                    if (!marketAvailable) 'historique marché',
                  ].join(' et ') +
                  ' indisponible${!billsAvailable && !marketAvailable ? 's' : ''}.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (visible.isEmpty)
          const _NoDataCard(
            label: 'Pas assez de prix datés pour afficher une évolution.',
          )
        else
          ...visible.map(
            (trend) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: _PriceTrendCard(trend: trend),
            ),
          ),
      ],
    );
  }
}

class _PriceTrendCard extends StatelessWidget {
  const _PriceTrendCard({required this.trend});

  final PriceTrend trend;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final style = BillCategoryStyle.fromKey(trend.category);
    final previous = trend.previous;
    final latest = trend.latest;
    final delta = trend.observedDelta;
    final up = (delta ?? 0) > 0;
    final deltaColor = delta == null
        ? theme.textSoft
        : up
        ? theme.danger
        : (delta < 0 ? theme.success : theme.textSoft);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            style.avatar(size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          style.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (previous != null)
                        Icon(
                          up
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                          size: 18,
                          color: deltaColor,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${trend.metric}${trend.regionCode == null ? '' : ' · ${trend.regionCode}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.muted),
                  ),
                  const SizedBox(height: 8),
                  if (previous == null)
                    Text(
                      _amount(latest.value, trend.currency, precise: true),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    )
                  else
                    Row(
                      children: [
                        Text(
                          _amount(
                            previous.value,
                            trend.currency,
                            precise: true,
                          ),
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(color: theme.muted2),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color: theme.muted2,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _amount(
                              latest.value,
                              trend.currency,
                              precise: true,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: theme.textSoft,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (previous != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${delta! >= 0 ? '+' : ''}'
                    '${_amount(delta, trend.currency, precise: true)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      color: deltaColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatDate(context, latest.date),
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.muted2),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// États de chargement et placeholders
// ============================================================================

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.lg,
        AppSpace.xxxl,
      ),
      children: [
        Skeleton(
          height: 226,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        const SizedBox(height: AppSpace.xl),
        Skeleton(
          height: 16,
          width: 210,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        const SizedBox(height: AppSpace.sm),
        Skeleton(height: 12, width: 150),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Skeleton(
              height: 30,
              width: 84,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            const SizedBox(width: AppSpace.sm),
            Skeleton(
              height: 30,
              width: 116,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            const SizedBox(width: AppSpace.sm),
            Skeleton(
              height: 30,
              width: 102,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        Skeleton(
          height: 176,
          borderRadius: BorderRadius.circular(theme.radii.lg),
        ),
        const SizedBox(height: AppSpace.md),
        Skeleton(
          height: 176,
          borderRadius: BorderRadius.circular(theme.radii.lg),
        ),
      ],
    );
  }
}

class _UnavailableCard extends StatelessWidget {
  const _UnavailableCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Text(
        '$label. Cette section sera remplie quand la source répondra.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _NoDataCard extends StatelessWidget {
  const _NoDataCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

// ============================================================================
// Modèles et utilitaires
// ============================================================================

class _HubData {
  final List<PriceAlert> alerts;
  final FinancialOverview overview;
  final bool usedLegacyFeed;
  final bool alertFeedFailed;

  const _HubData({
    this.alerts = const [],
    this.overview = const FinancialOverview(),
    this.usedLegacyFeed = false,
    this.alertFeedFailed = false,
  });
}

const _allowedPaths = {'/scan', '/premium', '/notifications', '/alertes'};

String? _safeDestination(String raw) {
  final value = raw.trim();
  if (!RegExp(
    r'^/(scan|alertes|premium|notifications)(\?[A-Za-z0-9_=&%.-]+)?$',
  ).hasMatch(value)) {
    return null;
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      uri.hasFragment ||
      !_allowedPaths.contains(uri.path)) {
    return null;
  }
  return uri.toString();
}

String _alertTypeLabel(String type) => switch (type) {
  'price_increase' => 'Hausse de prix',
  'savings_opportunity' => 'Économie possible',
  'contract_deadline' => 'Fin de contrat',
  'bill_expected' => 'Facture attendue',
  'monthly_digest' => 'Bilan périodique',
  'letter_followup' => 'Suivi de courrier',
  'quota_reset' => 'Quota renouvelé',
  _ => type.replaceAll('_', ' '),
};

IconData _alertIcon(String type) => switch (type) {
  'price_increase' => Icons.trending_up_rounded,
  'savings_opportunity' => Icons.savings_outlined,
  'contract_deadline' => Icons.event_busy_outlined,
  'bill_expected' => Icons.receipt_long_outlined,
  'monthly_digest' => Icons.insights_outlined,
  'letter_followup' => Icons.mark_email_unread_outlined,
  'quota_reset' => Icons.restart_alt_rounded,
  _ => Icons.notifications_none_rounded,
};

Color _alertColor(FaktTheme theme, String type) => switch (type) {
  'price_increase' => theme.danger,
  'savings_opportunity' => theme.success,
  'contract_deadline' => theme.warning,
  'monthly_digest' => theme.success,
  'quota_reset' => theme.premium,
  _ => theme.primary,
};

String _destinationLabel(String deepLink) {
  final path = Uri.tryParse(deepLink)?.path;
  return switch (path) {
    '/scan' => 'Scanner',
    '/premium' => 'Premium',
    '/notifications' => 'Notifications',
    _ => 'Traiter',
  };
}

String _formatDate(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatMediumDate(date.toLocal());

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _amount(double value, String currency, {bool precise = false}) {
  if (!precise && currency == 'EUR') return eurosSmart(value);
  final decimals = precise ? 5 : 2;
  var number = value.toStringAsFixed(decimals).replaceAll('.', ',');
  number = number.replaceFirst(RegExp(r',?0+$'), '');
  return currency == 'EUR' ? '$number €' : '$number $currency';
}

/// Section header utilitaire — remplace _SectionHeader supprimé.
class _SectionHeader extends StatelessWidget {
  final String? eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const _SectionHeader({
    this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (eyebrow != null)
            Text(
              eyebrow!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Teaser Premium sobre — remplace PremiumTeaserCard supprimé.
class _PremiumTeaser extends StatelessWidget {
  const _PremiumTeaser({required this.onGoPremium});
  final VoidCallback onGoPremium;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Card(
      child: InkWell(
        onTap: onGoPremium,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const FaktGlyphBadge(
                    size: 30,
                    icon: Icons.workspace_premium_rounded,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'La surveillance passe en automatique',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'En gratuit, Fakt compare quand tu scannes. Premium veille '
                'en continu et te prévient à chaque hausse.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Alertes à chaque hausse · scans et lettres illimités',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Notice d'information sobre — remplace FaktNotice supprimé.
class _InfoNotice extends StatelessWidget {
  const _InfoNotice({required this.title, required this.message, this.action});
  final String title;
  final String message;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(message, style: Theme.of(context).textTheme.bodySmall),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}
