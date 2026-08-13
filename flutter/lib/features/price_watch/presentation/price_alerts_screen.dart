import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../data/price_alerts_repository.dart';

/// Centre unique des alertes et des repères financiers calculés à partir des
/// données réellement présentes dans Supabase.
class PriceAlertsScreen extends StatefulWidget {
  const PriceAlertsScreen({
    super.key,
    PriceAlertsRepository? repository,
    this.embedded = false,
    this.alertCount = 0,
  }) : _repo = repository;

  final PriceAlertsRepository? _repo;
  final bool embedded;
  final int alertCount;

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
                return const Center(child: CircularProgressIndicator());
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
                    children: [
                      _IntroCard(embedded: widget.embedded),
                      const SizedBox(height: AppSpace.xl),
                      _buildAlertsSection(context, data),
                      const SizedBox(height: AppSpace.xxxl),
                      _FinancialSections(overview: data.overview),
                    ],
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

  Widget _buildAlertsSection(BuildContext context, _HubData data) {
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
    final unread = data.alerts.where((alert) => alert.isUnread).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.embedded ? 'À surveiller' : 'Alertes',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          '$unread non lue${unread > 1 ? 's' : ''} sur ${data.alerts.length}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpace.md),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            ChoiceChip(
              label: const Text('Toutes'),
              selected: !_unreadOnly,
              onSelected: (_) => setState(() => _unreadOnly = false),
            ),
            ChoiceChip(
              label: Text('Non lues ($unread)'),
              selected: _unreadOnly,
              onSelected: (_) => setState(() => _unreadOnly = true),
            ),
            if (unread > 0)
              ActionChip(
                avatar: _markingAllRead
                    ? const SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('Tout lire'),
                onPressed: _markingAllRead ? null : _markAllRead,
              ),
          ],
        ),
        if (types.isNotEmpty) ...[
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              ChoiceChip(
                label: const Text('Tous les types'),
                selected: _selectedType == null,
                onSelected: (_) => setState(() => _selectedType = null),
              ),
              for (final type in types)
                ChoiceChip(
                  avatar: Icon(_alertIcon(type), size: 17),
                  label: Text(_alertTypeLabel(type)),
                  selected: _selectedType == type,
                  onSelected: (_) => setState(() => _selectedType = type),
                ),
            ],
          ),
        ],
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
        const SizedBox(height: AppSpace.lg),
        if (filtered.isEmpty)
          FaktCard(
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
          )
        else
          ...filtered.map(
            (alert) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.md),
              child: _AlertCard(
                alert: alert,
                onDismiss: () => _dismiss(alert),
                onRead: alert.isUnread ? () => _markRead(alert) : null,
                onOpen: _safeDestination(alert.deepLink) == null
                    ? null
                    : () => _openAlert(alert),
              ),
            ),
          ),
      ],
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.embedded});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return FaktCard(
      tone: FaktCardTone.brand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FaktIconBadge(
            icon: embedded
                ? Icons.account_balance_wallet_outlined
                : Icons.notifications_active_outlined,
            color: theme.success,
            size: 52,
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            embedded ? 'Ton budget, en un coup d’œil' : 'Alertes et repères financiers',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            embedded
                ? 'Les économies, échéances et changements importants qui méritent ton attention.'
                : 'Les montants, échéances et évolutions ci-dessous proviennent uniquement de tes factures et des sources enregistrées.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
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
    return Semantics(
      container: true,
      child: FaktCard(
        tone: alert.type == 'price_increase'
            ? FaktCardTone.danger
            : FaktCardTone.neutral,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FaktIconBadge(icon: _alertIcon(alert.type), color: color),
            const SizedBox(height: AppSpace.md),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                FaktPill(
                  label: _alertTypeLabel(alert.type),
                  color: color,
                  compact: true,
                ),
                if (alert.isUnread)
                  FaktPill(
                    label: 'Non lue',
                    icon: Icons.circle,
                    color: theme.success,
                    compact: true,
                  ),
                if (date != null)
                  FaktPill(
                    label: _formatDate(context, date),
                    icon: Icons.schedule_rounded,
                    color: theme.muted,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              alert.displayTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (alert.displayBody.isNotEmpty) ...[
              const SizedBox(height: AppSpace.sm),
              Text(
                alert.displayBody,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (alert.storage == AlertStorage.legacyPriceAlerts &&
                alert.deltaMonthly != 0) ...[
              const SizedBox(height: AppSpace.md),
              Text(
                '${alert.deltaMonthly >= 0 ? '+' : ''}'
                '${eurosSmart(alert.deltaMonthly)}/mois',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(color: theme.danger),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                '${eurosSmart(alert.previousMonthly)} → '
                '${eurosSmart(alert.currentMonthly)} par mois',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpace.lg),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                if (onOpen != null)
                  FilledButton.icon(
                    onPressed: onOpen,
                    icon: Icon(_destinationIcon(alert.deepLink)),
                    label: Text(_destinationLabel(alert.deepLink)),
                  ),
                if (onRead != null)
                  OutlinedButton.icon(
                    onPressed: onRead,
                    icon: const Icon(Icons.mark_email_read_outlined),
                    label: const Text('Lire'),
                  ),
                Tooltip(
                  message: 'Ignorer',
                  child: IconButton.outlined(
                    onPressed: onDismiss,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
        Text(
          'Repères financiers',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          'Des constats datés, sans extrapolation.',
          style: Theme.of(context).textTheme.bodySmall,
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
        Text('Échéances', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpace.xs),
        Text(
          'Dates extraites de bills.due_date et bills.engagement_end_date '
          '(jusqu’aux 150 factures les plus récentes).',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpace.md),
        if (!available)
          const _UnavailableCard(label: 'Factures indisponibles')
        else if (visible.isEmpty)
          const _NoDataCard(
            label: 'Aucune échéance datée dans les factures récentes.',
          )
        else
          ...visible.map(
            (deadline) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: _DeadlineCard(deadline: deadline, today: today),
            ),
          ),
      ],
    );
  }
}

class _DeadlineCard extends StatelessWidget {
  const _DeadlineCard({required this.deadline, required this.today});

  final BillDeadline deadline;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final style = BillCategoryStyle.fromKey(deadline.category);
    final days = _dateOnly(deadline.date).difference(today).inDays;
    final timing = days < 0
        ? 'Dépassée de ${-days} j'
        : days == 0
        ? 'Aujourd’hui'
        : 'Dans $days j';
    final sourceField = deadline.kind == DeadlineKind.payment
        ? 'bills.due_date'
        : 'bills.engagement_end_date';
    return FaktCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          style.avatar(size: 40),
          const SizedBox(height: AppSpace.sm),
          Text(
            deadline.kind == DeadlineKind.payment
                ? 'Échéance de paiement'
                : 'Fin d’engagement',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            '${style.label}${deadline.provider == null ? '' : ' · ${deadline.provider}'}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              FaktPill(
                label: _formatDate(context, deadline.date),
                icon: Icons.event_rounded,
                color: days < 0 ? theme.warning : style.color,
              ),
              FaktPill(
                label: timing,
                color: days < 0 ? theme.warning : theme.success,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Source : $sourceField'
            '${deadline.billIssueDate == null ? '' : ' · facture du ${_formatDate(context, deadline.billIssueDate!)}'}',
            style: Theme.of(context).textTheme.bodySmall,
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
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Économies', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpace.xs),
        Text(
          'Les estimations et les montants confirmés restent séparés.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpace.md),
        _SavingsJourneyCard(summary: summary),
        const SizedBox(height: AppSpace.sm),
        _SavingsCard(
          title: 'Estimées',
          description:
              'Somme des opportunités actives récupérées (200 plus récentes au maximum), sans annualisation.',
          source: 'savings_actions.estimated_savings',
          totals: summary.estimatedByCurrency,
          count: summary.estimatedCount,
          latestAt: summary.latestEstimateAt,
          available: estimatesAvailable,
          color: theme.success,
          icon: Icons.lightbulb_outline_rounded,
        ),
        const SizedBox(height: AppSpace.sm),
        _SavingsCard(
          title: 'Confirmées',
          description:
              'Somme des confirmations récupérées (200 plus récentes au maximum).',
          source: 'confirmed_savings.amount',
          totals: summary.confirmedByCurrency,
          count: summary.confirmedCount,
          latestAt: summary.latestConfirmationAt,
          available: confirmedAvailable,
          color: theme.success,
          icon: Icons.verified_outlined,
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
    return FaktCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suivi des actions',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'Étapes enregistrées dans savings_actions, puis preuves dans confirmed_savings.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              FaktPill(
                label:
                    '${summary.suggestedCount} repérée${summary.suggestedCount > 1 ? 's' : ''}',
                icon: Icons.search_rounded,
                color: theme.success,
              ),
              FaktPill(
                label: '${summary.inProgressCount} en cours',
                icon: Icons.pending_actions_rounded,
                color: theme.warning,
              ),
              FaktPill(
                label:
                    '${summary.completedCount} terminée${summary.completedCount > 1 ? 's' : ''}',
                icon: Icons.task_alt_rounded,
                color: theme.primary,
              ),
              FaktPill(
                label:
                    '${summary.confirmedCount} confirmée${summary.confirmedCount > 1 ? 's' : ''}',
                icon: Icons.verified_rounded,
                color: theme.success,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavingsCard extends StatelessWidget {
  const _SavingsCard({
    required this.title,
    required this.description,
    required this.source,
    required this.totals,
    required this.count,
    required this.latestAt,
    required this.available,
    required this.color,
    required this.icon,
  });

  final String title;
  final String description;
  final String source;
  final Map<String, double> totals;
  final int count;
  final DateTime? latestAt;
  final bool available;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return FaktCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FaktIconBadge(icon: icon, color: color),
          const SizedBox(height: AppSpace.md),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpace.xs),
          Text(description, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpace.md),
          if (!available)
            Text(
              'Source indisponible ou non déployée.',
              style: TextStyle(color: theme.warning),
            )
          else if (totals.isEmpty)
            Text(
              'Aucun montant enregistré.',
              style: TextStyle(color: theme.muted),
            )
          else
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final total in totals.entries)
                  FaktPill(
                    label: _amount(total.value, total.key),
                    color: color,
                  ),
              ],
            ),
          const SizedBox(height: AppSpace.md),
          Text(
            'Source : $source · $count entrée${count > 1 ? 's' : ''}'
            '${latestAt == null ? '' : ' · dernière le ${_formatDate(context, latestAt!)}'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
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
        Text(
          'Évolution des prix',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          'Comparaisons entre observations de même catégorie, métrique, '
          'région et devise. Fenêtre : 150 factures et 250 événements marché récents.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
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
    final originLabel = trend.origin == PriceDataOrigin.bill
        ? 'Factures importées'
        : 'Historique marché';
    return FaktCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          style.avatar(size: 40),
          const SizedBox(height: AppSpace.sm),
          Text(style.label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpace.xs),
          Text(
            '${trend.metric}${trend.regionCode == null ? '' : ' · ${trend.regionCode}'}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.md),
          if (previous == null) ...[
            Text(
              _amount(latest.value, trend.currency, precise: true),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              'Une seule observation : variation non calculable.',
              style: TextStyle(color: theme.muted),
            ),
          ] else ...[
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FaktPill(
                  label:
                      '${_amount(previous.value, trend.currency, precise: true)} · ${_formatDate(context, previous.date)}',
                  color: theme.muted,
                  compact: true,
                ),
                Icon(Icons.arrow_forward_rounded, color: theme.muted),
                FaktPill(
                  label:
                      '${_amount(latest.value, trend.currency, precise: true)} · ${_formatDate(context, latest.date)}',
                  color: style.color,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              'Écart observé : ${delta! >= 0 ? '+' : ''}'
              '${_amount(delta, trend.currency, precise: true)}',
              style: TextStyle(
                color: delta > 0
                    ? theme.danger
                    : delta < 0
                    ? theme.success
                    : theme.textSoft,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.md),
          Text(
            'Source : $originLabel · ${latest.source ?? 'source non renseignée'} '
            '· observation du ${_formatDate(context, latest.date)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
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

IconData _destinationIcon(String deepLink) {
  final path = Uri.tryParse(deepLink)?.path;
  return switch (path) {
    '/scan' => Icons.document_scanner_outlined,
    '/premium' => Icons.workspace_premium_outlined,
    '/notifications' => Icons.tune_rounded,
    _ => Icons.done_rounded,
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
