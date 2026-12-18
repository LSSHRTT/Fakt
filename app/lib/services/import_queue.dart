import '../models.dart';
import '../radar.dart';
import 'bill_service.dart';

typedef PageRange = ({int first, int last});

/// On coche le début de chaque nouvelle facture. La première page est
/// implicite et aucune page ne peut se perdre ou être comptée deux fois.
List<PageRange> invoiceRanges(int pages, Set<int> starts) {
  if (pages < 1 || starts.any((n) => n < 2 || n > pages)) {
    throw ArgumentError('Numéro de page invalide');
  }
  final limits = [1, ...starts, pages + 1]..sort();
  return [
    for (var i = 1; i < limits.length; i++)
      (first: limits[i - 1], last: limits[i] - 1),
  ];
}

typedef ImportResult = ({String billId, Bill? bill, double saving, String? warning});

class ImportEntry<T> {
  ImportEntry(this.source);

  final T source;
  bool selected = true;
  String? error;
  ImportResult? result;
  bool duplicate = false;
}

/// Le fichier suivant n’est lu qu’une fois le précédent terminé.
/// Les résultats et les échecs restent disponibles même après une interruption.
class ImportQueue<T> {
  ImportQueue(List<T> sources) : entries = [for (final source in sources) ImportEntry<T>(source)];

  final List<ImportEntry<T>> entries;
  bool running = false;
  bool stopping = false;
  ImportEntry<T>? current;
  String? interruption;
  int started = 0;
  int total = 0;

  int get selected => entries.where((e) => e.selected && e.result == null).length;

  /// La même facture peut figurer plusieurs fois dans le lot.
  void updateResult(ImportResult updated) {
    for (final entry in entries) {
      if (entry.result?.billId == updated.billId) entry.result = updated;
    }
  }

  /// Une priorité unique. Additionner les mois d’un même contrat gonflerait le gain.
  ImportEntry<T>? get priority {
    // Comme dans le tableau de bord, on garde la facture la plus récente
    // avant de filtrer les gains, même si son contrat est déjà bien placé.
    final bills = <Bill>[];
    for (final entry in entries) {
      final bill = entry.result?.bill;
      if (!entry.duplicate && bill != null) bills.add(bill);
    }
    final latest = Radar(bills).contracts.map((c) => c.bill.id).toSet();
    ImportEntry<T>? best;
    for (final entry in entries) {
      final result = entry.result;
      if (result == null || entry.duplicate || result.warning != null) continue;
      if (!latest.contains(result.billId) || result.bill?.currency != 'EUR') continue;
      if (result.saving > (best?.result?.saving ?? 0)) best = entry;
    }
    return best;
  }

  void stop() {
    if (running) stopping = true;
  }

  Future<void> run({
    required Future<int> Function() remaining,
    required Future<ImportResult> Function(T) analyze,
    required void Function() changed,
  }) async {
    if (running || selected == 0) return;
    final pending = entries.where((e) => e.selected && e.result == null).toList();
    final known = {for (final e in entries) if (e.result != null) e.result!.billId};
    running = true;
    stopping = false;
    interruption = null;
    started = 0;
    total = pending.length;
    try {
      for (final entry in pending) {
        if (stopping) break;
        current = entry;
        started++;
        entry.error = null;
        changed();
        try {
          // Autres appareils, changement de mois, échec et doublon : seuls les
          // compteurs serveur permettent de savoir s’il reste une analyse.
          if (await remaining() <= 0) {
            interruption = 'Toutes tes analyses du mois sont utilisées.';
            break;
          }
        } catch (_) {
          interruption = 'Compteur indisponible. Vérifie ta connexion puis réessaie.';
          break;
        }
        if (stopping) break;
        try {
          final result = await analyze(entry.source);
          entry.result = result;
          entry.duplicate = !known.add(result.billId);
        } on UserFacingError catch (e) {
          if (e.quota) {
            interruption = e.message;
            break;
          }
          entry.error = e.message;
        } catch (_) {
          entry.error = 'Analyse interrompue. Vérifie ta connexion puis réessaie.';
        }
        // Un échec ne part jamais en boucle. L’utilisateur peut le recocher.
        entry.selected = false;
      }
    } finally {
      running = false;
      stopping = false;
      current = null;
      changed();
    }
  }
}
