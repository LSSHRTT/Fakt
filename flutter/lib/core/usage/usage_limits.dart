// Logique PURE des quotas du plan gratuit (aucune dépendance réseau/Flutter) →
// testable (voir test/usage_limits_test.dart).
//
// Modèle freemium (docs monétisation) : on laisse l'utilisateur PROUVER la
// valeur (quelques scans gratuits), puis on convertit. Premium = illimité.
// Comptage réel côté base (created_at du mois en cours) : pas contournable par
// une réinstallation, lié au compte.

/// Scans gratuits par mois calendaire.
const int kFreeScansPerMonth = 3;

/// Lettres de résiliation gratuites par mois calendaire (cohérent paywall).
const int kFreeLettersPerMonth = 1;

/// Autorisé à scanner ? (premium = toujours ; sinon sous le quota mensuel).
bool canScan({
  required int usedThisMonth,
  required bool isPremium,
  int limit = kFreeScansPerMonth,
}) =>
    isPremium || usedThisMonth < limit;

/// Autorisé à générer une lettre ?
bool canGenerateLetter({
  required int usedThisMonth,
  required bool isPremium,
  int limit = kFreeLettersPerMonth,
}) =>
    isPremium || usedThisMonth < limit;

/// Scans gratuits restants ce mois (-1 = illimité pour les premium).
int remaining({
  required int usedThisMonth,
  required bool isPremium,
  required int limit,
}) {
  if (isPremium) return -1;
  final left = limit - usedThisMonth;
  return left < 0 ? 0 : left;
}
