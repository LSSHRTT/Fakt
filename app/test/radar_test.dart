import 'package:fakt/radar_archive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fakt/fakto_assistant.dart';
import 'package:fakt/radar.dart';
import 'package:fakt/models.dart';
import 'package:fakt/screens/radar_screen.dart';
import 'package:fakt/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const prior = Bill(
  id: 'a',
  category: 'electricite',
  provider: 'EDF',
  issueDate: '2026-02-01',
  monthly: 10,
  total: 50,
  kwh: 200,
  unitPrice: .20,
  contractKey: '1',
);
const current = Bill(
  id: 'b',
  category: 'electricite',
  provider: 'edf',
  issueDate: '2026-03-01',
  monthly: 13.05,
  total: 68,
  kwh: 230,
  unitPrice: .22,
  contractKey: '1',
  dueDate: '2026-03-28',
  engagementEnd: '2026-06-02',
);
const mobile = Bill(
  id: 'c',
  category: 'telecom_mobile',
  provider: 'Free',
  issueDate: '2026-02-25',
  monthly: 19.99,
  planName: 'Forfait 5G',
  dueDate: '2026-03-14',
);
final radar = Radar([prior, current, mobile], now: DateTime(2026, 3, 14));
void main() {
  test('Archiver un groupe filtre les projections, alertes et sources sans supprimer les factures', () {
    final id = Radar([prior]).contracts.single.groupId;
    final filtered = radar.excluding({id});
    expect(filtered.monthly, 1999);
    expect(filtered.increases, 0);
    expect(filtered.events.single.bill, mobile);
    expect(FaktoAssistant(filtered, {}).reply('Combien par mois ?').sources, [mobile]);
    expect(radar.contracts.last.history, [current, prior]);
    expect(radar.excluding({id, radar.contracts.first.groupId}).events, isEmpty);
  });

  test('Archives locales persistantes, séparées par compte et réversibles', () async {
    SharedPreferences.setMockInitialValues({});
    final archive = await RadarArchive.load('one');
    final id = radar.contracts.last.groupId;
    expect(await archive.toggle(id), isTrue);
    expect((await RadarArchive.load('two')).value, isEmpty);
    final reopened = await RadarArchive.load('one');
    expect(reopened.value, {id});
    expect(await reopened.toggle(id), isTrue);
    expect(radar.excluding((await RadarArchive.load('one')).value).monthly, 3304);
  });

  test('Groupes, facture récente, échéances et projection en centimes', () {
    expect(radar.contracts.length, 2);
    expect(radar.monthly, 3304);
    expect(radar.increases, 1);
    expect(radar.events.map((e) => e.date), ['14/03/2026', '28/03/2026', '02/06/2026']);
    expect(radar.contracts.last.change, 305);
  });
  test('Deux contrats du même fournisseur restent distincts. Aucune conversion implicite', () {
    final r = Radar([
      current,
      const Bill(id: '2', provider: 'EDF', contractKey: '2', category: 'electricite', monthly: 10),
      const Bill(id: '3', category: 'eau', total: 999),
      const Bill(id: '4', category: 'gaz', currency: 'USD', monthly: 65),
    ]);
    expect(r.contracts.length, 4);
    expect(r.priced, 2);
    expect(r.monthly, 2305);
  });
  test('Données extraites et clé du contrat', () {
    final b = Bill.fromRow({
      'id': '123',
      'due_date': '2026-03-28',
      'energy_kwh': '155',
      'raw_extraction': {
        'customer': {'contract_number': 'ABC-123'},
      },
    });
    expect(b.kwh, 155);
    expect(b.contractKey, hasLength(64));
    expect(b.contractKey, isNot(contains('ABC-123')));
  });
  test('Les suggestions et les questions libres renvoient les bons justificatifs', () {
    final assistant = FaktoAssistant(radar, {'b': 180, 'a': 999});
    for (final q in FaktoAssistant.suggestions) {
      expect(assistant.reply(q).sources, isNotEmpty, reason: q);
    }
    expect(assistant.reply('Combien par mois ?').text, contains('33,04'));
    expect(assistant.reply('Sur 12 mois ?').text, contains('396,48'));
    expect(assistant.reply('Combien pour mon forfait mobile par mois ?').text, contains('19,99'));
    expect(assistant.reply('Pourquoi ma facture EDF a augmenté ?').text, contains('+30,00 kWh'));
    expect(assistant.reply('Fin d’engagement ?').text, contains('02/06/2026'));
    expect(assistant.reply('Prochaine échéance ?').text, contains('14/03/2026'));
    expect(assistant.reply('Mes économies possibles ?').text, contains('180,00'));
    expect(assistant.reply('Combien par mois ?', selected: radar.contracts.last).sources, [current]);
    expect(assistant.reply('Quel temps fera-t-il à Nantes ?').sources, isEmpty);
    expect(assistant.reply('combien pour le gaz par mois ?').sources, isEmpty);
  });
  testWidgets('Radar mobile • affichage privé, calendrier, question et retour à la facture', (t) async {
    t.view.physicalSize = const Size(320, 620);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Bill? source;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: RadarScreen(radar: radar, savings: const {}, hidden: true, onOpenBill: (b) => source = b),
      ),
    );
    await t.pump();
    expect(find.textContaining('€'), findsNothing);
    await t.tap(find.text('Afficher les montants'));
    await t.pump();
    expect(find.text(euros(33.04)), findsOneWidget);
    await t.tap(find.text('12 mois'));
    await t.pump();
    expect(find.text(euros(396.48)), findsOneWidget);
    await t.tap(find.text('Calendrier'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('14/03/2026'), findsOneWidget);
    await t.tap(find.text('Demander à Fakto'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 800));
    await t.enterText(find.byType(TextField), 'Combien par mois ?');
    await t.tap(find.byTooltip('Envoyer'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('33,04').hitTestable(), findsOneWidget);
    await t.tap(find.text('Factures sources (2)'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.ensureVisible(find.text('Free').last);
    await t.tap(find.text('Free').last);
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));
    expect(source, mobile);
    expect(t.takeException(), isNull);
  });
}
