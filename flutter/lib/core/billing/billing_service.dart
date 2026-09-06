import 'dart:async';
import 'dart:io' show Platform;

import 'package:in_app_purchase/in_app_purchase.dart';

import 'package:fakt/core/config/supabase_client.dart';
import 'package:fakt/core/premium/premium_service.dart';
import 'purchase_logic.dart';

/// Facturation Premium (achats intégrés). I/O uniquement : le store
/// (in_app_purchase), le stream d'achats et l'appel du webhook. La décision de
/// livraison est PURE (purchase_logic.dart, testée).
///
/// Parcours :
///   buy(plan) -> store -> purchaseStream -> (achat abouti) -> validate-purchase
///   (webhook service_role) -> PremiumService.refresh -> onPremiumChanged.
class BillingService {
  BillingService._();
  static final BillingService instance = BillingService._();

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Notifié quand le statut premium vient d'être accordé (rafraîchi en base).
  void Function()? onPremiumGranted;

  /// Notifié en cas d'erreur d'achat (message court, affichable).
  void Function(String message)? onError;

  bool _started = false;

  /// À appeler une fois au démarrage (démarre l'écoute du stream d'achats).
  void start() {
    if (_started) return;
    _started = true;
    _sub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => onError?.call('Achat interrompu : $e'),
    );
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
    _started = false;
  }

  String get _platform => Platform.isIOS ? 'ios' : 'android';

  /// Lance l'achat de l'abonnement correspondant au plan ('month' | 'year').
  /// Renvoie false si le store est indisponible ou le produit introuvable.
  Future<bool> buy(String plan) async {
    if (!await _iap.isAvailable()) {
      onError?.call('Les achats intégrés sont indisponibles sur cet appareil.');
      return false;
    }
    final productId = productIdForPlan(plan);
    final resp = await _iap.queryProductDetails({productId});
    final details = resp.productDetails
        .where((p) => p.id == productId)
        .toList();
    if (details.isEmpty) {
      onError?.call('Offre indisponible pour le moment. Réessaie plus tard.');
      return false;
    }
    final param = PurchaseParam(productDetails: details.first);
    // Abonnement = achat non consommable (renouvelable, restaurable).
    return _iap.buyNonConsumable(purchaseParam: param);
  }

  /// Restaure les achats précédents (obligatoire Apple : bouton « Restaurer »).
  Future<void> restore() => _iap.restorePurchases();

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      final state = _mapState(p.status);

      if (state == PurchaseState.error) {
        onError?.call(p.error?.message ?? "L'achat a échoué.");
      }

      if (shouldDeliver(productId: p.productID, state: state)) {
        await _grantPremium(p);
      }

      // Toujours finaliser les transactions non-pending (évite les rejeux).
      if (p.pendingCompletePurchase && shouldComplete(state)) {
        await _iap.completePurchase(p);
      }
    }
  }

  /// Transmet le reçu au webhook `validate-purchase` qui bascule is_premium en
  /// base (service_role), puis rafraîchit le cache premium local.
  Future<void> _grantPremium(PurchaseDetails p) async {
    try {
      await supabase.functions.invoke(
        'validate-purchase',
        body: {
          'platform': _platform,
          'productId': p.productID,
          'token': p.verificationData.serverVerificationData,
        },
      );
      await PremiumService.instance.isPremium(refresh: true);
      onPremiumGranted?.call();
    } catch (e) {
      onError?.call(
        "Paiement reçu, activation en cours. Si le Premium n'apparaît "
        "pas, relance l'app. ($e)",
      );
    }
  }

  PurchaseState _mapState(PurchaseStatus s) {
    switch (s) {
      case PurchaseStatus.pending:
        return PurchaseState.pending;
      case PurchaseStatus.purchased:
        return PurchaseState.purchased;
      case PurchaseStatus.restored:
        return PurchaseState.restored;
      case PurchaseStatus.canceled:
        return PurchaseState.canceled;
      case PurchaseStatus.error:
        return PurchaseState.error;
    }
  }
}
