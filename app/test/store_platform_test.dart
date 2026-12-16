import 'package:fakt/services/billing_service.dart';
import 'package:fakt/services/store_platform.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

ProductDetails _product(String id, String price) => ProductDetails(
      id: id,
      title: id,
      description: '',
      price: price,
      rawPrice: 0,
      currencyCode: 'EUR',
    );

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android : textes et lien Google Play', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final s = StorePlatform.current;
    expect(s.isAndroid, isTrue);
    expect(s.accountName, 'compte Google');
    expect(s.manageSubscriptionsUrl, contains('play.google.com'));
    expect(s.manageSubscriptionsUrl, contains('com.valentindelaunay.fakt'));
    expect(s.legal(trial: false), contains('Google Play'));
    expect(s.legal(trial: false), isNot(contains('Apple')));
    expect(s.paymentChecks.join(), isNot(contains('Réglages')));
  });

  test('iPhone : textes et lien App Store inchangés', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final s = StorePlatform.current;
    expect(s.isAndroid, isFalse);
    expect(s.manageSubscriptionsUrl, 'https://apps.apple.com/account/subscriptions');
    expect(s.legal(trial: false), contains('compte Apple'));
    expect(s.legal(trial: true), contains('fin de l’essai gratuit'));
  });

  test('une seule offre par abonnement, la première gardée hors Google Play', () {
    final offers = BillingService.basePlansOnly([
      _product(BillingService.monthlyId, '2,99 €'),
      _product(BillingService.yearlyId, '24,99 €'),
      _product(BillingService.yearlyId, '19,99 €'),
    ]);
    expect(offers.map((o) => o.id), [BillingService.monthlyId, BillingService.yearlyId]);
    expect(offers.last.price, '24,99 €');
  });
}
