import 'package:fakt/models.dart';
import 'package:fakt/screens/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 15; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('réponse serveur : offres, estimation, limite gratuite', () {
    final r = SearchResult.fromJson({
      'headline': 'Les forfaits illimités les moins chers',
      'facts': ['Prix relevés chaque jour'],
      'estimate': {'label': 'x', 'monthly': 12.5, 'annual': 150},
      'offers': [
        {'name': 'NRJ Mobile', 'url': 'https://nrj.fr', 'label': 'Data illimitée', 'monthly_price': 17.49, 'highlight': true},
      ],
      'total': 5,
      'limited': true,
      'links': [{'label': 'Arcep', 'url': 'https://monreseaumobile.arcep.fr', 'note': 'carte'}],
      'reasons': ['Réseau Orange'],
    });
    expect(r.offers.single.monthlyPrice, 17.49);
    expect(r.total - r.offers.length, 4);
    expect(r.limited, isTrue);
    expect(r.estimateAnnual, 150);
    expect(r.links.single.url, contains('arcep'));
    expect(r.best!.name, 'NRJ Mobile');
    expect(r.reasons.single, 'Réseau Orange');
  });

  test('sans meilleure offre désignée (assurances) : tout est listé à égalité', () {
    final r = SearchResult.fromJson({
      'headline': 'Assureurs auto',
      'offers': [
        {'name': 'A', 'url': 'https://a.fr', 'highlight': false},
        {'name': 'B', 'url': 'https://b.fr', 'highlight': false},
      ],
      'total': 2,
    });
    expect(r.best, isNull);
    expect(r.alternatives.length, 2);
  });

  testWidgets('parcours guidé : univers, une question à la fois, sans débordement sur iPhone SE', (tester) async {
    tester.view.physicalSize = const Size(750, 1334);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SearchScreen()));
    await settle(tester);
    expect(find.text('Tu veux payer moins cher quoi ?'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(home: SearchScreen(key: UniqueKey(), initialCategory: 'assurance_auto')));
    await settle(tester);
    expect(find.text('Tu as ton permis depuis moins de 3 ans ?'), findsOneWidget);

    await tester.tap(find.text('Oui, je suis jeune conducteur'));
    await settle(tester);
    expect(find.text('Tu as fait la conduite accompagnée ?'), findsOneWidget);
  });

  testWidgets('mobile : la question facultative du budget peut être passée', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SearchScreen(initialCategory: 'telecom_mobile')));
    await settle(tester);
    expect(find.text('Ce qui compte le plus pour toi ?'), findsOneWidget);
    await tester.tap(find.text('Le meilleur rapport qualité-prix'));
    await settle(tester);
    await tester.tap(find.text('Illimité'));
    await settle(tester);
    expect(find.text('Un budget maximum ?'), findsOneWidget);
    expect(find.text('Passer'), findsOneWidget);
  });

  test('Offer lit le drapeau partenaire', () {
    expect(Offer.fromJson({'name': 'X', 'partner': true}).partner, isTrue);
    expect(Offer.fromJson({'name': 'X'}).partner, isFalse);
  });
}
