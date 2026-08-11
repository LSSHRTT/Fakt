// Tests widget de l'écran Lettre (docs/05).
// On teste le rendu et le pré-remplissage, sans déclencher la génération PDF (réseau).
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/extraction/domain/bill.dart';
import 'package:fakt/features/actions/presentation/letter_screen.dart';

Bill _bill(BillCategory cat) => Bill(
  category: cat,
  provider: const ProviderInfo(name: 'Orange', rawName: 'Orange'),
  customer: const CustomerInfo(
    name: 'M. Martin',
    postalCode: '75011',
    contractNumber: 'C123',
  ),
  billing: const Billing(totalAmountInclTax: 24.99),
  contract: const Contract(planName: 'Forfait 100 Go'),
  confidence: const Confidence(overall: 0.9, totalAmount: 0.9),
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('télécom : titre Chatel + préavis 10 jours affiché', (
    tester,
  ) async {
    await _pump(tester, LetterScreen(bill: _bill(BillCategory.telecom_mobile)));
    expect(find.textContaining('Prise d\'effet estimée'), findsOneWidget);
    expect(find.textContaining('préavis 10 j'), findsOneWidget);
    expect(find.text('Générer et partager le PDF'), findsOneWidget);
  });

  testWidgets('champs pré-remplis depuis la facture', (tester) async {
    await _pump(tester, LetterScreen(bill: _bill(BillCategory.telecom_mobile)));
    expect(find.text('M. Martin'), findsOneWidget); // nom
    expect(find.text('75011'), findsOneWidget); // code postal
    expect(find.text('C123'), findsOneWidget); // n° de contrat
  });

  testWidgets('assurance auto : préavis 30 jours (Loi Hamon)', (tester) async {
    await _pump(tester, LetterScreen(bill: _bill(BillCategory.assurance_auto)));
    expect(find.textContaining('préavis 30 j'), findsOneWidget);
  });

  testWidgets('assurance Hamon : avertit qu\'il faut + d\'1 an de contrat', (
    tester,
  ) async {
    await _pump(tester, LetterScreen(bill: _bill(BillCategory.assurance_auto)));
    expect(find.textContaining('après 1 an de contrat'), findsOneWidget);
  });

  testWidgets('télécom : pas d\'avertissement « 1 an »', (tester) async {
    await _pump(tester, LetterScreen(bill: _bill(BillCategory.telecom_mobile)));
    expect(find.textContaining('après 1 an de contrat'), findsNothing);
  });

  testWidgets('avertissement « pas un conseil juridique » présent', (
    tester,
  ) async {
    await _pump(tester, LetterScreen(bill: _bill(BillCategory.electricite)));
    expect(find.textContaining('pas un conseil juridique'), findsOneWidget);
  });
}
