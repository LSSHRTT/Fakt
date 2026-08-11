// Tests widget de la validation des formulaires Auth/Onboarding.
// On teste les chemins d'ERREUR (validation locale), qui n'appellent pas le réseau.
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/auth/presentation/login_screen.dart';
import 'package:fakt/features/auth/presentation/onboarding_screen.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  // pump() et non pumpAndSettle : l'écran login a une animation en boucle
  // (mascotte) qui ne « se stabilise » jamais.
  await tester.pump();
}

void main() {
  group('LoginScreen', () {
    testWidgets('e-mail invalide -> message d\'erreur, pas d\'envoi', (
      tester,
    ) async {
      await _pump(tester, const LoginScreen());
      await tester.enterText(find.byType(TextField), 'pas-un-email');
      await tester.tap(find.text('Recevoir mon code'));
      await tester.pump();
      expect(find.text('Adresse e-mail invalide'), findsOneWidget);
    });

    testWidgets('affiche le champ e-mail et le bouton', (tester) async {
      await _pump(tester, const LoginScreen());
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Recevoir mon code'), findsOneWidget);
    });
  });

  group('OnboardingScreen', () {
    testWidgets('code postal invalide -> message d\'erreur', (tester) async {
      await _pump(tester, const OnboardingScreen());
      await tester.enterText(find.byType(TextField), '123'); // trop court
      await tester.tap(find.text('Commencer'));
      await tester.pump();
      expect(find.text('Code postal invalide (5 chiffres)'), findsOneWidget);
    });

    testWidgets('code postal non numérique -> message d\'erreur', (
      tester,
    ) async {
      await _pump(tester, const OnboardingScreen());
      await tester.enterText(find.byType(TextField), 'ABCDE');
      await tester.tap(find.text('Commencer'));
      await tester.pump();
      expect(find.text('Code postal invalide (5 chiffres)'), findsOneWidget);
    });
  });
}
