// Tests widget de l'écran de chargement (splash) + sa redirection automatique.
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:fakt/features/splash/presentation/splash_screen.dart';

/// Petit routeur de test : /splash (l'écran testé) puis / (destination factice)
/// pour vérifier que le splash redirige bien de lui-même.
GoRouter _router() => GoRouter(
      initialLocation: '/splash',
      routes: [
        GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('ACCUEIL')),
        ),
      ],
    );

void main() {
  testWidgets('affiche la marque MyFakt et le slogan', (tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: _router()));
    await tester.pump(); // 1re frame (avant la fin du maintien)

    expect(find.text('MyFakt'), findsOneWidget);
    expect(find.text('Scanne tes factures, paie moins cher.'), findsOneWidget);
    expect(find.byIcon(Icons.receipt_long_rounded), findsOneWidget);
    expect(find.text('ACCUEIL'), findsNothing); // pas encore redirigé

    // Draine le timer de redirection pour éviter un "pending timer".
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
  });

  testWidgets('redirige automatiquement vers / après le maintien', (tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: _router()));
    await tester.pump();

    // Laisse passer le maintien (850 ms) + la transition.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.text('ACCUEIL'), findsOneWidget);
    expect(find.text('MyFakt'), findsNothing);
  });
}
