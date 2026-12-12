import 'package:fakt/models.dart';
import 'package:fakt/screens/result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 25; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('forfait mobile au volume inconnu : on demande les Go, pas d’offres', (tester) async {
    tester.view.physicalSize = const Size(750, 1334);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: ResultScreen(
        billId: 'b1',
        bill: Bill(id: 'b1', category: 'telecom_mobile', provider: 'Free Mobile', monthly: 19.99, planName: 'Forfait Free 5G+'),
        comparison: Comparison(available: false, reason: 'needs_data_volume', needsDataVolume: true),
      ),
    ));
    await _settle(tester);
    expect(find.text('Combien de Go dans ton forfait ?'), findsOneWidget);
    expect(find.text('Volume inconnu'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Illimité'), 200);
    expect(find.text('Illimité'), findsOneWidget);
    expect(find.text('350 Go'), findsOneWidget);
    expect(find.textContaining('box internet'), findsOneWidget);
  });

  testWidgets('forfait illimité connu : affiché comme retenu', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: ResultScreen(
        billId: 'b2',
        bill: Bill(id: 'b2', category: 'telecom_mobile', provider: 'Free Mobile', monthly: 29.99),
        comparison: Comparison(available: true, wellPositioned: true, dataUnlimited: true),
      ),
    ));
    await _settle(tester);
    expect(find.text('Illimité'), findsNWidgets(2)); // valeur retenue + puce sélectionnée
  });

  testWidgets('mutuelle sans nombre de personnes : on le demande', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: ResultScreen(
        billId: 'b3',
        bill: Bill(id: 'b3', category: 'assurance_sante', provider: 'Harmonie Mutuelle', monthly: 140),
        comparison: Comparison(available: false, reason: 'needs_persons', needsPersons: true),
      ),
    ));
    await _settle(tester);
    expect(find.text('Combien de personnes couvertes ?'), findsOneWidget);
    expect(find.text('À préciser'), findsOneWidget);
    expect(find.text('6+'), findsOneWidget);
  });
}
