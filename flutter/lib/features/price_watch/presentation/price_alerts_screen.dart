import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/premium_teaser.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/reveal.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/price_alerts_repository.dart';

/// Onglet Budget (v5) : le centre de pilotage des économies.
/// Hiérarchie éditoriale volontairement asymétrique —
/// 1. UN chiffre monumental (économies estimées, FaktHeroNumber) ; les autres
///    repères (« à traiter », « confirmées ») restent des chips compactes,
/// 2. l'ancre de conversion Premium (gratuit uniquement) : la surveillance
///    automatique est la promesse-maîtresse de l'abonnement,
/// 3. les alertes qui méritent une action (cartes compactes, filtres en un
///    geste, entrée en cascade unique au chargement),
/// 4. les repères détaillés sous un seul grand en-tête « Repères financiers »
///    (échéances sectionnées, économies en deux colonnes, tendances).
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

  /// Ouvre le paywall. `null` (route standalone « Centre d'alertes »,
  /// tests) → aucune ancre de conversion affichée.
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
    final alertsFuture = _repo.list();
    final overviewFuture = _repo.financialOverview();
    final alerts = await alertsFuture;
    final overview = await overviewFuture;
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
    final content = FaktBackground(
        tone: FaktBackgroundTone.calm,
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
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      AppSpace.sm,
                      horizontal,
                      AppSpace.xxxl,
                    ),
                    children: _contentChildren(context, data),
                  );
                },
              );
            },
          ),
        ),
      );

    if (widget.embedded) {
      return SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            FaktBrandHeader(
              status: 'BUDGET',
              onAction: () => context.push('/notifications'),
              actionIcon: Icons.notifications_none_rounded,
              actionTooltip: 'Notifications',
              badge: widget.alertCount,
            ),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Centre d’alertes')),
      body: content,
    );
  }

  /// Construit la liste des enfants du ListView : l'entrée en cascade
  /// [hero → en-tête alertes → filtres → 3 premières cartes] n'a lieu qu'une
  /// fois par chargement de données (jamais au scroll — les FadeSlideIn sont
  /// reconstruits uniquement quand la donnée change).
  List<Widget> _contentChildren(BuildContext context, _HubData data) {
    final unread = data.alerts
        .where((alert) => alert.isUnread)
        .length;
    final types = data.alerts.map((alert) => alert.type).toSet().toList()
      ..sort();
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
      unread: unread,
      overview: data.overview,
    );

    // Ancre de conversion : la promesse-maîtresse de Premium est la
    // surveillance automatique — c'est exactement le sujet de cet onglet.
    final onGoPremium = widget.onGoPremium;
    final premiumTeaser = !widget.isPremium && onGoPremium != null
        ? Padding(
            padding: const EdgeInsets.only(top: AppSpace.sm),
            child: PremiumTeaserCard(
              headline: 'La surveillance passe en automatique',
              subtitle:
                  'En gratuit, Fakt compare quand tu scannes. Premium veille '
                  'en continu et te prévient à chaque hausse.',
              benefits: const [
                'Alertes à chaque hausse de prix',
                'Scans et lettres illimités',
                'Historique re-consultable à volonté',
              ],
              onTap: onGoPremium,
            ),
          )
        : null;

    final heading = FaktSectionHeader(
      eyebrow: 'Pilotage',
      title: widget.embedded ? 'À surveiller' : 'Alertes',
      subtitle: data.alerts.isEmpty
          ? null
          : '$unread non lue${unread > 1 ? 's' : ''} sur ${data.alerts.length}',
      trailing: _markingAllRead && unread > 0
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : unread > 0
              ? TextButton.icon(
                  onPressed: _markAllRead,
                  icon: const Icon(Icons.done_all_rounded, size: 16),
                  label: const Text('Tout lire'),
                )
              : null,
    );

    final filters = Column(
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
                label: 'Non lues ($unread)',
                selected: _unreadOnly,
                onTap: () => setState(() => _unreadOnly = true),
              ),
              for (final type in types)
                _FilterChip(
                  label: _alertTypeLabel(type),
                  icon: _alertIcon(type),
                  selected: _selectedType == type,
                  // Re-taper un filtre actif le retire (pas besoin d'un
                  // chip « tous les types » supplémentaire).
                  onTap: () => setState(
                    () => _selectedType =
                        _selectedType == type ? null : type,
                  ),
                ),
            ],
          ),
        if (data.usedLegacyFeed) ...[
          const SizedBox(height: AppSpace.md),
          const FaktNotice(
            title: 'Mode de compatibilité',
            message:
                'Le nouveau centre n’est pas encore disponible côté serveur. '
                'Les anciennes alertes de prix restent accessibles.',
            tone: FaktNoticeTone.info,
          ),
        ],
        if (data.alertFeedFailed) ...[
          const SizedBox(height: AppSpace.md),
          FaktNotice(
            title: 'Alertes temporairement indisponibles',
            message:
                'Les autres vues restent utilisables. Tire vers le bas pour réessayer.',
            tone: FaktNoticeTone.warning,
            action: TextButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
            ),
          ),
        ],
      ],
    );

    return [
      // Cascade d'entrée : hero (30ms) → en-tête (75ms) → filtres (120ms),
      // prolongée par les 3 premières cartes d'alerte (voir _buildAlertsList).
      ...staggered([hero, heading, filters]),
      const SizedBox(height: AppSpace.lg),
      _buildAlertsList(context, filtered, data),
      // Ancre de conversion APRÈS les alertes : elles restent l'action
      // principale de l'onglet ; l'upsell conclut le traitement des alertes
      // (« tu as tout traité à la main — Premium le ferait en continu »).
      if (premiumTeaser != null) premiumTeaser,
      const SizedBox(height: AppSpace.xxxl),
      _FinancialSections(overview: data.overview),
    ];
  }

  /// Liste des alertes : AnimatedSwitcher (240 ms, opacité seule) au changement
  /// de filtre + re-stagger léger des trois premières cartes. Gated reduce
  /// motion : sans animation, la colonne est rendue directement.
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
          child: FaktCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
              child: FaktEmptyState(
                icon: data.alerts.isEmpty
                    ? Icons.notifications_none_rounded
                    : Icons.filter_alt_off_rounded,
                title: data.alerts.isEmpty
                    ? 'Aucune alerte'
                    : 'Aucune alerte pour ce filtre',
                message: data.alerts.isEmpty
                    ? 'Les alertes générées à partir de tes données apparaîtront ici.'
                    : 'Modifie les filtres pour retrouver les autres alertes.',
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
          key: ValueKey('alerts-$_unreadOnly-$_selectedType-${filtered.length}'),
          child: column,
        ),
      ),
    );
  }
}

// ============================================================================
// Hero Budget : UN chiffre monumental (économies estimées), les autres
// repères en chips compactes.
// ============================================================================

class _BudgetHero extends StatelessWidget {
  const _BudgetHero({
    required this.embedded,
    required this.unread,
    required this.overview,
  });

  final bool embedded;
  final int unread;
  final FinancialOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final estimated = _eurTotal(overview.savings.estimatedByCurrency);
    final confirmed = _eurTotal(overview.savings.confirmedByCurrency);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.success.withValues(alpha: .10),
            theme.surface.withValues(alpha: 0),
            theme.surface,
          ],
          stops: const [0, .45, 1],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: theme.success.withValues(alpha: .30)),
        boxShadow: [
          BoxShadow(
            color: theme.success.withValues(alpha: .10),
            blurRadius: 30,
            spreadRadius: -10,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              top: -54,
              right: -38,
              child: _HeroGlow(color: theme.success, size: 160, alpha: .16),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      FaktIconBadge(
                        icon: embedded
                            ? Icons.account_balance_wallet_outlined
                            : Icons.notifications_active_outlined,
                        color: theme.success,
                        size: 36,
                      ),
                      const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Text(
                          embedded
                              ? 'Ton budget, en un coup d’œil'
                              : 'Alertes et repères financiers',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Text(
                    'Économies estimées'.toUpperCase(),
                    style: TextStyle(
                      color: theme.success,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  // LE chiffre de l'écran : unique élément monumental.
                  _CountUpHero(
                    value: estimated.round(),
                    size: 64,
                    color: theme.success,
                    suffix: '/ an',
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroChip(
                          icon: Icons.notifications_active_outlined,
                          value: '$unread',
                          label: 'à traiter',
                          color: unread > 0 ? theme.warning : theme.success,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _HeroChip(
                          icon: Icons.verified_outlined,
                          value: eurosSmart(confirmed),
                          label: 'confirmées',
                          color: theme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chiffre monumental animé : montée 0 → valeur (650 ms, easeOutCubic,
/// coupée si reduce-motion).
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

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return FaktHeroNumber(
        value: '$value',
        unit: '€',
        suffix: suffix,
        size: size,
        color: color,
      );
    }
    return RepaintBoundary(
      child: TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: value),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => FaktHeroNumber(
          value: '$v',
          unit: '€',
          suffix: suffix,
          size: size,
          color: color,
        ),
      ),
    );
  }
}

/// Halo radial décoratif confiné au hero.
class _HeroGlow extends StatelessWidget {
  const _HeroGlow({
    required this.color,
    required this.size,
    required this.alpha,
  });

  final Color color;
  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
        child: SizedBox.square(dimension: size),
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
                FaktMoneyText(
                  value,
                  color: theme.text,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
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

// ============================================================================
// Composants des sections.
// ============================================================================

/// En-tête de sous-section, niveau eyebrow : les sections détaillées
/// (Échéances, Économies, Évolution) ne concurrencent pas le grand en-tête
/// « Repères financiers ».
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
            fontSize: 10.5,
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
                fontSize: 12,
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
    final showDelta = alert.storage == AlertStorage.legacyPriceAlerts &&
        alert.deltaMonthly != 0;

    return Semantics(
      container: true,
      child: Pressable(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(theme.radii.lg),
        child: FaktCard(
          // Non lue → ton brand (bordure + halo) ; le retour au ton neutre
          // s'anime via l'AnimatedContainer de FaktCard quand elle est lue.
          tone: alert.isUnread
              ? FaktCardTone.brand
              : alert.type == 'price_increase'
                  ? FaktCardTone.danger
                  : FaktCardTone.neutral,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FaktIconBadge(
                icon: _alertIcon(alert.type),
                color: color,
                size: 40,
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
                            alert.displayTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (alert.isUnread) ...[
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
                    ),
                    if (showDelta) ...[
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.center,
                        children: [
                          Icon(
                            alert.deltaMonthly > 0
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            size: 20,
                            color: alert.deltaMonthly > 0
                                ? theme.danger
                                : theme.success,
                          ),
                          const SizedBox(width: 5),
                          FaktMoneyText(
                            '${alert.deltaMonthly >= 0 ? '+' : ''}'
                            '${eurosSmart(alert.deltaMonthly)}/mois',
                            color: alert.deltaMonthly > 0
                                ? theme.danger
                                : theme.success,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w900,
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
                    ] else if (alert.displayBody.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        alert.displayBody,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: theme.muted),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              FaktPill(
                                label: _alertTypeLabel(alert.type),
                                color: color,
                                compact: true,
                              ),
                              if (date != null)
                                Text(
                                  _formatDate(context, date),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: theme.muted2),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (onOpen != null)
                          _TinyFilledButton(
                            onPressed: onOpen,
                            label: _destinationLabel(alert.deepLink),
                          ),
                        if (onRead != null) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: 'Marquer comme lue',
                            child: IconButton.outlined(
                              onPressed: onRead,
                              icon: const Icon(
                                Icons.mark_email_read_outlined,
                                size: 18,
                              ),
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
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// CTA compact d'alerte : même signature que FaktButton primary, en densité
/// réduite pour tenir dans une carte.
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
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
      child: Text(label),
    );
  }
}

class _FinancialSections extends StatelessWidget {
  const _FinancialSections({required this.overview});

  final FinancialOverview overview;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FaktSectionHeader(
          eyebrow: 'Vue d’ensemble',
          title: 'Repères financiers',
          subtitle: 'Des constats datés, sans extrapolation.',
        ),
        if (overview.isPartiallyUnavailable) ...[
          const SizedBox(height: AppSpace.md),
          const FaktNotice(
            title: 'Données partielles',
            message:
                'Une source est indisponible ou pas encore déployée. '
                'Seules les données récupérées sont affichées.',
            tone: FaktNoticeTone.warning,
          ),
        ],
        const SizedBox(height: AppSpace.xl),
        _DeadlinesSection(
          deadlines: overview.deadlines,
          available: overview.billsAvailable,
        ),
        const SizedBox(height: AppSpace.xxl),
        _SavingsSection(
          summary: overview.savings,
          estimatesAvailable: overview.savingsActionsAvailable,
          confirmedAvailable: overview.confirmedSavingsAvailable,
        ),
        const SizedBox(height: AppSpace.xxl),
        _PriceTrendsSection(
          trends: overview.priceTrends,
          billsAvailable: overview.billsAvailable,
          marketAvailable: overview.marketHistoryAvailable,
        ),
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
          // Une seule carte sectionnée : lignes compactes séparées par des
          // dividers, au lieu d'un mur de cartes identiques.
          FaktCard(
            padding: EdgeInsets.zero,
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
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    FaktPill(
                      label: timing,
                      color: overdue ? theme.warning : theme.success,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${style.label}${deadline.provider == null ? '' : ' · ${deadline.provider}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: theme.muted),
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
        theme.success
      ),
      (
        Icons.pending_actions_rounded,
        '${summary.inProgressCount} en cours',
        theme.warning
      ),
      (
        Icons.task_alt_rounded,
        '${summary.completedCount} terminée${summary.completedCount > 1 ? 's' : ''}',
        theme.primary
      ),
      (
        Icons.verified_rounded,
        '${summary.confirmedCount} confirmée${summary.confirmedCount > 1 ? 's' : ''}',
        theme.success
      ),
    ];
    return FaktCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suivi des actions',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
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
                if (i > 0)
                  const Expanded(child: _JourneyConnector()),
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
                        child: Icon(steps[i].$1, size: 16, color: steps[i].$3),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        steps[i].$2,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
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

/// Une seule carte, deux colonnes (estimées | confirmées) séparées par un
/// divider vertical — remplace les deux _SavingsCard jumelles.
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
    return FaktCard(
      padding: const EdgeInsets.all(16),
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
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!available)
          Text(
            'Source indisponible ou non déployée.',
            style: TextStyle(color: theme.warning, fontSize: 12, height: 1.35),
          )
        else if (totals.isEmpty)
          Text(
            'Aucun montant enregistré.',
            style: TextStyle(color: theme.muted, fontSize: 12, height: 1.35),
          )
        else
          for (final total in totals.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: FaktMoneyText(
                _amount(total.value, total.key),
                color: color,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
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
            child: FaktNotice(
              message:
                  [
                    if (!billsAvailable) 'factures',
                    if (!marketAvailable) 'historique marché',
                  ].join(' et ') +
                  ' indisponible${!billsAvailable && !marketAvailable ? 's' : ''}.',
              tone: FaktNoticeTone.warning,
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

    return FaktCard(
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
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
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
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: theme.muted),
                ),
                const SizedBox(height: 8),
                if (previous == null)
                  FaktMoneyText(
                    _amount(latest.value, trend.currency, precise: true),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  )
                else
                  Row(
                    children: [
                      Text(
                        _amount(previous.value, trend.currency, precise: true),
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: theme.muted2),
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
                          _amount(latest.value, trend.currency, precise: true),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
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
                FaktMoneyText(
                  '${delta! >= 0 ? '+' : ''}'
                  '${_amount(delta, trend.currency, precise: true)}',
                  color: deltaColor,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatDate(context, latest.date),
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: theme.muted2),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Squelette shimmer (reduce-motion aware via Skeleton) qui calque la vraie
/// structure : hero → en-tête → filtres → cartes.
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
    return FaktCard(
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
    return FaktCard(
      child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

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
