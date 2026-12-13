import 'models.dart';

/// Une économie réellement constatée : deux factures successives de la même
/// catégorie, chez deux fournisseurs différents, la nouvelle moins chère.
class ConfirmedSaving {
  const ConfirmedSaving({required this.category, required this.from, required this.to, required this.perYear});

  final String category;
  final String from;
  final String to;

  /// (ancien prix mensuel − nouveau) × 12, arrondi à l'euro.
  final double perYear;
}

String _norm(String? s) => (s ?? '').trim().toLowerCase();

/// Économies vérifiées à partir des factures scannées (avant / après un changement).
/// Seule la dernière paire de chaque catégorie compte, pour ne pas additionner
/// deux fois le même changement.
List<ConfirmedSaving> confirmedSavings(List<Bill> bills) {
  final byCategory = <String, List<Bill>>{};
  for (final b in bills) {
    if (b.createdAt == null || b.monthly == null || _norm(b.provider).isEmpty) continue;
    byCategory.putIfAbsent(b.category, () => []).add(b);
  }
  final out = <ConfirmedSaving>[];
  for (final e in byCategory.entries) {
    final list = e.value..sort((a, b) => a.createdAt!.compareTo(b.createdAt!));
    for (var i = list.length - 1; i > 0; i--) {
      final after = list[i];
      final before = list[i - 1];
      if (_norm(after.provider) == _norm(before.provider)) continue;
      final perYear = ((before.monthly! - after.monthly!) * 12).roundToDouble();
      if (perYear >= 1) {
        out.add(ConfirmedSaving(category: e.key, from: before.provider!, to: after.provider!, perYear: perYear));
      }
      break;
    }
  }
  out.sort((a, b) => b.perYear.compareTo(a.perYear));
  return out;
}
