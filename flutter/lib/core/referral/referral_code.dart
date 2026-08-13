// Logique PURE du parrainage côté app (aucune dépendance Flutter/réseau) →
// testable (voir test/referral_code_test.dart). Miroir de _shared/referral.ts.

/// Jours de Premium offerts de chaque côté (affichage). Doit rester cohérent
/// avec REFERRAL_REWARD_DAYS côté serveur.
const int kReferralRewardDays = 30;

/// Normalise un code saisi : sans espaces, majuscules.
String normalizeReferralCode(String input) =>
    input.replaceAll(RegExp(r'\s+'), '').toUpperCase();

/// Format attendu : 6 caractères hexadécimaux majuscules.
bool isValidReferralCode(String code) =>
    RegExp(r'^[0-9A-F]{6}$').hasMatch(code);

/// Message de partage prêt à l'emploi (partagé via share_plus).
String referralShareMessage(String code) =>
    'Je t\'offre $kReferralRewardDays jours de MyFakt Premium 🎁\n'
    'MyFakt scanne tes factures et te dit où tu paies trop cher.\n'
    'Installe l\'app et entre mon code parrainage : $code';
