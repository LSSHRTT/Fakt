import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_wrappers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Une offre Premium telle que l'App Store la vend (prix localisé, période,
/// essai). Indépendante du plugin pour que l'écran reste testable.
class PremiumOffer {
  const PremiumOffer({
    required this.id,
    required this.yearly,
    required this.price,
    required this.rawPrice,
    required this.currencySymbol,
    this.trialDays,
    this.product,
  });

  final String id;
  final bool yearly;

  /// Prix affiché par l'App Store, déjà localisé (« 24,99 € »).
  final String price;
  final double rawPrice;
  final String currencySymbol;

  /// Jours d'essai gratuit proposés par l'App Store (null : pas d'essai).
  final int? trialDays;

  final ProductDetails? product;

  String get period => yearly ? 'an' : 'mois';

  /// Prix d'un mois pour l'offre annuelle (« 2,08 € »).
  String get perMonth => formatMoney(rawPrice / 12, currencySymbol);
}

/// « 2,08 € » : virgule décimale et symbole après le montant.
String formatMoney(double value, String symbol) =>
    '${value.toStringAsFixed(2).replaceAll('.', ',')} $symbol';

/// `unverified` : l'App Store a encaissé, mais le serveur n'a pas encore validé.
enum PurchaseResult { success, cancelled, failed, unverified, nothingToRestore }

class PurchaseOutcome {
  const PurchaseOutcome(this.result, [this.message]);

  final PurchaseResult result;
  final String? message;

  bool get ok => result == PurchaseResult.success;
}

/// Achats intégrés (abonnements MyFakt Premium), App Store et Google Play.
///
/// Google Play : le jeton d'achat est vérifié par `validate-purchase` (API
/// Google Play Developer), puis l'achat est confirmé (`completePurchase`),
/// sans quoi Google le rembourse au bout de 3 jours.
///
/// StoreKit 1 sur iOS : le reçu d'app (base64) est vérifié par l'Edge
/// Function `validate-purchase` (verifyReceipt), qui seule peut passer
/// `profiles.is_premium` à vrai (trigger `guard_premium_columns`).
/// Une transaction n'est terminée qu'après validation par le serveur :
/// si la validation échoue, l'App Store la redonne au prochain lancement.
class BillingService {
  BillingService._();

  static final BillingService instance = BillingService._();

  static const monthlyId = 'myfakt_premium_monthly';
  static const yearlyId = 'myfakt_premium_yearly2';
  static const productIds = {monthlyId, yearlyId};

  /// Passe à vrai dès qu'un achat ou une restauration est validé.
  final ValueNotifier<bool> premiumGranted = ValueNotifier(false);

  StreamSubscription<List<PurchaseDetails>>? _sub;
  Completer<PurchaseOutcome>? _pending;
  bool _restoring = false;
  bool _restoredSomething = false;

  InAppPurchase get _iap => InAppPurchase.instance;

  /// À appeler une fois connecté : écoute les achats (y compris ceux qui
  /// attendaient d'être validés depuis un lancement précédent).
  Future<void> start() async {
    if (_sub != null || kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return;
    if (Platform.isIOS) {
      // Doit précéder le premier accès à InAppPurchase.instance.
      // StoreKit 1 : le serveur vérifie le reçu avec verifyReceipt (StoreKit 2
      // renverrait un jeton JWS qu'il ne sait pas encore lire).
      // ignore: deprecated_member_use
      await InAppPurchaseStoreKitPlatform.enableStoreKit1();
    }
    _sub = _iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
      _finish(PurchaseOutcome(PurchaseResult.failed, 'Le store a renvoyé une erreur : $e'));
    });
    // Google Play ne redonne pas tout seul un achat resté sans confirmation
    // (app fermée pendant la validation) : on le redemande au lancement.
    // Seuls les abonnements actifs reviennent ; ils sont revalidés au passage.
    if (Platform.isAndroid) {
      unawaited(_iap.restorePurchases().catchError((Object _) {}));
    }
  }

  String get _storeName => Platform.isAndroid ? 'Google Play' : 'l’App Store';

  Future<List<PremiumOffer>> loadOffers() async {
    await start();
    if (!await _iap.isAvailable()) {
      throw StateError('$_storeName indisponible');
    }
    final response = await _iap.queryProductDetails(productIds);
    if (response.error != null) throw StateError(response.error!.message);
    final offers = [for (final p in basePlansOnly(response.productDetails)) _toOffer(p)]
      ..sort((a, b) => a.yearly == b.yearly ? 0 : (a.yearly ? -1 : 1));
    if (offers.isEmpty) throw StateError('Aucune offre renvoyée par $_storeName');
    return offers;
  }

  /// Google Play renvoie une entrée par forfait de base ET par offre
  /// promotionnelle d'un même abonnement : on garde une entrée par produit,
  /// le forfait de base (prix normal) de préférence.
  @visibleForTesting
  static List<ProductDetails> basePlansOnly(List<ProductDetails> products) {
    final byId = <String, ProductDetails>{};
    for (final p in products) {
      final current = byId[p.id];
      if (current == null || (!_isBasePlan(current) && _isBasePlan(p))) byId[p.id] = p;
    }
    return byId.values.toList();
  }

  static bool _isBasePlan(ProductDetails p) {
    if (p is! GooglePlayProductDetails) return true;
    final index = p.subscriptionIndex;
    final offers = p.productDetails.subscriptionOfferDetails;
    if (index == null || offers == null || index >= offers.length) return true;
    return offers[index].offerId == null;
  }

  /// Décision produit (9 déc.) : pas d'essai gratuit. L'app n'en annonce
  /// jamais, même si une offre d'introduction traîne encore dans App Store
  /// Connect (à supprimer là-bas pour que la feuille de paiement d'Apple ne
  /// la propose pas non plus).
  static const showTrial = false;

  PremiumOffer _toOffer(ProductDetails p) {
    int? trial;
    if (showTrial && p is AppStoreProductDetails) {
      final intro = p.skProduct.introductoryPrice;
      if (intro != null && intro.paymentMode == SKProductDiscountPaymentMode.freeTrail) {
        final period = intro.subscriptionPeriod;
        final perUnit = switch (period.unit) {
          SKSubscriptionPeriodUnit.day => 1,
          SKSubscriptionPeriodUnit.week => 7,
          SKSubscriptionPeriodUnit.month => 30,
          SKSubscriptionPeriodUnit.year => 365,
        };
        trial = period.numberOfUnits * perUnit * intro.numberOfPeriods;
      }
    }
    return PremiumOffer(
      id: p.id,
      yearly: p.id == yearlyId,
      price: p.price,
      rawPrice: p.rawPrice,
      currencySymbol: p.currencySymbol,
      trialDays: trial,
      product: p,
    );
  }

  Future<PurchaseOutcome> buy(PremiumOffer offer) async {
    final product = offer.product;
    if (product == null) return const PurchaseOutcome(PurchaseResult.failed, 'Offre indisponible.');
    if (_pending != null) return _pending!.future;
    _pending = Completer<PurchaseOutcome>();
    final uid = Supabase.instance.client.auth.currentUser?.id;
    try {
      final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product, applicationUserName: uid),
      );
      if (!started) _finish(const PurchaseOutcome(PurchaseResult.failed, 'L’achat n’a pas pu démarrer.'));
    } catch (e) {
      _finish(PurchaseOutcome(PurchaseResult.failed, '$e'));
    }
    return _pending?.future ?? const PurchaseOutcome(PurchaseResult.failed);
  }

  /// « Restaurer les achats » (exigé par Apple). Si l'App Store ne renvoie
  /// aucun abonnement, on le dit au lieu d'attendre indéfiniment.
  Future<PurchaseOutcome> restore() async {
    await start();
    if (_pending != null) return _pending!.future;
    _pending = Completer<PurchaseOutcome>();
    _restoring = true;
    _restoredSomething = false;
    try {
      await _iap.restorePurchases(applicationUserName: Supabase.instance.client.auth.currentUser?.id);
    } catch (e) {
      _finish(PurchaseOutcome(PurchaseResult.failed, '$e'));
    }
    // StoreKit 1 (et parfois Google Play) n'émet rien quand il n'y a rien à restaurer.
    Future<void>.delayed(const Duration(seconds: 12), () {
      if (_restoring && !_restoredSomething) _finish(const PurchaseOutcome(PurchaseResult.nothingToRestore));
    });
    return _pending?.future ?? const PurchaseOutcome(PurchaseResult.failed);
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (!productIds.contains(p.productID)) continue;
      switch (p.status) {
        case PurchaseStatus.pending:
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (p.status == PurchaseStatus.restored) _restoredSomething = true;
          try {
            await _validate(p);
            if (p.pendingCompletePurchase) await _iap.completePurchase(p);
            premiumGranted.value = true;
            _finish(const PurchaseOutcome(PurchaseResult.success));
          } catch (e) {
            // Transaction laissée ouverte : l'App Store la redonnera.
            _finish(const PurchaseOutcome(PurchaseResult.unverified));
          }
        case PurchaseStatus.error:
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
          _finish(PurchaseOutcome(PurchaseResult.failed, p.error?.message));
        case PurchaseStatus.canceled:
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
          _finish(const PurchaseOutcome(PurchaseResult.cancelled));
      }
    }
  }

  Future<void> _validate(PurchaseDetails p) async {
    final res = await Supabase.instance.client.functions.invoke(
      'validate-purchase',
      body: {
        'platform': Platform.isAndroid ? 'android' : 'ios',
        'productId': p.productID,
        'token': p.verificationData.serverVerificationData,
      },
    );
    final data = res.data;
    if (data is! Map || data['is_premium'] != true) {
      throw StateError('Réponse inattendue du serveur');
    }
  }

  void _finish(PurchaseOutcome outcome) {
    _restoring = false;
    final c = _pending;
    _pending = null;
    if (c != null && !c.isCompleted) c.complete(outcome);
  }
}
