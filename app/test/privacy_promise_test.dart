import 'package:fakt/ui/privacy_promise.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('le lien « Tes données sont protégées » ouvre la fiche des engagements', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: PrivacyPromiseLink()))));

    expect(find.text(PrivacyPromise.title), findsOneWidget);
    // Cible tactile d'au moins 44 pt (Apple).
    expect(t.getSize(find.byType(PrivacyPromiseLink)).height, greaterThanOrEqualTo(44));

    await t.tap(find.byType(PrivacyPromiseLink));
    await t.pumpAndSettle();

    expect(find.byType(PrivacyPromiseSheet), findsOneWidget);
    expect(find.text('La photo est supprimée'), findsOneWidget);
    expect(find.text('Aucune IA ne s’entraîne sur ta facture'), findsOneWidget);
    expect(find.text('Lire la politique de confidentialité'), findsOneWidget);

    // La fiche défile : on amène le bouton à l'écran avant de le toucher.
    await t.ensureVisible(find.text('J’ai compris'));
    await t.pumpAndSettle();
    await t.tap(find.text('J’ai compris'));
    await t.pumpAndSettle();
    expect(find.byType(PrivacyPromiseSheet), findsNothing);
  });

  testWidgets('la fiche tient sur un petit iPhone avec le plus grand texte', (t) async {
    t.view.physicalSize = const Size(375, 667) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    await t.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(375, 667), textScaler: TextScaler.linear(2)),
        child: Scaffold(body: PrivacyPromiseSheet()),
      ),
    ));
    await t.pump();

    expect(t.takeException(), isNull);
    expect(find.text('J’ai compris'), findsOneWidget);
  });

  test('engagements : 6 points, aucun ne promet que rien n’est enregistré', () {
    expect(PrivacyPromise.points, hasLength(6));
    for (final (_, title, body) in PrivacyPromise.points) {
      final text = '$title $body'.toLowerCase();
      // L'app garde l'historique des factures : ne jamais écrire le contraire.
      expect(text.contains('rien n’est enregistré'), isFalse);
      expect(text.contains('aucune donnée'), isFalse);
    }
  });
}
