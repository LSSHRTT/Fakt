import 'package:fakt/core/config/supabase_client.dart';
import 'package:fakt/core/premium/premium_service.dart';
import 'usage_limits.dart' as limits;

/// Compte l'usage du mois en cours (scans, lettres) depuis la base — donc lié
/// au compte et non contournable par une réinstallation. Combine avec le statut
/// premium pour décider des quotas. La logique de décision est PURE
/// (usage_limits.dart), ici on ne fait que l'I/O.
class UsageService {
  UsageService._();
  static final UsageService instance = UsageService._();

  String get _startOfMonthIso {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1).toUtc().toIso8601String();
  }

  Future<int> _countThisMonth(String table) async {
    try {
      final rows = await supabase
          .from(table)
          .select('id')
          .gte('created_at', _startOfMonthIso);
      return (rows as List).length;
    } catch (_) {
      return 0; // en cas d'erreur réseau, ne pas bloquer abusivement
    }
  }

  Future<int> scansThisMonth() => _countThisMonth('bills');
  Future<int> lettersThisMonth() => _countThisMonth('generated_letters');

  /// L'utilisateur peut-il lancer un nouveau scan ?
  Future<bool> canScan() async {
    if (await PremiumService.instance.isPremium()) return true;
    return limits.canScan(
      usedThisMonth: await scansThisMonth(),
      isPremium: false,
    );
  }

  /// Scans gratuits restants ce mois (-1 = illimité).
  Future<int> remainingScans() async {
    final premium = await PremiumService.instance.isPremium();
    if (premium) return -1;
    return limits.remaining(
      usedThisMonth: await scansThisMonth(),
      isPremium: false,
      limit: limits.kFreeScansPerMonth,
    );
  }

  /// L'utilisateur peut-il générer une nouvelle lettre ?
  Future<bool> canGenerateLetter() async {
    if (await PremiumService.instance.isPremium()) return true;
    return limits.canGenerateLetter(
      usedThisMonth: await lettersThisMonth(),
      isPremium: false,
    );
  }
}
