// Formatage monétaire centralisé (Dart PUR, aucune dépendance Flutter) afin
// d'être partagé par l'UI ET la logique testable (ex. notification_planner).
// Évite les 3 helpers `_eur`/`_euros` dupliqués auparavant.

/// Montant arrondi à l'euro entier : `42 €`. Renvoie `—` si null (option).
String euros(num? value, {String nullPlaceholder = '—'}) {
  if (value == null) return nullPlaceholder;
  return '${value.round()} €';
}

/// Montant « intelligent » : entier si rond (`5 €`), sinon 1 décimale avec
/// virgule française (`5,4 €`). Utilisé pour les petits deltas mensuels.
String eurosSmart(num value) {
  final r = (value * 10).round() / 10;
  final s = r == r.roundToDouble()
      ? r.round().toString()
      : r.toStringAsFixed(1).replaceAll('.', ',');
  return '$s €';
}
