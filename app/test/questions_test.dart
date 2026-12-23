import 'dart:io';

import 'package:fakt/models.dart';
import 'package:fakt/questions.dart';
import 'package:fakt/verdict.dart';
import 'package:flutter_test/flutter_test.dart';

Verdict _ask(List<String> ids, {List<String> doubts = const [], Map<String, Object?> known = const {}}) =>
    Verdict.fromJson({'status': 'question', 'questions': ids, 'doubts': doubts, 'notes': [], 'known': known})!;

void main() {
  test('chaque question du serveur a un titre, une raison et une issue', () {
    final server = File('../supabase/functions/_shared/verdict.ts').readAsStringSync();
    final ids = RegExp('"([a-z0-9_]+)"')
        .allMatches(RegExp('export type QuestionId =([^;]+);').firstMatch(server)!.group(1)!).map((m) => m.group(1)!).toList();
    expect(ids.length, greaterThan(12));
    expect(questionIds, ids.toSet());
    for (final category in ['telecom_mobile', 'telecom_internet', 'electricite', 'gaz', 'assurance_auto', 'assurance_sante', 'banque', 'eau']) {
      for (final id in ids) {
        final q = questionFor(id, Bill(id: 'x', category: category), _ask([id], doubts: id == 'confirm' ? ['amount_ttc'] : []));
        expect(q.title.trim(), isNotEmpty);
        expect(q.why.trim(), isNotEmpty);
        expect(q.choices.isNotEmpty || q.input != null, isTrue, reason: 'toujours une réponse possible sans photo : $id');
      }
    }
  });

  test('technologie de la box : textes de la maquette', () {
    final q = questionFor('box_tech', const Bill(id: 'b', category: 'telecom_internet'), _ask(['box_tech']));
    expect(q.title, 'Ta box, c’est la fibre ?');
    expect(q.why, 'Ta facture ne l’écrit pas. Je te compare seulement à des box équivalentes à la tienne.');
    expect([for (final c in q.choices) (c.label, c.value)], [('Oui, la fibre', 'fibre'), ('Non, ADSL', 'adsl'), ('Box 4G ou 5G', '4g5g')]);
    expect((q.unsure!.label, q.unsure!.value), ('Je ne sais pas', 'unknown'));
    expect(q.page, isFalse);
  });

  test('puissance : la page d’abord, puis la réponse au doigt', () {
    final q = questionFor('power_kva', const Bill(id: 'e', category: 'electricite'), _ask(['power_kva']));
    expect(q.title, 'Il me manque ta puissance');
    expect(q.why, 'Elle est écrite sur la page du détail. Prends-la en photo, c’est le même scan.');
    expect((q.page, q.known), (true, 'Je la connais'));
    expect(q.choices.map((c) => c.value), containsAllInOrder([3, 6, 9, 12]));
    expect(q.choices.firstWhere((c) => c.value == 6).hint, 'Le plus courant');
    expect(q.unsure!.value, 'unknown');
  });

  test('l’ajout de page disparaît après 3 ajouts ou 12 pages', () {
    Bill bill(Map<String, Object> scan) => Bill.fromRow({'id': 'e', 'category': 'electricite', 'raw_extraction': {'scan': scan}});
    final three = bill({'page_count': 4, 'page_numbers': [1, 2, 3, 4], 'additions': 3});
    final twelve = bill({'page_count': 12, 'page_numbers': List.generate(12, (i) => i + 1)});
    for (final b in [three, twelve]) {
      expect(b.canAddPage, isFalse);
      expect(questionFor('power_kva', b, _ask(['power_kva'])).page, isFalse);
    }
    expect(bill({'page_count': 2, 'page_numbers': [1, 2]}).canAddPage, isTrue);
    expect(const Bill(id: 'x', category: 'gaz').canAddPage, isTrue);
  });

  test('box et mobile ensemble : on choisit la ligne de la box ou on tape son prix', () {
    final b = Bill.fromRow({
      'id': 'x', 'category': 'telecom_internet',
      'raw_extraction': {'line_items': [
        {'label': 'Forfait mobile 100 Go', 'amount': 14.99}, {'label': 'Livebox Classic', 'amount': 42.99}, {'label': 'Décodeur', 'amount': 0},
      ]},
    });
    final q = questionFor('box_price', b, _ask(['box_price']));
    expect([for (final c in q.choices) (c.label, c.value)], [('Livebox Classic', 42.99), ('Forfait mobile 100 Go', 14.99)]);
    expect(q.choices.first.hint!.replaceAll('\u00a0', ' '), '42,99 € par mois');
    expect(q.input!.unit, '€');
    expect(q.title, 'Ta box, c’est quelle ligne ?');
    expect(questionFor('box_price', const Bill(id: 'y', category: 'telecom_internet'), _ask(['box_price'])).title, 'Ta box, c’est combien par mois ?');
  });

  test('box et mobile avec une remise : le prix d’une ligne serait trop haut, on demande le prix payé', () {
    for (final line in [{'label': 'Remise Open', 'amount': -10}, {'label': 'Remise fidélité', 'amount': 10}, {'label': 'Réduction multi-lignes', 'amount': 5}]) {
      final b = Bill.fromRow({
        'id': 'x', 'category': 'telecom_internet',
        'raw_extraction': {'line_items': [{'label': 'Livebox Fibre', 'amount': 42.99}, {'label': 'Forfait mobile', 'amount': 14.99}, line]},
      });
      final q = questionFor('box_price', b, _ask(['box_price']));
      expect(q.choices, isEmpty, reason: '$line');
      expect(q.title, 'Ta box, c’est combien par mois ?');
      expect(q.why, 'Ta facture mélange box et mobile, avec des remises. Donne le prix de la box seule, remises déduites.');
    }
  });

  test('box et mobile : corriger le prix avant de répondre donne bien le prix de la box', () {
    const b = Bill(id: 'x', category: 'telecom_internet', monthly: 57.98);
    final field = editFields(b, _ask(['box_price'])).first;
    expect(correctionUpdate(b, {field.id: 32.99}), {'user_facts': {'box_monthly': 32.99}});
    expect(editFields(b, _ask(['box_tv'])).first.id, 'price');
  });

  test('dates lues mais impossibles : on les montre au lieu de dire qu’elles manquent', () {
    const b = Bill(id: 'x', category: 'electricite', periodStart: '2024-10-01', periodEnd: '2026-12-01');
    expect(questionFor('period', b, _ask(['period'])).why,
        'Je lis « du ${frDate('2024-10-01')} au ${frDate('2026-12-01')} », ça ne colle pas. Choisis la durée écrite sur ta facture.');
    expect(questionFor('period', const Bill(id: 'x', category: 'electricite'), _ask(['period'])).why, startsWith('Je n’ai pas trouvé ses dates.'));
  });

  test('électricité : la consommation sur un an se corrige aussi', () {
    const b = Bill(id: 'x', category: 'electricite', annualKwh: 42000);
    final field = editFields(b, null).firstWhere((f) => f.id == 'annual');
    expect(field.value, 42000);
    expect(correctionUpdate(b, {'annual': 4200.0}), {'user_facts': {'annual_kwh': 4200.0, 'confirmed': ['annual_kwh']}});
  });

  test('gaz : trois usages comme dans « Trouver une offre », ou la consommation exacte', () {
    const b = Bill(id: 'g', category: 'gaz');
    final q = questionFor('gas_use', b, _ask(['gas_use']));
    expect([for (final c in q.choices) (c.label, c.value)], [
      ('Cuisiner et l’eau chaude', 2000), ('Chauffer un appartement', 10000), ('Chauffer une maison', 17000),
    ]);
    expect(answerUpdate(b, 'gas_use', 10000), {'user_facts': {'gas_use': 10000}});
    expect(answerUpdate(b, 'gas_use', 11250.0, typed: true), {'user_facts': {'annual_kwh': 11250.0, 'confirmed': ['annual_kwh']}});
  });

  test('banque : sur un an ou sur un mois ; autres factures : la durée couverte', () {
    List<Object> spans(String category) => [for (final c in questionFor('period', Bill(id: 'x', category: category), _ask(['period'])).choices) c.value];
    expect(spans('banque'), [12, 1]);
    expect(spans('electricite'), [1, 2, 6, 12]);
    expect(answerUpdate(const Bill(id: 'x', category: 'banque'), 'period', 12), {'user_facts': {'span': 12}});
  });

  test('vérifier : les valeurs douteuses sont nommées, confirmées ensemble', () {
    const b = Bill(id: 'x', category: 'electricite', total: 980, kwh: 640, facts: {'confirmed': ['period_start']});
    final v = _ask(['confirm', 'power_kva'], doubts: ['amount_ttc', 'energy_kwh']);
    final q = questionFor('confirm', b, v);
    expect(q.title, 'C’est bien ça ?');
    expect(q.why, 'J’ai un doute sur le total et la consommation. Compare avec ta facture.');
    expect(q.choices.single.label, 'C’est bon');
    expect([for (final r in q.rows) (r.label, r.value.replaceAll('\u00a0', ' '))], [('Total TTC', '980,00 €'), ('Consommation', '640 kWh')]);
    expect(q.correct, isTrue);
    expect(answerUpdate(b, 'confirm', q.choices.single.value), {'user_facts': {'confirmed': ['period_start', 'amount_ttc', 'energy_kwh']}});
  });

  test('pages d’une autre facture : on demande, sans parler de « scan »', () {
    final q = questionFor('confirm', const Bill(id: 'x', category: 'telecom_mobile'), _ask(['confirm'], doubts: ['contract_number']));
    expect(q.title, 'C’est bien une seule facture ?');
    expect(q.choices.single.label, 'Oui, la même facture');
    expect(q.correct, isFalse);
    expect(q.restart, isTrue);
  });

  test('deux factures mélangées et un montant douteux : d’abord la bonne facture, puis le montant', () {
    const b = Bill(id: 'x', category: 'electricite', total: 980);
    final q = questionFor('confirm', b, _ask(['confirm'], doubts: ['amount_ttc', 'provider', 'contract_number']));
    expect(q.title, 'C’est bien une seule facture ?');
    expect(answerUpdate(b, 'confirm', q.choices.single.value), {'user_facts': {'confirmed': ['provider', 'contract_number']}});
  });

  test('doute que cette version ne connaît pas : on montre toute la lecture', () {
    const b = Bill(id: 'x', category: 'electricite', total: 980, kwh: 640);
    final q = questionFor('confirm', b, _ask(['confirm'], doubts: ['nouveau_champ']));
    expect(q.why, 'J’ai un doute sur la lecture. Compare avec ta facture.');
    expect(q.rows.length, greaterThan(1));
    expect(answerUpdate(b, 'confirm', q.choices.single.value), {'user_facts': {'confirmed': ['nouveau_champ']}});
  });

  test('question d’un serveur plus récent : corriger la lecture reste possible', () {
    final q = questionFor('nouvelle_question', const Bill(id: 'x', category: 'gaz'), _ask(['nouvelle_question']));
    expect(q.title, 'Il me manque une information');
    expect(q.correct, isTrue);
  });

  test('forfait mobile : prix douteux affiché comme prix par mois', () {
    const b = Bill(id: 'x', category: 'telecom_mobile', monthly: 24.99, total: 31.2);
    final q = questionFor('confirm', b, _ask(['confirm'], doubts: ['amount_ttc'], known: {'price': 24.99}));
    expect(q.why, 'J’ai un doute sur le prix par mois. Compare avec ta facture.');
    expect(q.rows.single.label, 'Prix par mois');
    expect(answerUpdate(b, 'confirm', q.choices.single.value), {'user_facts': {'confirmed': ['amount_ttc']}});
  });

  test('une réponse garde les précédentes et écrit au bon endroit', () {
    const b = Bill(id: 'x', category: 'telecom_internet', facts: {'box_tech': 'fibre', 'confirmed': ['data_go']});
    expect(answerUpdate(b, 'box_tv', true), {'user_facts': {'box_tech': 'fibre', 'confirmed': ['data_go'], 'tv': true}});
    expect(answerUpdate(b, 'box_price', 42.99), {'user_facts': {'box_tech': 'fibre', 'confirmed': ['data_go'], 'box_monthly': 42.99}});
    expect(answerUpdate(b, 'monthly_price', 39.99), {
      // Le total suit : sinon l'app redemanderait aussitôt « c'est bien ce prix ? ».
      'subscription_monthly': 39.99, 'user_facts': {'box_tech': 'fibre', 'confirmed': ['data_go', 'subscription_monthly', 'amount_ttc', 'monthly_price']},
    });
    const e = Bill(id: 'e', category: 'electricite');
    expect(answerUpdate(e, 'total', 158.0), {'total_amount_incl_tax': 158.0, 'user_facts': {'confirmed': ['amount_ttc']}});
    expect(answerUpdate(e, 'energy_kwh', 640.0), {
      'energy_kwh': 640.0, 'user_facts': {'confirmed': ['energy_kwh', 'energy_hp_kwh', 'energy_hc_kwh']},
    });
    expect(answerUpdate(e, 'power_kva', 9), {'user_facts': {'power_kva': 9}});
    expect(answerUpdate(e, 'option', 'heures_creuses'), {'user_facts': {'option': 'heures_creuses'}});
    expect(answerUpdate(const Bill(id: 'w', category: 'eau'), 'water_m3', 118.0), {'water_m3': 118.0, 'user_facts': {'confirmed': ['water_m3']}});
  });

  test('Go et personnes couvertes : mêmes colonnes qu’avant', () {
    const m = Bill(id: 'm', category: 'telecom_mobile');
    const sure = {'user_facts': {'confirmed': ['data_go']}};
    expect(answerUpdate(m, 'data_volume', 100), {'data_go': 100, 'data_unlimited': false, 'data_set_by_user': true, ...sure});
    expect(answerUpdate(m, 'data_volume', 'unlimited'), {'data_go': null, 'data_unlimited': true, 'data_set_by_user': true, ...sure});
    expect(answerUpdate(const Bill(id: 'h', category: 'assurance_sante'), 'persons', 4), {
      'insured_persons': 4, 'user_facts': {'confirmed': ['insured_persons']},
    });
  });

  test('nombre tapé à la française, bornes comprises', () {
    const euro = NumberInput(label: 'Prix', unit: '€', min: .5, max: 1000);
    for (final (text, value) in [('39,99', 39.99), (' 1 000 ', 1000.0), ('12.5 €', 12.5), ('1 000', 1000.0)]) {
      expect(euro.parse(text), value, reason: text);
    }
    for (final text in ['', 'abc', '0', '-5', '1001', '12,5,3', '1e3']) {
      expect(euro.parse(text), isNull, reason: text);
    }
    // Une durée en mois ou un nombre de personnes ne se coupe pas en deux.
    const months = NumberInput(label: 'Durée', unit: 'mois', min: 1, max: 12, whole: true);
    expect(months.parse('4 mois'), 4);
    expect(months.parse('2,5'), isNull);
  });

  group('corriger ce qui a été lu', () {
    test('les champs utiles à chaque facture, avec leur valeur', () {
      List<String> ids(String category) => [for (final f in editFields(Bill(id: 'x', category: category), null)) f.id];
      expect(ids('telecom_mobile'), ['price', 'data', 'commitment', 'category']);
      expect(ids('telecom_internet'), ['price', 'tech', 'tv', 'commitment', 'category']);
      expect(ids('electricite'), ['total', 'energy', 'period_start', 'period_end', 'annual', 'power', 'option', 'category']);
      expect(ids('gaz'), ['total', 'energy', 'period_start', 'period_end', 'annual', 'category']);
      expect(ids('assurance_auto'), ['price', 'commitment', 'category']);
      expect(ids('assurance_sante'), ['price', 'persons', 'commitment', 'category']);
      expect(ids('banque'), ['total', 'period_start', 'period_end', 'category']);
      expect(ids('eau'), ['total', 'water', 'period_start', 'period_end', 'category']);
      expect(ids('autre'), ['total', 'category']);
      const b = Bill(id: 'x', category: 'telecom_mobile', monthly: 24.99, dataGo: 130, engagementEnd: '2027-06-30');
      expect([for (final f in editFields(b, null)) f.value], [24.99, 130.0, '2027-06-30', 'telecom_mobile']);
      const box = Bill(id: 'x', category: 'telecom_internet', monthly: 39.99, facts: {'box_monthly': 30.0, 'box_tech': '4g5g', 'tv': false});
      expect([for (final f in editFields(box, null)) f.value], [30.0, '4g5g', false, null, 'telecom_internet']);
    });

    test('seuls les champs modifiés sont écrits, et leur doute est levé', () {
      const b = Bill(id: 'x', category: 'electricite', total: 158, facts: {'power_kva': 'unknown'});
      expect(correctionUpdate(b, {}), isEmpty);
      expect(correctionUpdate(b, {'total': 185.0, 'power': 9, 'period_end': '2026-12-01'}), {
        'total_amount_incl_tax': 185.0, 'period_end': '2026-12-01',
        'user_facts': {'power_kva': 9, 'confirmed': ['amount_ttc', 'period_end']},
      });
      expect(correctionUpdate(const Bill(id: 'x', category: 'telecom_internet'), {'tech': 'adsl', 'tv': true, 'category': 'telecom_mobile'}), {
        'category': 'telecom_mobile', 'user_facts': {'box_tech': 'adsl', 'tv': true, 'confirmed': ['category']},
      });
      expect(correctionUpdate(const Bill(id: 'x', category: 'assurance_auto'), {'commitment': null}), {
        'engagement_end_date': null, 'user_facts': {'confirmed': ['engagement_end_date']},
      });
      const grouped = Bill(id: 'x', category: 'telecom_internet', facts: {'box_monthly': 42.99});
      expect(correctionUpdate(grouped, {'price': 39.99}), {'user_facts': {'box_monthly': 39.99}});
    });
  });
}
