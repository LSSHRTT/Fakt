// Compteur de rétention PUR (aucune dépendance) → testable
// (voir test/retention_counter_test.dart).
//
// Objectif produit : ancrer la relation dans la durée (« ça fait X jours que tu
// utilises MyFakt ») pour renforcer l'attachement et réduire le churn.

/// Nombre de jours entiers écoulés entre [start] et [now] (jamais négatif).
int daysSince(DateTime start, DateTime now) {
  final d = now.difference(start).inDays;
  return d < 0 ? 0 : d;
}

/// Libellé affiché sur l'accueil pour le compteur de fidélité.
String loyaltyLabel(int days) {
  if (days <= 0) return 'Tu protèges ton budget depuis aujourd\'hui';
  if (days == 1) return 'Tu protèges ton budget depuis 1 jour';
  return 'Tu protèges ton budget depuis $days jours';
}

/// Libellé de la série de scans (rétention positive, jamais punitif).
String streakLabel(int streak) {
  if (streak <= 1) return 'Série démarrée · 1 scan';
  return 'Série de $streak scans';
}
