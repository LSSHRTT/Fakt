// Logique PURE de la facturation Premium côté app (aucune dépendance
// in_app_purchase/réseau) → testable (voir test/purchase_logic_test.dart).
//
// Miroir de _shared/entitlement.ts (mêmes identifiants produit). L'I/O (store,
// stream d'achats, appel du webhook) est dans billing_service.dart.

/// Abonnement mensuel (App Store Connect / Play Console).
const String kProductMonthly = 'myfakt_premium_monthly';

/// Abonnement annuel. Le suffixe « 2 » est définitif : l'ID d'origine
/// (`myfakt_premium_yearly`) a été supprimé dans App Store Connect et un ID
/// supprimé est irréutilisable chez Apple — ne pas « corriger » en retirant le 2.
const String kProductYearly = 'myfakt_premium_yearly2';

/// Tous les identifiants produit à charger auprès du store.
const Set<String> kPremiumProductIds = {kProductMonthly, kProductYearly};

/// Produit correspondant à un plan du paywall ('month' | 'year').
String productIdForPlan(String plan) =>
    plan == 'year' ? kProductYearly : kProductMonthly;

/// Plan associé à un identifiant produit (null si inconnu).
String? planForProductId(String productId) {
  if (productId == kProductMonthly) return 'month';
  if (productId == kProductYearly) return 'year';
  return null;
}

/// Cet identifiant correspond-il à un abonnement Premium connu ?
bool isPremiumProduct(String? productId) =>
    productId != null && kPremiumProductIds.contains(productId);

/// Statuts d'achat pertinents (miroir de PurchaseStatus d'in_app_purchase, mais
/// découplé pour tester la décision sans dépendre du plugin).
enum PurchaseState { pending, purchased, restored, error, canceled }

/// Faut-il livrer le contenu (accorder le premium) pour cet achat ?
/// Vrai uniquement pour un achat/restauration ABOUTI d'un produit Premium connu.
bool shouldDeliver({required String productId, required PurchaseState state}) {
  if (!isPremiumProduct(productId)) return false;
  return state == PurchaseState.purchased || state == PurchaseState.restored;
}

/// Faut-il finaliser (completePurchase) la transaction auprès du store ?
/// On finalise tout achat non « pending » (abouti, restauré, erreur, annulé)
/// pour ne pas laisser de transaction en attente qui rejouerait à l'infini.
bool shouldComplete(PurchaseState state) => state != PurchaseState.pending;
