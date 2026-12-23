import 'dart:convert';
import 'dart:io';

import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:fakt/models.dart';
import 'package:fakt/screens/result_screen.dart';
import 'package:fakt/services/bill_service.dart';
import 'package:fakt/theme.dart';
import 'package:fakt/ui/app_icons.dart';
import 'package:fakt/ui/liquid_glass.dart';
import 'package:fakt/ui/motion.dart';
import 'package:fakt/verdict.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

typedef Step = (Bill, Comparison);

final _all = (jsonDecode(File('test/fixtures/verdicts.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

/// Vraie réponse du serveur pour une facture d'exemple.
Step _real(String label) {
  final f = _all.firstWhere((f) => f['label'] == label);
  return (Bill.fromRow(f['row'] as Map<String, dynamic>), Comparison.fromJson(f['response'] as Map<String, dynamic>));
}

Comparison _reply(Map<String, Object?> verdict) => Comparison.fromJson({'verdict': {'notes': <String>[], 'known': <String, Object?>{}, ...verdict}});

/// Chaque enregistrement fait passer à la réponse suivante du serveur.
class _Bills extends Fake implements BillService {
  _Bills(this.steps);

  final List<Step> steps;
  final sent = <Map<String, dynamic>>[];
  final pages = <List<Uint8List>>[];
  Object? failure;

  /// Page bien ajoutée par le serveur, mais réponse perdue en route.
  bool lost = false;
  int step = 0, compared = 0;

  void _save() {
    if (failure != null) throw failure!;
    step++;
  }

  @override
  Future<void> answer(String billId, Map<String, dynamic> update) async {
    _save();
    sent.add(update);
  }

  @override
  Future<void> addPages(String billId, List<Uint8List> added) async {
    _save();
    pages.add(added);
    if (lost) throw const UserFacingError('Connexion perdue.', kind: ProblemKind.offline);
  }

  @override
  Future<Bill> bill(String id) async => steps[step].$1;

  @override
  Future<Comparison> compare(String billId) async {
    compared++;
    return steps[step].$2;
  }

  @override
  Future<ScanUsage> usage() async => const ScanUsage.free(1);
}

/// Scanner natif simulé : renvoie des photos déjà écrites sur le disque.
class _Scanner extends Fake implements CunningDocumentScannerPlatform {
  _Scanner(this.images);

  final List<String> images;
  int? max;
  int cleaned = 0;

  @override
  Future<ScanResult?> scanDocuments({
    required int noOfPages, required ScannerSource scannerSource, required ScanOutput output,
    required AndroidScannerMode androidScannerMode, IosScannerOptions? iosScannerOptions,
  }) async {
    max = noOfPages;
    return ScanResult(images: images);
  }

  @override
  Future<void> cleanCache() async => cleaned++;
}

Finder _text(String text) => find.byWidgetPredicate((w) => w is Text && w.data?.replaceAll(RegExp(r'[\u00a0\u202f]'), ' ') == text);

/// Laisse finir les apparitions : l'écran a des animations sans fin, pumpAndSettle ne rendrait jamais la main.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

Future<_Bills> _open(WidgetTester t, List<Step> steps, {double text = 1, Size size = const Size(375, 2400), bool cached = true}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final bills = _Bills(steps), real = BillService.instance;
  BillService.instance = bills;
  addTearDown(() => BillService.instance = real);
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: ResultScreen(
      key: UniqueKey(), billId: steps.first.$1.id, bill: cached ? steps.first.$1 : null, comparison: cached ? steps.first.$2 : null, onScanAnother: () {},
    ),
  ));
  await _settle(t);
  return bills;
}

Future<void> _tap(WidgetTester t, String text) async {
  // Petit écran : la liste ne construit que ce qui est visible.
  if (_text(text).evaluate().isEmpty) await t.scrollUntilVisible(_text(text), 200, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(_text(text).last);
  await t.pump();
  await t.tap(_text(text).last);
  await _settle(t);
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Sora')..addFont(File('assets/fonts/Sora.ttf').readAsBytes().then((b) => ByteData.view(b.buffer)));
    await font.load();
  });

  testWidgets('gaz : verdict, une seule offre, ce que j’ai lu', (t) async {
    await _open(t, [_real('Gaz · chauffage, 11 000 kWh/an')]);
    for (final text in ['Engie', 'Gaz · 2 210 € par an', 'Tu paies trop', '93 €', 'de trop par an', 'Toi · 2 210 €', 'Ce qui change', 'Ce que j’ai lu', '11 000 kWh']) {
      expect(_text(text), findsOneWidget, reason: text);
    }
    expect(find.widgetWithText(GradientButton, 'Voir l’offre Octopus'), findsOneWidget);
    expect(find.textContaining('Voir l’offre'), findsOneWidget);
  });

  testWidgets('« Ce que j’ai lu » : noms jamais coupés, valeurs alignées à droite, icônes à leur taille', (t) async {
    await _open(t, [_real('Gaz · chauffage, 11 000 kWh/an')]);
    final right = t.getTopRight(_text('2 210,00 €')).dx;
    for (final (label, value) in [('Total TTC', '2 210,00 €'), ('Consommation', '11 000 kWh'), ('Période', '12 mois')]) {
      expect(t.getSize(_text(label)).height, lessThan(24), reason: '$label sur une seule ligne');
      expect(t.getTopRight(_text(value)).dx, moreOrLessEquals(right, epsilon: 1), reason: value);
    }
    expect(right, greaterThan(375 - 20 - 18 - 4));
    final button = find.byType(GlassIconButton).first;
    expect(t.getSize(find.descendant(of: button, matching: find.byType(AppIcon))).height, lessThan(t.getSize(button).height / 1.9));
  });

  testWidgets('bien placé : bouton discret, rien à partager', (t) async {
    await _open(t, [_real('Mobile · Sosh 40 Go, 9,99 €')]);
    expect(_text('Bien placé'), findsOneWidget);
    expect(find.widgetWithText(GlassButton, 'Voir l’offre quand même'), findsOneWidget);
    expect(find.byType(GradientButton), findsNothing);
    expect(_text('Ce qui change'), findsNothing);
    await _tap(t, 'Autres actions');
    expect(_text('Partager mon estimation'), findsNothing);
  });

  testWidgets('engagé : l’économie et sa date, sans partage ni bouton pressant', (t) async {
    await _open(t, [_real('Mobile · engagé jusqu\'en juin 2027')]);
    expect(find.textContaining('Tu es engagé jusqu’au 30/06/2027'), findsOneWidget);
    expect(find.widgetWithText(GlassButton, 'Voir l’offre YouPrice'), findsOneWidget);
    await _tap(t, 'Autres actions');
    expect(_text('Partager mon estimation'), findsNothing);
  });

  testWidgets('économie sûre : elle se partage', (t) async {
    await _open(t, [_real('Mobile · Orange 130 Go, 24,99 €')]);
    await _tap(t, 'Autres actions');
    expect(_text('Partager mon estimation'), findsOneWidget);
  });

  testWidgets('une réponse au doigt relance la comparaison et remplace la question', (t) async {
    const label = 'Box · « Freebox Pop » (fibre non écrit)';
    final bills = await _open(t, [_real(label), _real('$label · réponse 1')]);
    expect(_text('Plus qu’une question'), findsOneWidget);
    expect(_text('Ta box, c’est la fibre ?'), findsOneWidget);
    expect(_text('à préciser'), findsOneWidget);
    await _tap(t, 'Oui, la fibre');
    expect(bills.sent.single, {'user_facts': {'box_tech': 'fibre'}});
    expect(_text('Ta box, c’est la fibre ?'), findsNothing);
    expect(_text('144 €'), findsOneWidget);
    expect(_text('Fibre'), findsOneWidget);
  });

  testWidgets('plusieurs questions : le nombre restant est annoncé', (t) async {
    const label = 'Box + mobile sur la même facture';
    final bills = await _open(t, [_real(label), _real('$label · réponse 1'), _real('$label · réponse 2')]);
    expect(_text('Encore 2 questions'), findsOneWidget);
    await t.enterText(find.byType(TextField), '42,99');
    await _tap(t, 'Valider');
    expect(bills.sent.last['user_facts']['box_monthly'], 42.99);
    expect(_text('Plus qu’une question'), findsOneWidget);
    await _tap(t, 'Je garde la TV');
    expect(bills.sent.last['user_facts']['tv'], isTrue);
    expect(_text('180 €'), findsOneWidget);
  });

  testWidgets('réseau coupé : un message, et la question reste pour réessayer', (t) async {
    const label = 'Box · « Freebox Pop » (fibre non écrit)';
    final bills = await _open(t, [_real(label), _real('$label · réponse 1')]);
    bills.failure = const UserFacingError('Pas de connexion internet.', kind: ProblemKind.offline);
    await _tap(t, 'Oui, la fibre');
    expect(_text('Pas de connexion internet.'), findsOneWidget);
    expect(_text('Ta box, c’est la fibre ?'), findsOneWidget);
    bills.failure = null;
    await _tap(t, 'Oui, la fibre');
    expect(_text('144 €'), findsOneWidget);
  });

  testWidgets('puissance manquante : ajouter une page, ou répondre au doigt', (t) async {
    const label = 'Élec · 1re page seule (pas de kVA)';
    final bills = await _open(t, [_real(label), _real('$label · réponse 1')]);
    expect(find.widgetWithText(GradientButton, 'Ajouter une page'), findsOneWidget);
    expect(_text('9 kVA'), findsNothing);
    await _tap(t, 'Je la connais');
    expect(_text('6 kVA · Le plus courant'), findsOneWidget);
    await _tap(t, 'Je ne sais pas');
    expect(bills.sent.single, {'user_facts': {'power_kva': 'unknown'}});
    expect(_text('Puissance inconnue : calcul fait avec 6 kVA, la plus courante.'), findsOneWidget);
    expect(_text('6 kVA, supposée'), findsOneWidget);
  });

  for (final lost in [false, true]) {
  testWidgets('ajouter la page qui manque : même facture, complétée puis comparée${lost ? ', même si la réponse se perd' : ''}', (t) async {
    const label = 'Élec · 1re page seule (pas de kVA)';
    final folder = Directory.systemTemp.createTempSync('fakt_pages');
    final photos = [for (var i = 0; i < 2; i++) '${folder.path}/$i.jpg'];
    for (final path in photos) {
      File(path).writeAsBytesSync(img.encodeJpg(img.Image(width: 40, height: 60)));
    }
    final scanner = _Scanner(photos), real = CunningDocumentScannerPlatform.instance;
    CunningDocumentScannerPlatform.instance = scanner;
    addTearDown(() {
      CunningDocumentScannerPlatform.instance = real;
      folder.deleteSync(recursive: true);
    });
    final (after, reply) = _real('$label · réponse 1');
    final merged = Bill.fromRow({'id': after.id, 'category': after.category, 'raw_extraction': {'scan': {'page_count': 3, 'page_numbers': [1, 2, 3], 'additions': 1}}});
    final bills = await _open(t, [_real(label), (merged, reply)]);
    bills.lost = lost;
    await _tap(t, 'Ajouter une page');
    expect(_text('Ajoute la page qui manque'), findsOneWidget);
    expect(_text('C’est le même scan : il ne compte pas en plus.'), findsOneWidget);
    expect(_text('Fichiers'), findsNothing);
    await t.tap(_text('Prendre en photo'));
    // Lecture des fichiers et compression : du vrai temps, hors de l'horloge du test.
    for (var i = 0; i < 100 && bills.pages.isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await _settle(t);
    expect((scanner.max, scanner.cleaned), (11, 1));
    expect(bills.pages.single, hasLength(2));
    expect(_text('Bien placé'), findsOneWidget);
    expect(_text('Connexion perdue.'), findsNothing);
  });
  }

  testWidgets('un nombre tapé hors des bornes n’est pas envoyé', (t) async {
    const b = Bill(id: 'g', category: 'gaz', provider: 'Engie', total: 300);
    final bills = await _open(t, [(b, _reply({'status': 'question', 'questions': ['energy_kwh']}))]);
    await _tap(t, 'Je la connais');
    await t.enterText(find.byType(TextField), 'beaucoup');
    await _tap(t, 'Valider');
    expect(_text('Indique un nombre de 1 à 200 000 kWh.'), findsOneWidget);
    expect(bills.sent, isEmpty);
  });

  testWidgets('« Valider » reste au-dessus du clavier numérique, qui n’a pas de touche OK', (t) async {
    await _open(t, [_real('Box + mobile sur la même facture')], size: const Size(375, 667));
    const keyboard = 291.0;
    t.view.viewInsets = const FakeViewPadding(bottom: keyboard * 2);
    await t.tap(find.byType(TextField));
    await _settle(t);
    expect(t.getRect(find.widgetWithText(GradientButton, 'Valider')).bottom, lessThanOrEqualTo(667 - keyboard));
    expect(t.getRect(find.byType(TextField)).top, greaterThan(60));
  });

  testWidgets('vérifier : les valeurs douteuses, « C’est bon » ou « Corriger »', (t) async {
    const b = Bill(id: 'e', category: 'electricite', provider: 'EDF', total: 980, kwh: 640);
    final question = (b, _reply({'status': 'question', 'questions': ['confirm'], 'doubts': ['amount_ttc']}));
    final bills = await _open(t, [question, _real('Élec · facture annuelle complète, base')]);
    expect(_text('Petite vérification'), findsOneWidget);
    expect(_text('J’ai un doute sur le total. Compare avec ta facture.'), findsOneWidget);
    expect(_text('Corriger'), findsNWidgets(2)); // dans la question et sur « Ce que j'ai lu »
    await _tap(t, 'C’est bon');
    expect(bills.sent.single, {'user_facts': {'confirmed': ['amount_ttc']}});
    expect(_text('Bien placé'), findsOneWidget);
  });

  testWidgets('corriger un prix relance la comparaison, sans changement rien ne part', (t) async {
    final bills = await _open(t, [_real('Mobile · Orange 130 Go, 24,99 €'), _real('Mobile · Sosh 40 Go, 9,99 €')], size: const Size(375, 667), text: 1.3);
    await _tap(t, 'Corriger');
    expect(_text('Corriger la lecture'), findsOneWidget);
    expect(t.widget<GradientButton>(find.widgetWithText(GradientButton, 'Enregistrer')).onTap, isNull);
    await t.enterText(find.byType(TextField).first, '9,99');
    await _settle(t);
    await _tap(t, 'Enregistrer');
    expect(t.takeException(), isNull);
    expect(bills.sent.single['subscription_monthly'], 9.99);
    expect(bills.sent.single['user_facts']['confirmed'], ['subscription_monthly', 'amount_ttc', 'monthly_price']);
    expect(bills.sent.single.containsKey('data_go'), isFalse);
    expect(_text('Corriger la lecture'), findsNothing);
    expect(_text('Bien placé'), findsOneWidget);
  });

  testWidgets('feuille « Corriger » : date impossible et montant illisible refusés', (t) async {
    final bills = await _open(t, [_real('Élec · facture annuelle complète, base')]);
    await _tap(t, 'Corriger');
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), 'beaucoup');
    await t.enterText(fields.at(2), '31022026');
    await _tap(t, 'Enregistrer');
    expect(_text('Indique un nombre de 0,5 à 100 000 €.'), findsOneWidget);
    expect(_text('Cette date n’existe pas.'), findsOneWidget);
    expect(bills.sent, isEmpty);
    await t.enterText(fields.at(0), '1 100');
    await t.enterText(fields.at(2), '01012030');
    await _tap(t, 'Enregistrer');
    expect(_text('La fin doit être après le début.'), findsOneWidget);
    expect(bills.sent, isEmpty);
  });

  testWidgets('électricité et gaz ensemble : deux comparaisons séparées', (t) async {
    await _open(t, [_real('Élec + gaz sur une facture')]);
    expect(_text('Électricité et gaz ensemble'), findsOneWidget);
    expect(_text('Comparer l’électricité'), findsOneWidget);
    expect(_text('Comparer le gaz'), findsOneWidget);
  });

  testWidgets('échéancier : on propose d’ajouter la vraie facture, rien n’est réclamé', (t) async {
    await _open(t, [_real('Élec · échéancier (mensualités)')]);
    expect(find.widgetWithText(GradientButton, 'Ajouter ma facture'), findsOneWidget);
    expect(_text('à préciser'), findsNothing);
  });

  testWidgets('comparaison absente : relancer suffit', (t) async {
    const label = 'Gaz · chauffage, 11 000 kWh/an';
    final (bill, reply) = _real(label);
    final bills = await _open(t, [(bill, Comparison.unavailable)]);
    expect(_text('Comparaison à relancer'), findsOneWidget);
    bills.steps[0] = (bill, reply);
    await _tap(t, 'Relancer la comparaison');
    expect(bills.compared, 1);
    expect(_text('Tu paies trop'), findsOneWidget);
  });

  testWidgets('facture rouverte depuis l’accueil : lue et comparée à nouveau', (t) async {
    final bills = await _open(t, [_real('Eau, 118 m³, 560 €')], cached: false);
    expect(bills.compared, 1);
    expect(_text('Dans la moyenne'), findsOneWidget);
    expect(find.byType(ConfettiBurst), findsNothing);
  });

  group('aucun débordement sur un petit iPhone, texte agrandi', () {
    final cases = <String, Step>{
      for (final f in _all) f['label'] as String: _real(f['label'] as String),
      for (final reason in blockedReasons)
        'blocage $reason': (const Bill(id: 'x', category: 'electricite', provider: 'Un fournisseur au nom vraiment très long', total: 1234.56), _reply({'status': 'blocked', 'reason': reason})),
      for (final id in ['monthly_price', 'total', 'period', 'data_volume', 'persons', 'option', 'energy_kwh', 'gas_use', 'water_m3'])
        'question $id': (const Bill(id: 'x', category: 'gaz', provider: 'Engie'), _reply({'status': 'question', 'questions': [id]})),
    };
    for (final e in cases.entries) {
      testWidgets(e.key, (t) async {
        for (final scale in [1.3, 2.0]) {
          await _open(t, [e.value], text: scale, size: const Size(320, 5200));
          expect(t.takeException(), isNull, reason: 'texte × $scale');
        }
      });
    }
  });
}
