import 'package:fakt/savings_goal.dart';
import 'package:fakt/screens/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('objectifs : clés uniques et retrouvables', () {
    final keys = SavingsGoal.all.map((g) => g.key).toSet();
    expect(keys.length, SavingsGoal.all.length);
    expect(SavingsGoal.of('vacances')?.reminder, 'des vacances');
    expect(SavingsGoal.of(null), isNull);
    expect(SavingsGoal.of('inconnu'), isNull);
  });

  testWidgets('onboarding : étape objectif, facultative, sans débordement sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(750, 1334); // iPhone SE
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: OnboardingScreen(onDone: () {})));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('On va faire baisser tes factures'), findsOneWidget);

    await tester.tap(find.text('Continuer'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Et avec l’argent récupéré ?'), findsOneWidget);
    expect(find.text('Passer'), findsOneWidget);

    await tester.tap(find.textContaining('Des vacances'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Passer'), findsNothing);
    expect(find.text('Continuer'), findsWidgets);
  });
}
