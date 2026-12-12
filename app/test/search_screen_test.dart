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
        {'name': 'NRJ Mobile', 'url': 'https://nrj.fr', 'label': 'Data illimitée', 'monthly_price': 17.49},
      ],
      'total': 5,
      'limited': true,
      'links': [{'label': 'Arcep', 'url': 'https://monreseaumobile.arcep.fr', 'note': 'carte'}],
    });
    expect(r.offers.single.monthlyPrice, 17.49);
    expect(r.total - r.offers.length, 4);
    expect(r.limited, isTrue);
    expect(r.estimateAnnual, 150);
    expect(r.links.single.url, contains('arcep'));
  });

  testWidgets('choix des catégories, puis questions jeune conducteur, sans débordement sur iPhone SE', (tester) async {
    tester.view.physicalSize = const Size(750, 1334);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SearchScreen()));
    await settle(tester);
    expect(find.text('Tu cherches quoi ?'), findsOneWidget);

    await tester.tap(find.text('Assurance auto'));
    await settle(tester);
    expect(find.text('Tu es jeune conducteur ?'), findsOneWidget);
    expect(find.text('Conduite accompagnée ?'), findsNothing);

    await tester.tap(find.text('Oui'));
    await settle(tester);
    expect(find.text('Conduite accompagnée ?'), findsOneWidget);
    expect(find.text('Voir les offres'), findsOneWidget);
  });
}
