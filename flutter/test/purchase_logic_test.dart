import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/billing/purchase_logic.dart';

void main() {
  group('productIdForPlan / planForProductId', () {
    test('mapping plan <-> produit', () {
      expect(productIdForPlan('year'), kProductYearly);
      expect(productIdForPlan('month'), kProductMonthly);
      // Tout ce qui n'est pas 'year' retombe sur le mensuel (défaut sûr).
      expect(productIdForPlan('autre'), kProductMonthly);

      expect(planForProductId(kProductYearly), 'year');
      expect(planForProductId(kProductMonthly), 'month');
      expect(planForProductId('inconnu'), isNull);
    });
  });

  group('isPremiumProduct', () {
    test('reconnaît les abonnements Premium', () {
      expect(isPremiumProduct(kProductMonthly), isTrue);
      expect(isPremiumProduct(kProductYearly), isTrue);
      expect(isPremiumProduct('autre'), isFalse);
      expect(isPremiumProduct(null), isFalse);
    });
  });

  group('shouldDeliver', () {
    test(
      'livre uniquement un achat/restauration abouti d\'un produit connu',
      () {
        expect(
          shouldDeliver(
            productId: kProductYearly,
            state: PurchaseState.purchased,
          ),
          isTrue,
        );
        expect(
          shouldDeliver(
            productId: kProductMonthly,
            state: PurchaseState.restored,
          ),
          isTrue,
        );
      },
    );

    test('ne livre pas les états non aboutis', () {
      for (final s in [
        PurchaseState.pending,
        PurchaseState.error,
        PurchaseState.canceled,
      ]) {
        expect(shouldDeliver(productId: kProductYearly, state: s), isFalse);
      }
    });

    test('ne livre jamais un produit inconnu', () {
      expect(
        shouldDeliver(productId: 'hack', state: PurchaseState.purchased),
        isFalse,
      );
    });
  });

  group('shouldComplete', () {
    test('finalise tout sauf pending', () {
      expect(shouldComplete(PurchaseState.pending), isFalse);
      expect(shouldComplete(PurchaseState.purchased), isTrue);
      expect(shouldComplete(PurchaseState.restored), isTrue);
      expect(shouldComplete(PurchaseState.error), isTrue);
      expect(shouldComplete(PurchaseState.canceled), isTrue);
    });
  });
}
