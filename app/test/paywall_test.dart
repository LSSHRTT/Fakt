import 'package:fakt/screens/paywall_screen.dart';
import 'package:fakt/services/billing_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _offers = [
  PremiumOffer(id: BillingService.monthlyId, yearly: false, price: '2,99 €', rawPrice: 2.99, currencySymbol: '€', trialDays: 7),
  PremiumOffer(id: BillingService.yearlyId, yearly: true, price: '24,99 €', rawPrice: 24.99, currencySymbol: '€', trialDays: 7),
];

Widget _app({List<PremiumOffer> offers = _offers, PaywallReason reason = PaywallReason.browse, double savings = 0, DateTime? resetsOn, Future<PurchaseOutcome> Function(PremiumOffer)? purchase}) =>
    MaterialApp(
      home: PaywallScreen(
        reason: reason,
        savingsFound: savings,
        resetsOn: resetsOn,
        loadOffers: () async => offers.toList(),
        purchase: purchase ?? (_) async => const PurchaseOutcome(PurchaseResult.cancelled),
        restore: () async => const PurchaseOutcome(PurchaseResult.nothingToRestore),
      ),
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('prix, période, essai, restaurer, liens légaux et fermeture', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 1400));
    await t.pumpWidget(_app());
    await _settle(t);
    expect(find.textContaining('100 analyses par mois'), findsOneWidget);
    expect(find.textContaining('illimité'), findsNothing);
    expect(find.text('Annuel'), findsOneWidget);
    expect(find.text('Mensuel'), findsOneWidget);
    expect(find.textContaining('soit 2,08'), findsOneWidget);
    expect(find.textContaining('Meilleure offre · −30'), findsOneWidget);
    // L'annuel est choisi par défaut : prix et période sous le bouton.
    expect(find.text('Puis 24,99 €/an. Sans engagement.'), findsOneWidget);
    expect(find.text('Essayer 7 jours gratuits'), findsOneWidget);
    expect(find.text('Restaurer'), findsOneWidget);
    expect(find.text('Conditions d’utilisation'), findsOneWidget);
    expect(find.text('Confidentialité'), findsOneWidget);
    expect(find.bySemanticsLabel('Fermer'), findsOneWidget);
  });

  testWidgets('sans essai dans l’App Store : aucune mention d’essai', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 1400));
    const noTrial = [
      PremiumOffer(id: BillingService.monthlyId, yearly: false, price: '2,99 €', rawPrice: 2.99, currencySymbol: '€'),
      PremiumOffer(id: BillingService.yearlyId, yearly: true, price: '24,99 €', rawPrice: 24.99, currencySymbol: '€'),
    ];
    await t.pumpWidget(_app(offers: noTrial));
    await _settle(t);
    expect(find.text('Passer à Premium'), findsOneWidget);
    expect(find.text('24,99 €/an, renouvelé automatiquement. Sans engagement.'), findsOneWidget);
    expect(find.textContaining('gratuit'), findsNothing);
    expect(find.textContaining('essai'), findsNothing);
  });

  testWidgets('choisir le mensuel met à jour le prix sous le bouton', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 1400));
    await t.pumpWidget(_app());
    await _settle(t);
    await t.tap(find.text('Mensuel'));
    await _settle(t);
    expect(find.text('Puis 2,99 €/mois. Sans engagement.'), findsOneWidget);
  });

  testWidgets('accroche honnête quand le quota est épuisé', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 1400));
    await t.pumpWidget(_app(reason: PaywallReason.quota, savings: 216));
    await _settle(t);
    expect(find.textContaining('216'), findsOneWidget);
    expect(find.textContaining('analyses du mois sont utilisées'), findsOneWidget);
  });

  testWidgets('achat validé : écran de bienvenue', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 1400));
    await t.pumpWidget(_app(purchase: (_) async => const PurchaseOutcome(PurchaseResult.success)));
    await _settle(t);
    await t.tap(find.text('Essayer 7 jours gratuits'));
    await _settle(t);
    expect(find.text('Bienvenue dans Premium'), findsOneWidget);
    expect(find.textContaining('en comptant celles déjà faites'), findsOneWidget);
  });

  testWidgets('quota : la date de retour des analyses est dite', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 1400));
    await t.pumpWidget(_app(reason: PaywallReason.quota, resetsOn: DateTime(2027, 1, 1)));
    await _settle(t);
    expect(find.textContaining('Elles reviennent le 1er janvier'), findsOneWidget);
  });

  testWidgets('paiement refusé : quoi vérifier et support', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 1400));
    await t.pumpWidget(_app(purchase: (_) async => const PurchaseOutcome(PurchaseResult.failed)));
    await _settle(t);
    await t.tap(find.text('Essayer 7 jours gratuits'));
    await _settle(t);
    expect(find.text('Le paiement n’a pas abouti'), findsOneWidget);
    expect(find.text('Aucun montant n’a été débité.'), findsOneWidget);
    expect(find.text('Contacter le support'), findsOneWidget);
  });

  testWidgets('payé mais pas encore validé : rassure et propose Restaurer', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 1400));
    await t.pumpWidget(_app(purchase: (_) async => const PurchaseOutcome(PurchaseResult.unverified)));
    await _settle(t);
    await t.tap(find.text('Essayer 7 jours gratuits'));
    await _settle(t);
    expect(find.text('Paiement reçu, activation en cours'), findsOneWidget);
    expect(find.text('Tu ne seras pas débité une seconde fois'), findsOneWidget);
  });
}
