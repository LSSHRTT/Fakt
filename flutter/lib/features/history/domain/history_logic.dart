// Logique PURE de filtrage/tri de l'historique des factures (aucune dépendance
// Flutter) → testable. L'UI (champ de recherche, menu de tri) est dans
// history_screen.dart.

/// Critères de tri de la liste des factures.
enum BillSort { dateDesc, dateAsc, amountDesc, amountAsc }

extension BillSortLabel on BillSort {
  String get label => switch (this) {
    BillSort.dateDesc => 'Plus récentes',
    BillSort.dateAsc => 'Plus anciennes',
    BillSort.amountDesc => 'Montant décroissant',
    BillSort.amountAsc => 'Montant croissant',
  };
}

String _s(Object? v) => (v ?? '').toString().toLowerCase();

double _amount(Map<String, dynamic> b) {
  final v = b['total_amount_incl_tax'];
  if (v is num) return v.toDouble();
  return double.tryParse('${v ?? ''}') ?? 0;
}

/// Filtre par requête (nom du fournisseur OU clé de catégorie) puis trie.
/// La recherche est insensible à la casse ; « mobile » retrouve
/// « telecom_mobile », « assurance » retrouve « assurance_auto », etc.
List<Map<String, dynamic>> filterAndSortBills(
  List<Map<String, dynamic>> bills, {
  String query = '',
  BillSort sort = BillSort.dateDesc,
}) {
  final q = query.trim().toLowerCase();
  final out = q.isEmpty
      ? List<Map<String, dynamic>>.from(bills)
      : bills
            .where(
              (b) =>
                  _s(b['provider_raw_name']).contains(q) ||
                  _s(b['category']).contains(q),
            )
            .toList();

  switch (sort) {
    case BillSort.dateDesc:
      out.sort((a, b) => _s(b['created_at']).compareTo(_s(a['created_at'])));
    case BillSort.dateAsc:
      out.sort((a, b) => _s(a['created_at']).compareTo(_s(b['created_at'])));
    case BillSort.amountDesc:
      out.sort((a, b) => _amount(b).compareTo(_amount(a)));
    case BillSort.amountAsc:
      out.sort((a, b) => _amount(a).compareTo(_amount(b)));
  }
  return out;
}
