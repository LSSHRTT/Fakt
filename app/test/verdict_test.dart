import 'dart:convert';
import 'dart:io';

import 'package:fakt/models.dart';
import 'package:fakt/verdict.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 12, 23, 10);

/// Espaces insécables des montants ramenées à des espaces simples.
String _n(String s) => s.replaceAll(RegExp(r'[\u00a0\u202f]'), ' ');

Map<String, Object?> _offer(String name, String plan, double annual, [Map<String, Object?> detail = const {}]) => {
  'name': name,
  'url': 'https://example.org/offre',
  'annual_price': annual,
  'monthly_price': (annual / 12 * 100).round() / 100,
  'checked_at': '2026-12-23T05:12:00Z',
  'detail': {'plan': plan, ...detail},
};

Verdict _verdict(Map<String, Object?> json) => Verdict.fromJson({'notes': [], 'known': {}, ...json})!;

const _gas = Bill(id: 'gaz', category: 'gaz', provider: 'Engie', total: 2210, kwh: 11000, periodStart: '2025-12-01', periodEnd: '2026-12-01');
final _gasVerdict = _verdict({
  'status': 'overpaying', 'current': 2210, 'gap': 93.45, 'lowest': 2116.55, 'highest': 2346.86, 'count': 3, 'counted': true,
  'best': _offer('Octopus Energy', 'Gaz Fixe -5% Décembre 2026', 2116.55, {'price_type': 'fixe'}),
});

const _box = Bill(id: 'box', category: 'telecom_internet', provider: 'Free', planName: 'Freebox Pop', monthly: 39.99, total: 39.99);
Map<String, Object?> _boxJson([Map<String, Object?> detail = const {}]) => {
  'status': 'overpaying', 'current': 479.88, 'gap': 144, 'lowest': 335.88, 'highest': 599.88, 'count': 11,
  'best': _offer('SFR', 'SFR Fibre Starter', 335.88, {'tech': 'fibre', 'tv': true, 'speed_mbps': 1000, 'commitment_months': 12, ...detail}),
  'known': {'price': 39.99, 'tech': 'fibre', 'tv': true, 'speed_mbps': 5000},
};

const _mobile = Bill(id: 'mobile', category: 'telecom_mobile', provider: 'Orange', monthly: 24.99, dataGo: 130);
Map<String, Object?> _mobileJson(Map<String, Object?> detail, {Object? data = 130, double annual = 119.88}) => {
  'status': 'overpaying', 'current': 299.88, 'gap': 299.88 - annual, 'lowest': annual, 'highest': 479.88, 'count': 23,
  'best': _offer('Lebara', 'Forfait 200 Go 5G', annual, detail), 'known': {'price': 24.99, 'data': data},
};

const _car = Bill(id: 'auto', category: 'assurance_auto', provider: 'MAAF', monthly: 74, total: 74);
Map<String, Object?> _average(String status, double current, double average) => {
  'status': status, 'current': current, 'average': average, 'gap': (current - average).abs(),
  'source': 'Moyenne en France : Assurland 2025, actualisée avec l’indice INSEE',
  'insurer': {'name': 'Leocare', 'url': 'https://leocare.eu', 'label': 'Auto'}, 'known': {'price': current / 12},
};

List<(String, String, FactTone)> _rows(List<FactRow> rows) => [for (final r in rows) (r.label, _n(r.value), r.tone)];

void main() {
  group('maquettes validées, au mot près', () {
    test('gaz : tu paies trop', () {
      final t = verdictText(_gas, _gasVerdict, today: _today);
      expect(_n(billSubtitle(_gas, _gasVerdict)), 'Gaz · 2 210 € par an');
      expect((t.pill, _n(t.amount), t.unit), ('Tu paies trop', '93 €', 'de trop par an'));
      expect(_n(t.sentence), 'Pour la même consommation, Octopus Energy te coûterait 2 117 € par an au lieu de 2 210 €.');
      expect((t.button, t.soft, t.url), ('Voir l’offre Octopus', false, 'https://example.org/offre'));
      expect(t.proof, 'Prix relevé aujourd’hui parmi 3 offres, taxes comprises. Il peut varier un peu selon ta commune.');
      final s = priceScale(_gas, _gasVerdict)!;
      expect(s.at, closeTo(.405, .002));
      expect((_n(s.you), s.left.$1, _n(s.left.$2), s.right.$1, _n(s.right.$2), s.mid), ('Toi · 2 210 €', 'Le moins cher', '2 117 €', 'Le plus cher', '2 347 €', null));
      expect(_rows(readRows(_gas, _gasVerdict)), [
        ('Total TTC', '2 210,00 €', FactTone.normal), ('Consommation', '11 000 kWh', FactTone.normal), ('Période', '12 mois', FactTone.normal),
      ]);
      expect(_rows(changeRows(_gas, _gasVerdict)), [
        ('Offre', 'Gaz Fixe -5% Décembre 2026', FactTone.normal), ('Prix du kWh', 'fixe', FactTone.normal),
      ]);
    });

    test('box : le résultat et ce qui change', () {
      final v = _verdict(_boxJson());
      final t = verdictText(_box, v, today: _today);
      expect(_n(billSubtitle(_box, v)), 'Box internet · 39,99 € par mois');
      expect((t.pill, _n(t.amount), t.unit), ('Tu paies trop', '144 €', 'de trop par an'));
      expect(_n(t.sentence), 'SFR Fibre Starter est à 27,99 € par mois au lieu de 39,99 €, fibre et TV comprises.');
      expect(t.button, 'Voir l’offre SFR');
      expect(t.proof, 'Prix relevé aujourd’hui parmi 11 offres fibre avec TV.');
      final s = priceScale(_box, v)!;
      expect(s.at, closeTo(.545, .002));
      expect((_n(s.you), _n(s.left.$2), _n(s.right.$2)), ('Toi · 39,99 €', '27,99 €', '49,99 €'));
      expect(_rows(changeRows(_box, v)), [
        ('TV', 'comprise, comme avant', FactTone.good), ('Débit', '1 Gb/s au lieu de 5', FactTone.normal), ('Engagement', '12 mois', FactTone.normal),
      ]);
    });

    test('box : la technologie manque', () {
      final v = _verdict({'status': 'question', 'questions': ['box_tech'], 'known': {'price': 39.99, 'tv': true}});
      expect(_rows(readRows(_box, v)), [
        ('Prix par mois', '39,99 €', FactTone.normal), ('Offre', 'Freebox Pop', FactTone.normal),
        ('Technologie', 'à préciser', FactTone.missing), ('TV', 'comprise', FactTone.normal),
      ]);
    });

    test('électricité : bien placé', () {
      const b = Bill(id: 'elec', category: 'electricite', provider: 'EDF', total: 158, kwh: 640, powerKva: 6, tariffOption: 'base',
          periodStart: '2026-10-01', periodEnd: '2026-12-01');
      final v = _verdict({
        'status': 'well_placed', 'current': 945.41, 'gap': 17.91, 'lowest': 927.5, 'highest': 1300.49, 'count': 34,
        'best': {..._offer('EDF', 'ZEN ONLINE', 927.5), 'checked_at': '2026-12-18'},
        'notes': ['estimated_year'], 'known': {'kva': 6, 'option': 'base', 'annual_kwh': 3830},
      });
      final t = verdictText(b, v, today: _today);
      expect(_n(billSubtitle(b, v)), 'Électricité · 158 € pour 2 mois');
      expect((t.pill, _n(t.amount), t.unit), ('Bien placé', '18 €', 'd’écart par an avec le moins cher'));
      expect(_n(t.sentence), 'Tu paies environ 945 € par an. La moins chère, EDF Zen Online, est à 927 €. Rien ne presse.');
      expect((t.button, t.soft), ('Voir l’offre quand même', true));
      expect(t.proof, 'Comparateur officiel du Médiateur de l’énergie, à puissance et consommation égales. Relevé du 18/12/2026.');
      expect(priceScale(b, v)!.at, closeTo(.048, .003));
      expect(_rows(readRows(b, v)), [
        ('Total TTC', '158,00 €', FactTone.normal), ('Consommation', '640 kWh', FactTone.normal), ('Période', '2 mois', FactTone.normal),
        ('Puissance', '6 kVA', FactTone.normal), ('Option', 'Base', FactTone.normal),
      ]);
    });

    test('assurance auto : au-dessus de la moyenne', () {
      final v = _verdict(_average('above_average', 888, 805.68));
      final t = verdictText(_car, v, today: _today);
      expect(_n(billSubtitle(_car, v)), 'Assurance auto · 74 € par mois');
      expect((t.pill, _n(t.amount), t.unit), ('Au-dessus de la moyenne', '7 €', 'de plus par mois que la moyenne'));
      expect(t.sentence, 'C’est un repère, pas une économie promise : ton prix dépend de ton âge, de ta voiture et de tes garanties.');
      expect((t.button, t.soft, t.url), ('Faire un devis gratuit', false, 'https://leocare.eu'));
      expect(t.proof, 'Moyenne en France : Assurland 2025, actualisée avec l’indice INSEE. Devis chez Leocare.');
      final s = priceScale(_car, v)!;
      expect(s.at, closeTo(.63, .015));
      expect((_n(s.you), _n(s.mid!), s.left.$1, s.right.$1), ('Toi · 74 €', 'Moyenne · 67 €', 'Moins cher', 'Plus cher'));
      expect(_rows(readRows(_car, v)), [('Prix par mois', '74,00 €', FactTone.normal), ('Échéance', 'à préciser', FactTone.missing)]);
    });
  });

  test('les montants affichés tombent juste : toi − l’autre = l’écart', () {
    int digits(String s) => int.parse(s.replaceAll(RegExp(r'\D'), ''));
    for (final (mine, other) in [(1286.36, 1239.65), (945.41, 927.5), (2210.0, 2116.55), (700.5, 582.92), (250.0, 191.9)]) {
      final gap = mine - other;
      final v = _verdict({
        'status': gap >= 36 ? 'overpaying' : 'well_placed', 'current': mine, 'gap': gap, 'lowest': other, 'highest': 3000, 'count': 9, 'best': _offer('Ohm', 'Fixe', other),
      });
      final s = priceScale(_gas, v)!;
      expect(digits(s.you) - digits(s.left.$2), digits(verdictText(_gas, v, today: _today).amount), reason: '$mine − $other');
      expect(verdictText(_gas, v, today: _today).sentence, contains(s.left.$2));
      const bank = Bill(id: 'b', category: 'banque', provider: 'BNP');
      final a = _verdict(_average('above_average', mine, other));
      expect(digits(priceScale(bank, a)!.you) - digits(priceScale(bank, a)!.mid!), digits(verdictText(bank, a, today: _today).amount));
    }
  });

  test('déjà le meilleur prix : aucun bouton, aucun montant négatif', () {
    const b = Bill(id: 'm', category: 'telecom_mobile', provider: 'Sosh', monthly: 7.99);
    final v = _verdict({'status': 'well_placed', 'current': 95.88, 'gap': 0, 'lowest': 119.88, 'highest': 479.88, 'count': 33, 'known': {'price': 7.99, 'data': 100}});
    final t = verdictText(b, v, today: _today);
    expect((t.pill, _n(t.amount), t.unit), ('Bien placé', '0 €', 'de trop'));
    expect(t.sentence, 'Tu as déjà le meilleur prix : aucune des 33 offres équivalentes n’est vraiment moins chère.');
    expect((t.button, t.url), (null, null));
    expect(_n(t.proof), 'Comparé à 33 forfaits d’au moins 100 Go, relevés chaque jour.');
    final s = priceScale(b, v)!;
    expect((s.at, s.left.$1, _n(s.left.$2)), (0, 'Le moins cher ailleurs', '9,99 €'));
  });

  test('plus cher que toutes les offres : tu es au bout de l’échelle, une seule offre : pas d’échelle', () {
    final v = _verdict({..._boxJson(), 'current': 720, 'gap': 384.12, 'known': {'price': 60, 'tech': 'fibre', 'tv': true}});
    final s = priceScale(_box, v)!;
    expect((s.at, s.right.$1, _n(s.right.$2)), (1, 'Le plus cher ailleurs', '49,99 €'));
    final one = _verdict({..._boxJson(), 'highest': 335.88, 'count': 1});
    expect(priceScale(_box, one), isNull);
    expect(verdictText(_box, one, today: _today).proof, 'Seule offre équivalente, relevée aujourd’hui.');
  });

  group('forfait mobile', () {
    String sentence(Map<String, Object?> json) => _n(verdictText(_mobile, _verdict(json), today: _today).sentence);
    test('les Go en plus sont dits, l’illimité aussi', () {
      expect(sentence(_mobileJson({'data_go': 200, 'network': '5G'})), 'Lebara 200 Go 5G est à 9,99 € par mois au lieu de 24,99 €, avec 70 Go de plus.');
      expect(sentence(_mobileJson({'data_go': 130})), 'Lebara 200 Go 5G est à 9,99 € par mois au lieu de 24,99 €, avec autant de Go.');
      expect(sentence(_mobileJson({'data_go': null}, data: 'unlimited')), 'Lebara 200 Go 5G est à 9,99 € par mois au lieu de 24,99 €, toujours en illimité.');
      expect(sentence(_mobileJson({'data_go': null})), 'Lebara 200 Go 5G est à 9,99 € par mois au lieu de 24,99 €, en illimité.');
    });

    test('promo ou frais : prix moyen annoncé comme tel, détail dans « Ce qui change »', () {
      final v = _verdict(_mobileJson({'data_go': 200, 'network': '5G', 'promo_months': 6, 'price_after_promo': 12.99, 'setup_fee': 10, 'commitment_months': 0}, annual: 137.88));
      expect(_n(verdictText(_mobile, v, today: _today).sentence),
          'Lebara 200 Go 5G te coûterait 11,49 € par mois en moyenne la première année, au lieu de 24,99 €, avec 70 Go de plus.');
      expect(_rows(changeRows(_mobile, v)), [
        ('Données', '200 Go au lieu de 130', FactTone.good), ('Réseau', '5G', FactTone.normal), ('Engagement', 'sans', FactTone.good),
        ('Après 6 mois', '12,99 € par mois', FactTone.normal), ('Mise en service', '10,00 €', FactTone.normal),
      ]);
    });

    test('la preuve dit à quoi on a comparé', () {
      String proof(Object? data) => _n(verdictText(_mobile, _verdict(_mobileJson({'data_go': 200}, data: data)), today: _today).proof);
      expect(proof(130), 'Prix relevé aujourd’hui parmi 23 forfaits d’au moins 130 Go.');
      expect(proof('unlimited'), 'Prix relevé aujourd’hui parmi 23 forfaits illimités.');
      final old = _mobileJson({'data_go': 200});
      for (final (date, words) in [('2026-12-22T05:00:00Z', 'hier'), ('2026-12-20T05:00:00Z', 'le 20/12/2026')]) {
        final v = _verdict({...old, 'best': {...old['best']! as Map, 'checked_at': date}});
        expect(verdictText(_mobile, v, today: _today).proof, startsWith('Prix relevé $words parmi'));
      }
    });
  });

  test('lien partenaire signalé, pour une offre comme pour un devis', () {
    final offer = _boxJson();
    final v = _verdict({...offer, 'best': {...offer['best']! as Map, 'partner': true}});
    expect(verdictText(_box, v, today: _today).proof, endsWith('Lien partenaire : MyFakt peut toucher une commission, sans influencer le choix.'));
    final a = _average('above_average', 888, 805.68);
    final w = _verdict({...a, 'insurer': {...a['insurer']! as Map, 'partner': true}});
    expect(verdictText(_car, w, today: _today).proof, contains('Lien partenaire'));
  });

  test('encore engagé : le gain est montré avec sa date, bouton discret', () {
    final v = _verdict({..._mobileJson({'data_go': 200}), 'engaged_until': '2027-06-30'});
    final t = verdictText(_mobile, v, today: _today);
    expect(t.soft, isTrue);
    expect(warningLines(_mobile, v), ['Tu es engagé jusqu’au 30/06/2027. Change à cette date, ou demande d’abord les frais de départ.']);
    expect(v.counted, isFalse);
  });

  test('ce qui est supposé est dit', () {
    const b = Bill(id: 'e', category: 'electricite', total: 158, kwh: 640, periodStart: '2026-10-01', periodEnd: '2026-12-01');
    final v = _verdict({
      'status': 'well_placed', 'current': 945, 'gap': 17, 'lowest': 928, 'highest': 1300, 'count': 34, 'best': _offer('EDF', 'ZEN ONLINE', 928),
      'notes': ['estimated_power', 'estimated_option', 'estimated_split', 'estimated_year'], 'known': {'kva': 6, 'option': 'base'},
    });
    expect(warningLines(b, v), isEmpty);
    expect(assumptionLines(b, v).map(_n), [
      'Puissance inconnue : calcul fait avec 6 kVA, la plus courante.', 'Option inconnue : calcul fait au tarif Base.',
      'Répartition entre heures pleines et creuses estimée.', 'Année estimée à partir de 2 mois de facture.',
    ]);
    final m = _verdict({..._mobileJson({'data_go': 200}), 'notes': ['temporary_discount'], 'known': {'price': 14.99, 'price_later': 24.99, 'data': 130}});
    expect(warningLines(_mobile, m).map(_n), ['Ta remise est temporaire : sans elle, tu paierais 24,99 € par mois.']);
    final f = _verdict({..._boxJson(), 'notes': ['check_fibre'], 'known': {'price': 39.99, 'tv': true}});
    expect(warningLines(_box, f), ['Je ne connais pas ta connexion : vérifie d’abord que cette box est disponible chez toi.']);
    expect(verdictText(_box, f, today: _today).proof, 'Prix relevé aujourd’hui parmi 11 offres avec TV.');
  });

  test('année d’après l’usage du gaz, ou d’après le nombre donné', () {
    Bill b(Map<String, Object?> facts) => Bill(id: 'g', category: 'gaz', total: 540, kwh: 3000, periodStart: '2026-10-01', periodEnd: '2026-11-30', facts: facts);
    Verdict v(String note) => _verdict({'status': 'well_placed', 'current': 1936, 'gap': 0, 'lowest': 1956, 'highest': 2173, 'count': 3, 'notes': [note], 'known': {'annual_kwh': 10000}});
    expect(assumptionLines(b({'gas_use': 10000}), v('estimated_use')).map(_n), ['Année estimée avec 10 000 kWh, d’après ton usage.']);
    expect(assumptionLines(b({'annual_kwh': 9800, 'gas_use': 10000}), v('estimated_year')).map(_n), ['Année estimée avec 9 800 kWh, la consommation que tu as donnée.']);
    expect(_rows(readRows(b({'gas_use': 10000}), v('estimated_use'))).map((r) => (r.$1, _n(r.$2))), contains(('Sur un an', '10 000 kWh')));
    expect(coveredText(b(const {})), '2\u00a0mois');
    expect(coveredText(const Bill(id: 'x', category: 'gaz', periodStart: '2024-10-01', periodEnd: '2026-12-01')), isNull);
  });

  test('moyennes : dans la moyenne, en dessous, par an pour la banque et l’eau', () {
    final near = verdictText(_car, _verdict(_average('average', 812, 805.68)), today: _today);
    expect((near.pill, _n(near.amount), near.unit, near.soft), ('Dans la moyenne', '< 1 €', 'd’écart par mois avec la moyenne', true));
    final low = verdictText(_car, _verdict(_average('below_average', 600, 805.68)), today: _today);
    expect((low.pill, _n(low.amount), low.unit), ('En dessous de la moyenne', '17 €', 'de moins par mois que la moyenne'));
    const bank = Bill(id: 'b', category: 'banque', provider: 'BNP', total: 250);
    final t = verdictText(bank, _verdict({..._average('above_average', 250, 191.9), 'insurer': null}), today: _today);
    expect((_n(t.amount), t.unit, t.button), ('58 €', 'de plus par an que la moyenne', null));
    expect(t.sentence, contains('options que tu n’utilises pas'));
    const water = Bill(id: 'e', category: 'eau', provider: 'Veolia', total: 700, waterM3: 118);
    final w = verdictText(water, _verdict({..._average('above_average', 700, 582.92), 'insurer': null}), today: _today);
    expect(w.sentence, contains('fixé par ta commune'));
    expect(_n(priceScale(water, _verdict({..._average('above_average', 700, 582.92)}))!.mid!), 'Moyenne · 583 €');
  });

  test('nom d’une offre : marque une seule fois, sans « Forfait », sans majuscules criées', () {
    for (final (name, plan, title) in [
      ('SFR', 'SFR Fibre Starter', 'SFR Fibre Starter'), ('Lebara', 'Forfait 350 Go 5G', 'Lebara 350 Go 5G'),
      ('YouPrice', '100 GO - 5G', 'YouPrice 100 Go 5G'), ('EDF', 'ZEN ONLINE', 'EDF Zen Online'), ('Free', '', 'Free'),
      ('Orange', 'Livebox Classic', 'Orange Livebox Classic'), ('TotalEnergies', 'OFFRE ESSENTIELLE HC/HP', 'TotalEnergies Essentielle HC/HP'),
    ]) {
      expect(offerTitle(name, plan), title);
    }
  });

  test('réponse illisible ou incomplète : pas de verdict plutôt qu’un verdict faux', () {
    expect(Verdict.fromJson(null), isNull);
    expect(Verdict.fromJson({'status': 'inconnu'}), isNull);
    final json = _boxJson();
    for (final key in ['current', 'gap', 'lowest', 'highest', 'count', 'best']) {
      expect(Verdict.fromJson({...json, key: null}), isNull, reason: key);
    }
    for (final best in [
      {...json['best']! as Map, 'url': 'javascript:1'}, {...json['best']! as Map, 'annual_price': 0}, {...json['best']! as Map, 'name': ' '},
    ]) {
      expect(Verdict.fromJson({...json, 'best': best}), isNull);
    }
    expect(Verdict.fromJson({'status': 'question', 'questions': []}), isNull);
    expect(Verdict.fromJson({'status': 'above_average', 'current': 10}), isNull);
    expect(Verdict.fromJson({'status': 'blocked', 'reason': 'nouveau'})!.reason, 'no_offer');
    expect(Verdict.fromJson({..._average('above_average', 888, 805.68), 'insurer': {'name': 'X', 'url': 'http://x'}})!.insurer, isNull);
  });

  group('sorties claires', () {
    NoticeText notice(String reason, {String category = 'electricite', double? current}) =>
        noticeText(Bill(id: 'x', category: category), _verdict({'status': 'blocked', 'reason': reason, 'current': current}));

    test('chaque blocage du serveur dit quoi faire', () {
      expect({for (final r in blockedReasons) r: notice(r).step}, {
        'partial': NextStep.rescan, 'currency': null, 'category': NextStep.correct, 'dual': NextStep.search,
        'schedule': NextStep.addPage, 'small_bill': NextStep.rescan, 'no_offer': NextStep.retry,
      });
      for (final r in blockedReasons) {
        final t = notice(r);
        expect(t.title.trim(), isNotEmpty);
        expect(t.body.trim(), isNotEmpty);
        expect(t.button == null, t.step == null || t.step == NextStep.search);
      }
      expect(notice('schedule').title, 'C’est un échéancier, pas une facture');
      expect(_n(notice('no_offer', current: 2210).body), startsWith('Tu paies 2 210 € par an.'));
      expect(_n(notice('no_offer', category: 'telecom_mobile', current: 239.88).body), startsWith('Tu paies 19,99 € par mois.'));
    });

    test('facture d’été : on dit pourquoi elle ne suffit pas et laquelle prendre', () {
      final v = _verdict({'status': 'blocked', 'reason': 'small_bill', 'known': {'annual_kwh': 11000}});
      final t = noticeText(const Bill(id: 'x', category: 'gaz', kwh: 60), v);
      expect((t.title, t.button), ('Cette facture ne suffit pas', 'Scanner une autre facture'));
      expect(_n(t.body), 'Elle compte 60 kWh sur les 11 000 de ton année : mon calcul serait faux. '
          'Prends une facture d’hiver, ou celle qui fait le bilan de l’année. Si un de ces chiffres est faux, corrige-le.');
    });

    test('échéancier sans ajout possible : on rescanne', () {
      final full = Bill.fromRow({'id': 'x', 'category': 'electricite', 'raw_extraction': {'scan': {'page_count': 1, 'page_numbers': [1], 'additions': 3}}});
      expect(noticeText(full, _verdict({'status': 'blocked', 'reason': 'schedule'})).step, NextStep.rescan);
    });

    test('réponse absente ou inconnue : à relancer, sans rescanner', () {
      final t = noticeText(_gas, null);
      expect((t.title, t.step, t.button), ('Comparaison à relancer', NextStep.retry, 'Relancer la comparaison'));
    });
  });

  test('facture bloquée : seulement ce qui a été lu, sans réclamer le reste', () {
    final v = _verdict({'status': 'blocked', 'reason': 'schedule'});
    expect(readRows(const Bill(id: 'x', category: 'electricite'), v), isEmpty);
    expect(_rows(readRows(const Bill(id: 'x', category: 'electricite', total: 310), v)), [('Total TTC', '310,00 €', FactTone.normal)]);
  });

  test('box et mobile ensemble : le total n’est pas présenté comme le prix de la box', () {
    const b = Bill(id: 'x', category: 'telecom_internet', monthly: 59.99, total: 59.99);
    final v = _verdict({'status': 'question', 'questions': ['box_price']});
    expect(_n(billSubtitle(b, v)), 'Box internet · 59,99 €');
  });

  test('sans verdict, on montre quand même ce qui a été lu', () {
    expect(_rows(readRows(_mobile, null)), [('Prix par mois', '24,99 €', FactTone.normal), ('Données', '130 Go', FactTone.normal)]);
    expect(_rows(readRows(const Bill(id: 'x', category: 'eau'), null)), [
      ('Total TTC', 'à préciser', FactTone.missing), ('Volume', 'à préciser', FactTone.missing), ('Période', 'à préciser', FactTone.missing),
    ]);
  });

  test('crédit en ta faveur et heures creuses restent visibles', () {
    final b = Bill.fromRow({
      'id': 'e', 'category': 'electricite', 'total_amount_incl_tax': 1000, 'energy_kwh': 4000, 'period_start': '2025-03-01', 'period_end': '2026-03-01',
      'option_type': 'heures_creuses',
      'raw_extraction': {'contract': {'power_kva': 6}, 'amounts': {'credit_due': 70.5}, 'consumption': {'energy_hp_kwh': 1000, 'energy_hc_kwh': 3000}},
    });
    final v = _verdict({'status': 'question', 'questions': ['confirm'], 'known': {'kva': 6, 'option': 'heures_creuses'}});
    expect(_rows(readRows(b, v)), [
      ('Total TTC', '1 000,00 €', FactTone.normal), ('Crédit en ta faveur', '70,50 €', FactTone.normal),
      ('Consommation', '4 000 kWh', FactTone.normal), ('En heures creuses', '3 000 kWh', FactTone.normal),
      ('Période', '12 mois', FactTone.normal), ('Puissance', '6 kVA', FactTone.normal), ('Option', 'Heures creuses', FactTone.normal),
    ]);
  });

  test('une donnée venue d’une page précise la cite, un doute aussi', () {
    final b = Bill.fromRow({
      'id': 'p', 'category': 'electricite', 'total_amount_incl_tax': 75, 'energy_kwh': 320,
      'raw_extraction': {'scan': {'page_count': 3, 'page_numbers': [1, 2, 3], 'sources': {'amount_ttc': [1], 'energy_kwh': [3]}, 'conflicts': ['energy_kwh']}},
    });
    final rows = {for (final r in readRows(b, null)) r.label: r.source};
    expect(rows['Total TTC'], 'Voir p. 1');
    expect(rows['Consommation'], 'À vérifier p. 3');
  });

  group('vraies réponses du serveur', () {
    final all = (jsonDecode(File('test/fixtures/verdicts.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
    for (final f in all) {
      test(f['label'] as String, () {
        final bill = Bill.fromRow(f['row'] as Map<String, dynamic>);
        final c = Comparison.fromJson(f['response'] as Map<String, dynamic>);
        final v = c.verdict!;
        expect(c.available, isTrue);
        expect(c.hasSavings, f['response']['verdict']['counted'], reason: 'même règle que « À récupérer »');
        expect(c.bestSavings, c.hasSavings ? v.gap : 0);
        final texts = [billSubtitle(bill, v), ...warningLines(bill, v), ...assumptionLines(bill, v), for (final r in [...readRows(bill, v), ...changeRows(bill, v)]) ...[r.label, r.value]];
        if (v.status != VerdictStatus.question && v.status != VerdictStatus.blocked) {
          final t = verdictText(bill, v, today: _today);
          texts.addAll([t.pill, t.amount, t.unit, t.sentence, t.proof, priceScale(bill, v)!.you]);
          if (v.best != null) expect(t.button, isNotNull);
        }
        for (final text in texts) {
          expect(text.trim(), isNotEmpty);
          expect(text, isNot(anyOf(contains('null'), contains('NaN'), contains('  '), contains('.0 '))));
        }
      });
    }

    test('mêmes états et mêmes motifs que le serveur', () {
      final server = File('../supabase/functions/_shared/verdict.ts').readAsStringSync();
      Set<String> union(String name) => RegExp('"([a-z_]+)"')
          .allMatches(RegExp('export type $name =([^;]+);').firstMatch(server)!.group(1)!).map((m) => m.group(1)!).toSet();
      expect(verdictNotes, union('Note'));
      expect(blockedReasons, union('BlockedReason'));
      final statuses = RegExp(r'status: ("[^;]+);').firstMatch(server)!.group(1)!;
      expect(verdictStatuses.keys.toSet(), RegExp('"([a-z_]+)"').allMatches(statuses).map((m) => m.group(1)!).toSet());
    });
  });
}
