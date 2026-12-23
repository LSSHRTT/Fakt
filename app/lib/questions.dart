/// Ce que MyFakt demande quand la facture ne dit pas tout, et ce que la personne corrige.
/// Une réponse complète la facture : colonnes de `bills` ou `user_facts`. Dart pur, testé.
library;

import 'models.dart';
import 'verdict.dart';

class Choice {
  const Choice(this.label, this.value, {this.hint});

  final String label;
  final Object value;
  final String? hint;
}

/// Nombre tapé à la française, refusé hors des bornes.
class NumberInput {
  const NumberInput({required this.label, required this.unit, required this.min, required this.max, this.whole = false});

  final String label, unit;
  final double min, max;
  final bool whole;

  double? parse(String text) {
    var t = text.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.');
    final suffix = unit.replaceAll(' ', '');
    if (t.endsWith(suffix)) t = t.substring(0, t.length - suffix.length);
    if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(t)) return null;
    final value = double.parse(t);
    return value >= min && value <= max && (!whole || value == value.roundToDouble()) ? value : null;
  }

  /// Aide affichée quand la saisie n'est pas acceptée.
  String get rule => 'Indique un nombre${whole ? ' entier' : ''} de ${formatNumber(min)} à ${formatNumber(max)}\u00a0$unit.';
}

class Question {
  const Question(this.id, this.title, this.why, {
    this.choices = const [], this.unsure, this.input, this.page = false, this.known,
    this.rows = const [], this.correct = false, this.restart = false,
  });

  final String id, title, why;
  final List<Choice> choices;

  /// « Je ne sais pas » : une réponse aussi, le calcul prend alors la valeur la plus courante.
  final Choice? unsure;
  final NumberInput? input;

  /// La réponse est sur une page : la photographier ne compte pas comme un scan.
  final bool page;

  /// Avec une page à ajouter : bouton qui montre la réponse au doigt.
  final String? known;

  /// Valeurs à vérifier.
  final List<FactRow> rows;

  /// Propose « Corriger », ou de scanner chaque facture séparément.
  final bool correct, restart;
}

const _price = NumberInput(label: 'Prix par mois', unit: '€', min: .5, max: 1000);
const _total = NumberInput(label: 'Total TTC', unit: '€', min: .5, max: 100000);
const _energy = NumberInput(label: 'Consommation', unit: 'kWh', min: 1, max: 200000);
const _water = NumberInput(label: 'Volume', unit: 'm³', min: .1, max: 10000);
const _data = NumberInput(label: 'Données', unit: 'Go', min: .05, max: 5000);
const _span = NumberInput(label: 'Autre durée', unit: 'mois', min: 1, max: 12, whole: true);

const _techs = [Choice('Oui, la fibre', 'fibre'), Choice('Non, ADSL', 'adsl'), Choice('Box 4G ou 5G', '4g5g')];
const _powers = [
  Choice('3 kVA', 3), Choice('6 kVA', 6, hint: 'Le plus courant'), Choice('9 kVA', 9), Choice('12 kVA', 12), Choice('15 kVA', 15), Choice('18 kVA', 18),
];
const _options = [Choice('Base', 'base', hint: 'Même prix toute la journée'), Choice('Heures creuses', 'heures_creuses', hint: 'Moins cher la nuit')];
const _volumes = [
  Choice('5 Go', 5), Choice('20 Go', 20), Choice('50 Go', 50), Choice('100 Go', 100), Choice('200 Go', 200), Choice('350 Go', 350), Choice('Illimité', 'unlimited'),
];
const _persons = [Choice('1', 1), Choice('2', 2), Choice('3', 3), Choice('4', 4), Choice('5', 5), Choice('6+', 6)];
const _dontKnow = Choice('Je ne sais pas', 'unknown');

const questionIds = {
  'confirm', 'monthly_price', 'total', 'period', 'data_volume', 'persons', 'box_price', 'box_tech', 'box_tv',
  'power_kva', 'option', 'energy_kwh', 'gas_use', 'water_m3',
};

/// La question à afficher pour un identifiant du serveur.
Question questionFor(String id, Bill b, Verdict v) {
  final page = b.canAddPage, insurance = b.category.startsWith('assurance_');
  switch (id) {
    case 'confirm':
      return _confirm(b, v);
    case 'monthly_price':
      return Question(id, 'Combien tu paies par mois ?',
          insurance ? 'Je n’ai pas trouvé ta cotisation. Si tu paies à l’année, divise par 12.'
              : b.monthly != null ? 'Une remise m’échappe : le prix écrit et le total ne collent pas. Donne le prix que tu paies vraiment, hors achats.'
              : 'Je n’ai pas trouvé le prix de ton abonnement. Donne-le sans les achats ni le hors-forfait.',
          input: _price, page: page);
    case 'box_price':
      final box = RegExp(r'box|fibre|internet|[avx]dsl', caseSensitive: false);
      // Une remise porte sur la box, le mobile ou les deux : aucune ligne ne donne le prix payé.
      final lines = [if (!b.discounted) ...b.lines]..sort((x, y) {
          final a = box.hasMatch(x.label) ? 0 : 1, c = box.hasMatch(y.label) ? 0 : 1;
          return a != c ? a - c : y.amount.compareTo(x.amount);
        });
      return Question(id, lines.isEmpty ? 'Ta box, c’est combien par mois ?' : 'Ta box, c’est quelle ligne ?', b.discounted ? 'Ta facture mélange box et mobile, avec des remises. Donne le prix de la box seule, remises déduites.'
              : 'Ta facture mélange box et mobile. Je compare seulement la box.',
          choices: [for (final l in lines.take(4)) Choice(l.label, l.amount, hint: '${euros(l.amount)} par mois')], input: _price);
    case 'total':
      return Question(id, 'Il me manque le total', 'C’est le montant TTC à payer.${page ? ' S’il est sur une autre page, prends-la en photo, c’est le même scan.' : ''}',
          input: b.category == 'banque' ? const NumberInput(label: 'Total des frais', unit: '€', min: .5, max: 100000) : _total,
          page: page, known: page ? 'Je le connais' : null);
    case 'period':
      return b.category == 'banque'
          ? Question(id, 'Ces frais, c’est sur combien de temps ?', 'Le relevé de janvier couvre toute l’année passée. Les autres couvrent un mois.',
              choices: const [Choice('Sur un an', 12), Choice('Sur un mois', 1)], input: _span)
          : Question(id, 'Ta facture couvre combien de temps ?',
              b.periodStart != null && b.periodEnd != null ? 'Je lis « ${b.period} », ça ne colle pas. Choisis la durée écrite sur ta facture.'
                  : 'Je n’ai pas trouvé ses dates. Il me les faut pour calculer ton prix sur un an.',
              choices: const [Choice('1 mois', 1), Choice('2 mois', 2), Choice('6 mois', 6), Choice('1 an', 12)], input: _span, page: page);
    case 'data_volume':
      return Question(id, 'Combien de Go dans ton forfait ?', 'Ta facture ne l’écrit pas. Je te compare seulement à des forfaits avec au moins autant de Go.',
          choices: _volumes, input: _data);
    case 'persons':
      return Question(id, 'Combien de personnes couvertes ?', 'La moyenne se calcule par personne. Compte tout le monde sur ce contrat.', choices: _persons);
    case 'box_tech':
      return Question(id, 'Ta box, c’est la fibre ?', 'Ta facture ne l’écrit pas. Je te compare seulement à des box équivalentes à la tienne.',
          choices: _techs, unsure: _dontKnow);
    case 'box_tv':
      return Question(id, 'Tu veux garder la TV ?', 'Si oui, je te compare seulement à des box avec la TV.',
          choices: const [Choice('Je garde la TV', true), Choice('Je m’en passe', false)]);
    case 'power_kva':
      return Question(id, 'Il me manque ta puissance',
          page ? 'Elle est écrite sur la page du détail. Prends-la en photo, c’est le même scan.'
              : 'Elle est écrite en kVA sur ta facture, ou dans l’app de ton fournisseur.',
          choices: _powers, unsure: _dontKnow, page: page, known: page ? 'Je la connais' : null);
    case 'option':
      return Question(id, 'Base ou heures creuses ?', 'Ta facture ne l’écrit pas. Je te compare seulement à des offres avec la même option.',
          choices: _options, unsure: _dontKnow, page: page);
    case 'energy_kwh':
      return Question(id, 'Il me manque ta consommation',
          '${page ? 'Elle est écrite en kWh sur la page du détail. Prends-la en photo, c’est le même scan.' : 'Elle est écrite en kWh sur ta facture.'}'
          '${b.category == 'gaz' ? ' Prends bien les kWh, pas les m³.' : ''}',
          input: _energy, page: page, known: page ? 'Je la connais' : null);
    case 'gas_use':
      return Question(id, 'Le gaz te sert à quoi ?', 'On chauffe surtout l’hiver : une seule facture ne suffit pas pour calculer ton année.',
          choices: const [Choice('Cuisiner et l’eau chaude', 2000), Choice('Chauffer un appartement', 10000), Choice('Chauffer une maison', 17000)],
          input: const NumberInput(label: 'Consommation sur un an', unit: 'kWh', min: 1, max: 200000));
    case 'water_m3':
      return Question(id, 'Il me manque ton volume d’eau',
          page ? 'Il est écrit en m³ sur la page du détail. Prends-la en photo, c’est le même scan.' : 'Il est écrit en m³ sur ta facture.',
          input: _water, page: page, known: page ? 'Je le connais' : null);
    default:
      // Question d'un serveur plus récent que l'app.
      return Question(id, 'Il me manque une information', 'Vérifie ce que j’ai lu et corrige si besoin.', rows: readRows(b, v), correct: true);
  }
}

const _identity = {'contract_number', 'provider'};

Question _confirm(Bill b, Verdict v) {
  final identity = v.doubts.where(_identity.contains).toList();
  if (identity.isNotEmpty) {
    final what = identity.contains('provider') ? 'fournisseur' : 'numéro de contrat';
    return Question('confirm', 'C’est bien une seule facture ?', 'Je lis plusieurs fois un $what différent. Si tu as mélangé deux factures, scanne-les séparément.',
        choices: [Choice('Oui, la même facture', identity)], restart: true);
  }
  const energy = {'energy_kwh', 'energy_hp_kwh', 'energy_hc_kwh'};
  FactRow row(FactIcon icon, String label, String? value) => FactRow(icon, label, value ?? missingValue, tone: value == null ? FactTone.missing : FactTone.normal);
  final read = {for (final r in readRows(b, v)) r.label: r};
  final kinds = <String, FactRow?>{};
  for (final name in v.doubts) {
    final (what, fact) = switch (name) {
      'amount_ttc' || 'subscription_monthly' when b.perMonth => ('le prix par mois', read['Prix par mois']),
      'amount_ttc' => ('le total', read['Total TTC'] ?? read['Total des frais']),
      _ when energy.contains(name) => ('la consommation', read['Consommation']),
      'annual_kwh' => ('la consommation sur un an', read['Sur un an']),
      'water_m3' => ('le volume d’eau', read['Volume']),
      'period_start' || 'period_end' => ('les dates', row(FactIcon.period, 'Période', b.period)),
      'power_kva' => ('la puissance', read['Puissance']),
      'option_type' => ('l’option', read['Option']),
      'data_go' => ('les Go', read['Données']),
      'insured_persons' => ('le nombre de personnes', read['Personnes couvertes']),
      'engagement_end_date' => ('la fin de ton engagement', row(FactIcon.commitment, 'Fin d’engagement', frDate(b.engagementEnd))),
      'category' => ('le type de facture', row(FactIcon.plan, 'Type de facture', categoryLabel(b.category))),
      _ => ('la lecture', null),
    };
    kinds.putIfAbsent(what, () => fact);
  }
  if (kinds.isEmpty) kinds['la lecture'] = null;
  final names = kinds.keys.toList();
  final what = names.length == 1 ? names.single : '${names.take(names.length - 1).join(', ')} et ${names.last}';
  final rows = kinds.values.nonNulls.toList();
  return Question('confirm', 'C’est bien ça ?', 'J’ai un doute sur $what. Compare avec ta facture.',
      choices: [Choice('C’est bon', v.doubts)], rows: rows.length == kinds.length ? rows : read.values.toList(), correct: true);
}

// ───────────── Enregistrer une réponse ou une correction ─────────────

typedef _Write = ({Map<String, Object?> columns, Map<String, Object?> facts, List<String> confirmed});

/// Où s'écrit une valeur donnée par la personne, et les doutes de lecture qu'elle lève.
_Write _write(Bill b, String field, Object? value) {
  _Write column(String name, [List<String>? confirmed]) => (columns: {name: value}, facts: const {}, confirmed: confirmed ?? [name]);
  _Write fact(String name, [List<String> confirmed = const []]) => (columns: const {}, facts: {name: value}, confirmed: confirmed);
  return switch (field) {
    'price' when b.facts['box_monthly'] != null => fact('box_monthly'),
    // « monthly_price » : prix tapé, à prendre tel quel, sans redéduire les remises lues.
    'price' => column('subscription_monthly', ['subscription_monthly', 'amount_ttc', 'monthly_price']),
    'total' => column('total_amount_incl_tax', ['amount_ttc']),
    'energy' => column('energy_kwh', ['energy_kwh', 'energy_hp_kwh', 'energy_hc_kwh']),
    'water' => column('water_m3'),
    'period_start' || 'period_end' || 'category' => column(field),
    'commitment' => column('engagement_end_date'),
    'persons' => column('insured_persons'),
    'data' => (
        columns: {'data_go': value == 'unlimited' ? null : value, 'data_unlimited': value == 'unlimited', 'data_set_by_user': true},
        facts: const {}, confirmed: ['data_go'],
      ),
    'tech' => fact('box_tech'),
    'tv' => fact('tv'),
    'power' => fact('power_kva'),
    'option' => fact('option'),
    'annual' => fact('annual_kwh', ['annual_kwh']),
    'box_price' => fact('box_monthly'),
    'gas_use' => fact('gas_use'),
    'span' => fact('span'),
    _ => throw ArgumentError.value(field, 'field'),
  };
}

Map<String, dynamic> _update(Bill b, Iterable<_Write> writes) {
  final confirmed = {...?(b.facts['confirmed'] as List?)?.whereType<String>(), for (final w in writes) ...w.confirmed};
  return {
    for (final w in writes) ...w.columns,
    // Remplacé en entier : les réponses précédentes sont reprises.
    if (writes.any((w) => w.facts.isNotEmpty || w.confirmed.isNotEmpty))
      'user_facts': {...b.facts, for (final w in writes) ...w.facts, if (confirmed.isNotEmpty) 'confirmed': confirmed.toList()},
  };
}

/// Ce que la réponse à une question écrit sur la facture. [typed] : nombre tapé, plus sûr qu'un ordre de grandeur.
Map<String, dynamic> answerUpdate(Bill b, String id, Object value, {bool typed = false}) {
  if (id == 'confirm') {
    return _update(b, [(columns: const {}, facts: const {}, confirmed: (value as List).cast<String>())]);
  }
  final field = switch (id) {
    'monthly_price' => 'price',
    'box_tech' => 'tech',
    'box_tv' => 'tv',
    'power_kva' => 'power',
    'energy_kwh' => 'energy',
    'water_m3' => 'water',
    'data_volume' => 'data',
    'period' => 'span',
    'gas_use' when typed => 'annual',
    _ => id,
  };
  return _update(b, [_write(b, field, value)]);
}

/// Une ligne de la feuille « Corriger » : un nombre à taper, un choix, sinon une date.
class EditField {
  const EditField(this.id, this.label, this.value, {this.input, this.choices = const [], this.optional = false});

  final String id, label;
  final Object? value;
  final NumberInput? input;
  final List<Choice> choices;

  /// Peut être vidé : tout le monde n'est pas engagé.
  final bool optional;

  bool get isDate => input == null && choices.isEmpty;
}

/// Les valeurs qui comptent pour cette facture, telles que MyFakt les a retenues.
List<EditField> editFields(Bill b, Verdict? v) {
  Object? kept(String key, Object? read) => v?.known[key] ?? read;
  double? number(Object? x) => toDouble(x);
  final facts = b.facts;
  // Box et mobile ensemble : le prix corrigé est celui de la box, pas de la facture.
  final price = EditField(v?.questions.contains('box_price') == true ? 'box_price' : 'price', 'Prix par mois', number(facts['box_monthly']) ?? number(kept('price', b.monthly)), input: _price);
  final total = EditField('total', b.category == 'banque' ? 'Total des frais' : 'Total TTC', b.total, input: _total);
  final energy = EditField('energy', 'Consommation', b.kwh, input: _energy);
  final period = [EditField('period_start', 'Début de période', b.periodStart), EditField('period_end', 'Fin de période', b.periodEnd)];
  final commitment = EditField('commitment', b.category.startsWith('assurance_') ? 'Échéance du contrat' : 'Engagé jusqu’au', b.engagementEnd, optional: true);
  final category = EditField('category', 'Type de facture', b.category,
      choices: [for (final e in categoryLabels.entries) Choice(e.value, e.key)]);
  final annual = EditField('annual', 'Consommation sur un an', number(facts['annual_kwh']) ?? b.annualKwh ?? number(facts['gas_use']), input: _energy);
  Object? fact(String key) => facts[key] == 'unknown' ? null : facts[key];
  return [
    ...switch (b.category) {
      'telecom_mobile' => [
          price,
          EditField('data', 'Données', b.dataUnlimited ? 'unlimited' : number(kept('data', b.dataGo)), input: _data, choices: const [Choice('Illimité', 'unlimited')]),
          commitment,
        ],
      'telecom_internet' => [
          price,
          EditField('tech', 'Technologie', fact('box_tech') ?? kept('tech', null),
              choices: const [Choice('Fibre', 'fibre'), Choice('ADSL', 'adsl'), Choice('4G ou 5G', '4g5g')]),
          EditField('tv', 'TV', facts['tv'] ?? kept('tv', null), choices: const [Choice('Avec la TV', true), Choice('Sans', false)]),
          commitment,
        ],
      'electricite' => [
          total, energy, ...period, annual,
          EditField('power', 'Puissance', fact('power_kva') ?? kept('kva', b.powerKva), choices: _powers),
          EditField('option', 'Option', fact('option') ?? kept('option', b.tariffOption), choices: _options),
        ],
      'gaz' => [total, energy, ...period, annual],
      'assurance_auto' || 'assurance_habitation' => [price, commitment],
      'assurance_sante' => [price, EditField('persons', 'Personnes couvertes', kept('persons', b.persons), choices: _persons), commitment],
      'banque' => [total, ...period],
      'eau' => [total, EditField('water', 'Volume', b.waterM3, input: _water), ...period],
      _ => [total],
    },
    category,
  ];
}

/// Ce que la feuille « Corriger » enregistre : seulement les champs changés.
Map<String, dynamic> correctionUpdate(Bill b, Map<String, Object?> changes) =>
    changes.isEmpty ? const {} : _update(b, [for (final e in changes.entries) _write(b, e.key, e.value)]);
