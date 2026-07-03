import '../../../core/config/supabase_client.dart';

/// Une alerte de surveillance de prix (hausse détectée par le cron serveur,
/// stockée dans `price_alerts`). I/O seul ici ; le modèle reste simple.
class PriceAlert {
  final String id;
  final String category;
  final double previousMonthly;
  final double currentMonthly;
  final double deltaMonthly;
  final double deltaPct; // 0.10 = +10 %
  final String? previousProvider;
  final DateTime? createdAt;
  final String status; // new | seen | dismissed

  const PriceAlert({
    required this.id,
    required this.category,
    required this.previousMonthly,
    required this.currentMonthly,
    required this.deltaMonthly,
    required this.deltaPct,
    required this.status,
    this.previousProvider,
    this.createdAt,
  });

  double get deltaAnnual => deltaMonthly * 12;

  factory PriceAlert.fromRow(Map<String, dynamic> r) {
    double num_(Object? v) =>
        v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
    DateTime? date_(Object? v) => v is String ? DateTime.tryParse(v) : null;
    return PriceAlert(
      id: r['id'].toString(),
      category: (r['category'] ?? '').toString(),
      previousMonthly: num_(r['previous_monthly']),
      currentMonthly: num_(r['current_monthly']),
      deltaMonthly: num_(r['delta_monthly']),
      deltaPct: num_(r['delta_pct']),
      previousProvider: (r['previous_provider'] as String?)?.isNotEmpty == true
          ? r['previous_provider'] as String
          : null,
      createdAt: date_(r['created_at']),
      status: (r['status'] ?? 'new').toString(),
    );
  }
}

/// Accès aux alertes de surveillance de l'utilisateur. RLS garantit qu'on ne
/// voit/màj que les siennes ; la création se fait côté serveur (service_role).
class PriceAlertsRepository {
  /// Alertes non ignorées (new + seen), les plus récentes d'abord.
  Future<List<PriceAlert>> list() async {
    try {
      final rows = await supabase
          .from('price_alerts')
          .select(
            'id, category, previous_monthly, current_monthly, delta_monthly, '
            'delta_pct, previous_provider, created_at, status',
          )
          .neq('status', 'dismissed')
          .order('created_at', ascending: false)
          .limit(50);
      return List<Map<String, dynamic>>.from(rows)
          .map(PriceAlert.fromRow)
          .toList();
    } catch (_) {
      return const []; // hors-ligne / non connecté : liste vide plutôt qu'erreur
    }
  }

  /// Nombre d'alertes NON LUES (badge). 0 si erreur/hors-ligne.
  Future<int> unseenCount() async {
    try {
      final rows = await supabase
          .from('price_alerts')
          .select('id')
          .eq('status', 'new');
      return List.from(rows).length;
    } catch (_) {
      return 0;
    }
  }

  /// Marque toutes les alertes « new » comme « seen » (à l'ouverture du feed).
  Future<void> markAllSeen() async {
    try {
      await supabase
          .from('price_alerts')
          .update({'status': 'seen'}).eq('status', 'new');
    } catch (_) {/* non bloquant */}
  }

  /// Ignore définitivement une alerte.
  Future<void> dismiss(String id) async {
    try {
      await supabase
          .from('price_alerts')
          .update({'status': 'dismissed'}).eq('id', id);
    } catch (_) {/* non bloquant */}
  }
}
