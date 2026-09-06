import 'package:fakt/features/price_watch/core/config/supabase_client.dart';

/// Source physique d'une alerte. Le legacy reste explicite pour que ses
/// écritures n'empruntent jamais la RPC de la table générique.
enum AlertStorage { alerts, legacyPriceAlerts }

/// Alerte utilisateur générique. Les champs financiers historiques sont
/// conservés pour rendre les anciennes lignes `price_alerts` lisibles pendant
/// le déploiement progressif de `alerts`.
class PriceAlert {
  final String id;
  final String type;
  final String title;
  final String body;
  final String status;
  final String deepLink;
  final Map<String, dynamic> refs;
  final Map<String, dynamic> payload;
  final DateTime? createdAt;
  final DateTime? scheduledFor;
  final DateTime? readAt;
  final DateTime? dismissedAt;
  final DateTime? actionedAt;
  final AlertStorage storage;

  // Compatibilité avec le flux historique de surveillance des prix.
  final String category;
  final double previousMonthly;
  final double currentMonthly;
  final double deltaMonthly;
  final double deltaPct;
  final String? previousProvider;

  const PriceAlert({
    required this.id,
    required this.status,
    this.type = 'price_increase',
    this.title = '',
    this.body = '',
    this.deepLink = '/alertes',
    this.refs = const {},
    this.payload = const {},
    this.createdAt,
    this.scheduledFor,
    this.readAt,
    this.dismissedAt,
    this.actionedAt,
    this.storage = AlertStorage.legacyPriceAlerts,
    this.category = '',
    this.previousMonthly = 0,
    this.currentMonthly = 0,
    this.deltaMonthly = 0,
    this.deltaPct = 0,
    this.previousProvider,
  });

  bool get isUnread => storage == AlertStorage.legacyPriceAlerts
      ? status == 'new'
      : readAt == null && dismissedAt == null;

  bool get isDismissed => storage == AlertStorage.legacyPriceAlerts
      ? status == 'dismissed'
      : dismissedAt != null;

  bool get isVisibleNow =>
      type != 'monthly_digest' ||
      scheduledFor == null ||
      !scheduledFor!.isAfter(DateTime.now().toUtc());

  double get deltaAnnual => deltaMonthly * 12;

  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    return type == 'price_increase' ? 'Hausse détectée' : 'Nouvelle alerte';
  }

  String get displayBody {
    if (body.trim().isNotEmpty) return body.trim();
    if (storage == AlertStorage.legacyPriceAlerts) {
      return 'Une hausse de prix a été détectée sur une facture surveillée.';
    }
    return '';
  }

  factory PriceAlert.fromAlertsRow(Map<String, dynamic> row) {
    return PriceAlert(
      id: _string(row['id']),
      type: _string(row['type'], fallback: 'monthly_digest'),
      title: _string(row['title']),
      body: _string(row['body']),
      status: _string(row['status'], fallback: 'sent'),
      deepLink: _string(row['deep_link'], fallback: '/alertes'),
      refs: _jsonMap(row['refs']),
      payload: _jsonMap(row['payload']),
      createdAt: _dateTime(row['created_at']) ?? _dateTime(row['generated_at']),
      scheduledFor: _dateTime(row['scheduled_for']),
      readAt: _dateTime(row['read_at']),
      dismissedAt: _dateTime(row['dismissed_at']),
      actionedAt: _dateTime(row['actioned_at']),
      storage: AlertStorage.alerts,
      category: _string(_jsonMap(row['refs'])['category']),
    );
  }

  factory PriceAlert.fromLegacyRow(Map<String, dynamic> row) {
    final previous = _number(row['previous_monthly']);
    final current = _number(row['current_monthly']);
    final delta = _number(row['delta_monthly']);
    final pct = _number(row['delta_pct']);
    final category = _string(row['category']);
    final previousProvider = _nullableString(row['previous_provider']);
    final body = StringBuffer('Le montant mensuel est passé de ')
      ..write(_plainAmount(previous))
      ..write(' à ')
      ..write(_plainAmount(current))
      ..write('.');

    return PriceAlert(
      id: _string(row['id']),
      type: 'price_increase',
      title: 'Hausse détectée',
      body: body.toString(),
      status: _string(row['status'], fallback: 'new'),
      deepLink: '/scan',
      refs: {
        'category': category,
        if (row['current_bill_id'] != null)
          'bill_id': row['current_bill_id'].toString(),
      },
      payload: {
        'previous_monthly': previous,
        'current_monthly': current,
        'delta_monthly': delta,
        'delta_pct': pct,
        if (previousProvider != null) 'previous_provider': previousProvider,
        if (row['previous_date'] != null)
          'previous_date': row['previous_date'].toString(),
      },
      createdAt: _dateTime(row['created_at']),
      storage: AlertStorage.legacyPriceAlerts,
      category: category,
      previousMonthly: previous,
      currentMonthly: current,
      deltaMonthly: delta,
      deltaPct: pct,
      previousProvider: previousProvider,
    );
  }

  /// Alias conservé pour les consommateurs historiques du modèle.
  factory PriceAlert.fromRow(Map<String, dynamic> row) =>
      PriceAlert.fromLegacyRow(row);
}

enum DeadlineKind { payment, commitmentEnd }

class BillDeadline {
  final String billId;
  final String category;
  final String? provider;
  final DeadlineKind kind;
  final DateTime date;
  final DateTime? billIssueDate;

  const BillDeadline({
    required this.billId,
    required this.category,
    required this.kind,
    required this.date,
    this.provider,
    this.billIssueDate,
  });
}

class SavingsSummary {
  final Map<String, double> estimatedByCurrency;
  final Map<String, double> confirmedByCurrency;
  final int estimatedCount;
  final int suggestedCount;
  final int inProgressCount;
  final int completedCount;
  final int confirmedCount;
  final DateTime? latestEstimateAt;
  final DateTime? latestConfirmationAt;

  const SavingsSummary({
    this.estimatedByCurrency = const {},
    this.confirmedByCurrency = const {},
    this.estimatedCount = 0,
    this.suggestedCount = 0,
    this.inProgressCount = 0,
    this.completedCount = 0,
    this.confirmedCount = 0,
    this.latestEstimateAt,
    this.latestConfirmationAt,
  });
}

enum PriceDataOrigin { bill, marketHistory }

class PricePoint {
  final double value;
  final DateTime date;
  final String? source;

  const PricePoint({required this.value, required this.date, this.source});
}

/// Série comparable : même origine, catégorie, métrique, région et devise.
/// Aucune interpolation ni annualisation n'est effectuée.
class PriceTrend {
  final PriceDataOrigin origin;
  final String category;
  final String metric;
  final String currency;
  final String? regionCode;
  final List<PricePoint> points;

  const PriceTrend({
    required this.origin,
    required this.category,
    required this.metric,
    required this.currency,
    required this.points,
    this.regionCode,
  });

  PricePoint get latest => points.last;
  PricePoint? get previous =>
      points.length > 1 ? points[points.length - 2] : null;
  double? get observedDelta =>
      previous == null ? null : latest.value - previous!.value;
}

class FinancialOverview {
  final List<BillDeadline> deadlines;
  final SavingsSummary savings;
  final List<PriceTrend> priceTrends;
  final bool billsAvailable;
  final bool savingsActionsAvailable;
  final bool confirmedSavingsAvailable;
  final bool marketHistoryAvailable;

  const FinancialOverview({
    this.deadlines = const [],
    this.savings = const SavingsSummary(),
    this.priceTrends = const [],
    this.billsAvailable = true,
    this.savingsActionsAvailable = true,
    this.confirmedSavingsAvailable = true,
    this.marketHistoryAvailable = true,
  });

  bool get isPartiallyUnavailable =>
      !billsAvailable ||
      !savingsActionsAvailable ||
      !confirmedSavingsAvailable ||
      !marketHistoryAvailable;
}

/// Repository du centre d'alertes. `alerts` est toujours interrogée en premier;
/// le fallback `price_alerts` ne s'active que si la relation générique n'est pas
/// encore déployée. Les autres erreurs restent silencieuses et non bloquantes.
class PriceAlertsRepository {
  final Map<String, AlertStorage> _storageById = {};
  bool lastFeedUsedLegacy = false;
  bool lastFeedFailed = false;
  bool lastActionSucceeded = true;

  Future<List<PriceAlert>> list() async {
    lastFeedFailed = false;
    lastFeedUsedLegacy = false;
    try {
      final rows = await supabase
          .from('alerts')
          .select(
            'id, type, title, body, status, deep_link, refs, payload, '
            'generated_at, created_at, scheduled_for, read_at, dismissed_at, actioned_at',
          )
          .inFilter('status', const [
            'pending',
            'queued',
            'sent',
            'read',
            'actioned',
            'failed',
            'skipped',
          ])
          .isFilter('dismissed_at', null)
          .isFilter('suppressed_at', null)
          .order('created_at', ascending: false)
          .limit(100);
      final alerts = List<Map<String, dynamic>>.from(rows)
          .map(PriceAlert.fromAlertsRow)
          .where((alert) => alert.isVisibleNow)
          .toList();
      _rememberStorage(alerts);
      return alerts;
    } catch (error) {
      if (!_isMissingRelation(error, 'alerts')) {
        lastFeedFailed = true;
        return const [];
      }
      lastFeedUsedLegacy = true;
      return _listLegacy();
    }
  }

  Future<List<PriceAlert>> _listLegacy() async {
    try {
      final rows = await supabase
          .from('price_alerts')
          .select(
            'id, category, current_bill_id, previous_monthly, '
            'current_monthly, delta_monthly, delta_pct, previous_provider, '
            'previous_date, created_at, status',
          )
          .neq('status', 'dismissed')
          .order('created_at', ascending: false)
          .limit(50);
      final alerts = List<Map<String, dynamic>>.from(
        rows,
      ).map(PriceAlert.fromLegacyRow).toList();
      _rememberStorage(alerts);
      return alerts;
    } catch (_) {
      lastFeedFailed = true;
      return const [];
    }
  }

  Future<int> unseenCount() async {
    try {
      final rows = await supabase
          .from('alerts')
          .select('id,type,scheduled_for')
          .inFilter('status', const [
            'pending',
            'queued',
            'sent',
            'failed',
            'skipped',
          ])
          .isFilter('read_at', null)
          .isFilter('dismissed_at', null)
          .isFilter('suppressed_at', null);
      return List<Map<String, dynamic>>.from(
        rows,
      ).where(_alertRowIsVisibleNow).length;
    } catch (error) {
      if (!_isMissingRelation(error, 'alerts')) return 0;
      try {
        final rows = await supabase
            .from('price_alerts')
            .select('id')
            .eq('status', 'new');
        return List<Object?>.from(rows).length;
      } catch (_) {
        return 0;
      }
    }
  }

  /// Marque explicitement toutes les alertes comme lues. Pour `alerts`, chaque
  /// transition passe par la RPC protégée; aucune mise à jour directe n'est faite.
  Future<void> markAllSeen() async {
    lastActionSucceeded = true;
    try {
      final rows = await supabase
          .from('alerts')
          .select('id,type,scheduled_for')
          .inFilter('status', const [
            'pending',
            'queued',
            'sent',
            'failed',
            'skipped',
          ])
          .isFilter('read_at', null)
          .isFilter('dismissed_at', null)
          .isFilter('suppressed_at', null);
      for (final row in List<Map<String, dynamic>>.from(
        rows,
      ).where(_alertRowIsVisibleNow)) {
        await _markOwnAlert(_string(row['id']), 'read');
      }
    } catch (error) {
      if (!_isMissingRelation(error, 'alerts')) {
        lastActionSucceeded = false;
        return;
      }
      try {
        await supabase
            .from('price_alerts')
            .update({'status': 'seen'})
            .eq('status', 'new');
      } catch (_) {
        lastActionSucceeded = false;
      }
    }
  }

  Future<void> markRead(String id) async {
    lastActionSucceeded = await _performAction(id, 'read');
  }

  Future<void> action(String id) async {
    lastActionSucceeded = await _performAction(id, 'action');
  }

  Future<void> dismiss(String id) async {
    lastActionSucceeded = await _performAction(id, 'dismiss');
  }

  Future<bool> _performAction(String id, String action) async {
    final storage = _storageById[id] ?? AlertStorage.alerts;
    if (storage == AlertStorage.legacyPriceAlerts) {
      final legacyStatus = switch (action) {
        'dismiss' => 'dismissed',
        _ => 'seen',
      };
      try {
        await supabase
            .from('price_alerts')
            .update({'status': legacyStatus})
            .eq('id', id);
        return true;
      } catch (_) {
        return false;
      }
    }

    try {
      await _markOwnAlert(id, action);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _markOwnAlert(String id, String action) async {
    await supabase.rpc(
      'mark_own_alert',
      params: {'p_alert_id': id, 'p_action': action},
    );
  }

  Future<FinancialOverview> financialOverview() async {
    final billsFuture = _loadBills();
    final estimatesFuture = _loadEstimatedSavings();
    final confirmedFuture = _loadConfirmedSavings();
    final marketFuture = _loadMarketHistory();

    final bills = await billsFuture;
    final estimates = await estimatesFuture;
    final confirmed = await confirmedFuture;
    final market = await marketFuture;

    final savings = SavingsSummary(
      estimatedByCurrency: estimates.value.totals,
      confirmedByCurrency: confirmed.value.totals,
      estimatedCount: estimates.value.count,
      suggestedCount: estimates.value.suggestedCount,
      inProgressCount: estimates.value.inProgressCount,
      completedCount: estimates.value.completedCount,
      confirmedCount: confirmed.value.count,
      latestEstimateAt: estimates.value.latestAt,
      latestConfirmationAt: confirmed.value.latestAt,
    );

    return FinancialOverview(
      deadlines: bills.value.deadlines,
      savings: savings,
      priceTrends: [
        ..._buildTrends(bills.value.priceSamples),
        ..._buildTrends(market.value),
      ],
      billsAvailable: bills.available,
      savingsActionsAvailable: estimates.available,
      confirmedSavingsAvailable: confirmed.available,
      marketHistoryAvailable: market.available,
    );
  }

  Future<_LoadResult<_BillsData>> _loadBills() async {
    try {
      final rows = await supabase
          .from('bills')
          .select(
            'id, category, provider_raw_name, plan_name, currency, '
            'subscription_monthly, total_amount_incl_tax, issue_date, due_date, '
            'engagement_end_date, created_at',
          )
          .order('created_at', ascending: false)
          .limit(150);
      final deadlines = <BillDeadline>[];
      final samples = <_PriceSample>[];

      for (final row in List<Map<String, dynamic>>.from(rows)) {
        final id = _string(row['id']);
        final category = _string(row['category'], fallback: 'autre');
        final provider = _nullableString(row['provider_raw_name']);
        final plan = _nullableString(row['plan_name']);
        final issueDate = _dateTime(row['issue_date']);
        final recordedDate = issueDate ?? _dateTime(row['created_at']);
        final dueDate = _dateTime(row['due_date']);
        final engagementDate = _dateTime(row['engagement_end_date']);

        if (dueDate != null) {
          deadlines.add(
            BillDeadline(
              billId: id,
              category: category,
              provider: provider,
              kind: DeadlineKind.payment,
              date: dueDate,
              billIssueDate: issueDate,
            ),
          );
        }
        if (engagementDate != null) {
          deadlines.add(
            BillDeadline(
              billId: id,
              category: category,
              provider: provider,
              kind: DeadlineKind.commitmentEnd,
              date: engagementDate,
              billIssueDate: issueDate,
            ),
          );
        }

        if (recordedDate == null) continue;
        final monthly = _nullableNumber(row['subscription_monthly']);
        final total = _nullableNumber(row['total_amount_incl_tax']);
        final value = monthly ?? total;
        if (value == null) continue;
        samples.add(
          _PriceSample(
            origin: PriceDataOrigin.bill,
            category: category,
            metric: monthly != null
                ? 'Abonnement mensuel extrait'
                : 'Total TTC de la facture',
            currency: _string(row['currency'], fallback: 'EUR'),
            seriesIdentity: provider != null && plan != null
                ? '${provider.toLowerCase()}|${plan.toLowerCase()}'
                : id,
            value: value,
            date: recordedDate,
            source: [
              'Facture importée',
              if (provider != null) provider,
              if (plan != null) plan,
            ].join(' · '),
          ),
        );
      }
      deadlines.sort((a, b) => a.date.compareTo(b.date));
      return _LoadResult(
        _BillsData(deadlines: deadlines, priceSamples: samples),
      );
    } catch (_) {
      return const _LoadResult(_BillsData(), available: false);
    }
  }

  Future<_LoadResult<_SavingsData>> _loadEstimatedSavings() async {
    try {
      final rows = await supabase
          .from('savings_actions')
          .select('estimated_savings, created_at, status, bills(currency)')
          .not('estimated_savings', 'is', null)
          .inFilter('status', const ['suggested', 'in_progress', 'done'])
          .order('created_at', ascending: false)
          .limit(200);
      final totals = <String, double>{};
      DateTime? latest;
      var count = 0;
      var suggestedCount = 0;
      var inProgressCount = 0;
      var completedCount = 0;
      for (final row in List<Map<String, dynamic>>.from(rows)) {
        final amount = _nullableNumber(row['estimated_savings']);
        if (amount == null) continue;
        switch (_string(row['status'])) {
          case 'suggested':
            suggestedCount++;
          case 'in_progress':
            inProgressCount++;
          case 'done':
            completedCount++;
        }
        if (_string(row['status']) == 'done') continue;
        final bill = row['bills'];
        final currency = bill is Map
            ? _string(bill['currency'], fallback: 'EUR')
            : 'EUR';
        totals[currency] = (totals[currency] ?? 0) + amount;
        final date = _dateTime(row['created_at']);
        if (date != null && (latest == null || date.isAfter(latest))) {
          latest = date;
        }
        count++;
      }
      return _LoadResult(
        _SavingsData(
          totals: Map.unmodifiable(totals),
          count: count,
          suggestedCount: suggestedCount,
          inProgressCount: inProgressCount,
          completedCount: completedCount,
          latestAt: latest,
        ),
      );
    } catch (_) {
      return const _LoadResult(_SavingsData(), available: false);
    }
  }

  Future<_LoadResult<_SavingsData>> _loadConfirmedSavings() async {
    try {
      final rows = await supabase
          .from('confirmed_savings')
          .select('amount, currency, confirmed_at')
          .order('confirmed_at', ascending: false)
          .limit(200);
      final totals = <String, double>{};
      DateTime? latest;
      var count = 0;
      for (final row in List<Map<String, dynamic>>.from(rows)) {
        final amount = _nullableNumber(row['amount']);
        if (amount == null) continue;
        final currency = _string(row['currency'], fallback: 'EUR');
        totals[currency] = (totals[currency] ?? 0) + amount;
        final date = _dateTime(row['confirmed_at']);
        if (date != null && (latest == null || date.isAfter(latest))) {
          latest = date;
        }
        count++;
      }
      return _LoadResult(
        _SavingsData(
          totals: Map.unmodifiable(totals),
          count: count,
          latestAt: latest,
        ),
      );
    } catch (_) {
      return const _LoadResult(_SavingsData(), available: false);
    }
  }

  Future<_LoadResult<List<_PriceSample>>> _loadMarketHistory() async {
    try {
      final rows = await supabase
          .from('market_price_history')
          .select(
            'market_price_id, category, region_code, metric, avg_value, '
            'currency, valid_from, source, operation, recorded_at',
          )
          .order('recorded_at', ascending: false)
          .limit(250);
      final latestEventByPriceAndDate = <String, Map<String, dynamic>>{};
      for (final row in List<Map<String, dynamic>>.from(rows)) {
        final id = _string(row['market_price_id']);
        final date = _dateTime(row['valid_from']);
        if (date == null) continue;
        final identity = '$id|${_dateKey(date)}';
        // La requête est décroissante : le premier événement est le dernier
        // état connu pour ce prix et cette date de validité.
        latestEventByPriceAndDate.putIfAbsent(identity, () => row);
      }

      final samples = <_PriceSample>[];
      for (final row in latestEventByPriceAndDate.values) {
        if (_string(row['operation']) == 'delete') continue;
        final value = _nullableNumber(row['avg_value']);
        final date = _dateTime(row['valid_from']);
        if (value == null || date == null) continue;
        samples.add(
          _PriceSample(
            origin: PriceDataOrigin.marketHistory,
            category: _string(row['category'], fallback: 'autre'),
            metric: _string(row['metric'], fallback: 'Prix moyen marché'),
            currency: _string(row['currency'], fallback: 'EUR'),
            regionCode: _nullableString(row['region_code']),
            value: value,
            date: date,
            source: _nullableString(row['source']) ?? 'Historique marché',
          ),
        );
      }
      return _LoadResult(samples);
    } catch (_) {
      return const _LoadResult([], available: false);
    }
  }

  List<PriceTrend> _buildTrends(List<_PriceSample> samples) {
    final groups = <String, List<_PriceSample>>{};
    for (final sample in samples) {
      final key = [
        sample.origin.name,
        sample.category,
        sample.metric,
        sample.currency,
        sample.regionCode ?? '',
        sample.seriesIdentity ?? '',
      ].join('|');
      groups.putIfAbsent(key, () => []).add(sample);
    }

    final trends = <PriceTrend>[];
    for (final group in groups.values) {
      group.sort((a, b) => a.date.compareTo(b.date));
      // L'historique marché peut contenir plusieurs opérations pour une même
      // date de validité : seule la dernière valeur reçue est affichée.
      final byDate = <String, _PriceSample>{};
      for (final sample in group) {
        byDate[_dateKey(sample.date)] = sample;
      }
      final distinct = byDate.values.toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      final visible = distinct.length > 6
          ? distinct.sublist(distinct.length - 6)
          : distinct;
      final first = visible.first;
      trends.add(
        PriceTrend(
          origin: first.origin,
          category: first.category,
          metric: first.metric,
          currency: first.currency,
          regionCode: first.regionCode,
          points: [
            for (final sample in visible)
              PricePoint(
                value: sample.value,
                date: sample.date,
                source: sample.source,
              ),
          ],
        ),
      );
    }
    trends.sort((a, b) => b.latest.date.compareTo(a.latest.date));
    return trends;
  }

  void _rememberStorage(List<PriceAlert> alerts) {
    for (final alert in alerts) {
      _storageById[alert.id] = alert.storage;
    }
  }
}

class _LoadResult<T> {
  final T value;
  final bool available;

  const _LoadResult(this.value, {this.available = true});
}

class _BillsData {
  final List<BillDeadline> deadlines;
  final List<_PriceSample> priceSamples;

  const _BillsData({this.deadlines = const [], this.priceSamples = const []});
}

class _SavingsData {
  final Map<String, double> totals;
  final int count;
  final int suggestedCount;
  final int inProgressCount;
  final int completedCount;
  final DateTime? latestAt;

  const _SavingsData({
    this.totals = const {},
    this.count = 0,
    this.suggestedCount = 0,
    this.inProgressCount = 0,
    this.completedCount = 0,
    this.latestAt,
  });
}

class _PriceSample {
  final PriceDataOrigin origin;
  final String category;
  final String metric;
  final String currency;
  final String? regionCode;
  final String? seriesIdentity;
  final double value;
  final DateTime date;
  final String? source;

  const _PriceSample({
    required this.origin,
    required this.category,
    required this.metric,
    required this.currency,
    required this.value,
    required this.date,
    this.regionCode,
    this.seriesIdentity,
    this.source,
  });
}

String _string(Object? value, {String fallback = ''}) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

String? _nullableString(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

double _number(Object? value) => _nullableNumber(value) ?? 0;

double? _nullableNumber(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

DateTime? _dateTime(Object? value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

Map<String, dynamic> _jsonMap(Object? value) {
  if (value is Map<String, dynamic>) return Map.unmodifiable(value);
  if (value is Map) {
    return Map.unmodifiable(
      value.map((key, item) => MapEntry(key.toString(), item)),
    );
  }
  return const {};
}

bool _alertRowIsVisibleNow(Map<String, dynamic> row) {
  if (_string(row['type']) != 'monthly_digest') return true;
  final scheduled = _dateTime(row['scheduled_for']);
  return scheduled == null || !scheduled.isAfter(DateTime.now().toUtc());
}

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _plainAmount(double value) {
  final rounded = value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(2).replaceAll('.', ',');
  return '$rounded €';
}

bool _isMissingRelation(Object error, String relation) {
  final text = error.toString().toLowerCase();
  return (text.contains('pgrst205') ||
          text.contains('42p01') ||
          text.contains('does not exist') ||
          text.contains('could not find the table') ||
          text.contains('relation')) &&
      text.contains(relation.toLowerCase());
}
