import 'package:fakt/features/history/core/config/supabase_client.dart';
import 'package:fakt/features/history/scan/domain/analysis_outcome.dart';

/// Re-consultation d'une facture de l'historique (fonctionnalité premium).
///
/// On ne re-scanne PAS l'image (supprimée après extraction) : on rejoue le
/// résultat à partir du JSON conservé (`bills.raw_extraction`) et on recalcule
/// la comparaison + les offres du moment via `compare-bill` (best-effort).
class HistoryRepository {
  /// Charge la liste des factures (colonnes nécessaires à la liste + au rejeu).
  Future<List<Map<String, dynamic>>> list() async {
    final rows = await supabase
        .from('bills')
        .select(
          'id, category, provider_raw_name, total_amount_incl_tax, created_at, raw_extraction',
        )
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Rejoue le résultat d'une facture stockée -> AnalysisOutcome prêt pour l'UI.
  /// Renvoie null si le JSON d'extraction est absent (facture trop ancienne).
  Future<AnalysisOutcome?> replay(Map<String, dynamic> billRow) async {
    final billId = billRow['id'] as String?;
    final raw = billRow['raw_extraction'];
    if (raw is! Map) return null; // pas de JSON conservé -> rejeu impossible

    Map<String, dynamic> comparison = {'comparison_available': false};
    if (billId != null) {
      try {
        final compare = await supabase.functions.invoke(
          'compare-bill',
          body: {'billId': billId},
        );
        if (compare.data is Map) {
          comparison = Map<String, dynamic>.from(compare.data as Map);
        }
      } catch (_) {
        comparison = {
          'comparison_available': false,
          'reason': 'comparison_failed',
        };
      }
    }

    return parseAnalysis({
      'bill_id': billId,
      'extract': {'raw_extraction': Map<String, dynamic>.from(raw)},
      'comparison': comparison,
    });
  }
}
