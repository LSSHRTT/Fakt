import 'dart:math' as math;

import 'models.dart';
import 'radar.dart';

enum _Intent { monthly, annual, increase, due, end, biggest, savings, consumption, unknown }

// Small nearest-example classifier. Character trigrams tolerate accents,
// conjugations and spelling mistakes. Only the intent is inferred. Numbers,
// dates and comparisons are computed from the selected records below.
class _Classifier {
  static const training = {
    _Intent.monthly: [
      'combien je paie par mois',
      'total mensuel de mes abonnements',
      'budget mensuel',
      'mes mensualités',
      'quel est mon abonnement',
      'je dépense combien',
      'prix de mon forfait',
      'par mois',
    ],
    _Intent.annual: [
      'combien par an',
      'à l’année',
      'budget annuel',
      'sur douze mois',
      'sur 12 mois',
      'coût annuel',
      'par an',
    ],
    _Intent.increase: [
      'quels tarifs ont augmenté',
      'pourquoi ma facture a augmenté',
      'quelles hausses',
      'compare avec la dernière facture',
      'évolution du prix',
      'pourquoi je paie plus cher',
      'ça a augmenté',
      'montant en hausse',
      'quelle différence',
      'pourquoi cette hausse',
    ],
    _Intent.due: [
      'quand dois je payer',
      'prochaine échéance',
      'prochain prélèvement',
      'dates de paiement',
      'quand payer ma facture',
      'mes échéances',
    ],
    _Intent.end: [
      'fin d’engagement',
      'quand se termine mon contrat',
      'suis je encore engagé',
      'fin de contrat',
      'engagement',
    ],
    _Intent.biggest: [
      'le plus gros abonnement',
      'quel abonnement coûte le plus cher',
      'le plus cher',
      'ma plus grosse dépense',
    ],
    _Intent.savings: [
      'combien puis je économiser',
      'mes économies possibles',
      'économies potentielles',
      'où économiser',
      'comment payer moins cher',
      'économiser par an',
    ],
    _Intent.consumption: [
      'ma consommation',
      'combien de kwh',
      'prix du kwh',
      'combien ai je consommé',
      'ma consommation électrique',
    ],
  };
  static Map<String, double> _features(String text) {
    final f = <String, double>{};
    for (final word in normalizeQuestion(text).split(' ')) {
      if (word.length < 3 && word != 'an' && word != '12') continue;
      f[word] = 2;
      final s = ' $word ';
      for (int i = 0; i + 3 <= s.length; i++) {
        f['#${s.substring(i, i + 3)}'] = 1;
      }
    }
    final norm = math.sqrt(f.values.fold<double>(0, (n, v) => n + v * v));
    return f.map((k, v) => MapEntry(k, v / norm));
  }

  static final samples = [
    for (final entry in training.entries)
      for (final text in entry.value) (entry.key, _features(text)),
  ];
  static _Intent classify(String text) {
    final q = _features(text);
    double best = .44;
    var result = _Intent.unknown;
    for (final (intent, sample) in samples) {
      final score = sample.entries.fold<double>(0, (sum, e) => sum + e.value * (q[e.key] ?? 0));
      if (score > best) {
        best = score;
        result = intent;
      }
    }
    return result;
  }
}

class Answer {
  const Answer(this.text, [this.sources = const []]);
  final String text;
  final List<Bill> sources;
}

class FaktoAssistant {
  FaktoAssistant(this.radar, this.savings);
  final Radar radar;
  final Map<String, double> savings;

  static const suggestions = [
    'Combien par mois ?',
    'Sur 12 mois ?',
    'Quelles hausses ?',
    'Prochaine échéance ?',
    'Fin d’engagement ?',
    'Mes économies possibles ?',
    'Ma consommation ?',
  ];
  static const _topics = {
    'electricite': ['electricite', 'electrique', 'electricite seule', 'courant'],
    'gaz': ['gaz'],
    'eau': ['eau'],
    'telecom_mobile': ['mobile', 'telephone', 'portable'],
    'telecom_internet': ['box', 'internet', 'fibre'],
    'assurance_auto': ['auto', 'voiture'],
    'assurance_habitation': ['habitation', 'maison'],
    'assurance_sante': ['mutuelle', 'sante'],
    'banque': ['banque'],
  };
  Answer reply(String question, {Contract? selected}) {
    if (radar.contracts.isEmpty) {
      return const Answer('Scanne une facture pour que je puisse lire ses montants.');
    }
    var query = ' ${normalizeQuestion(question)} ';
    final categories = <String>{};
    for (final entry in _topics.entries) {
      for (final alias in entry.value) {
        if (query.contains(' $alias ')) {
          categories.add(entry.key);
          query = query.replaceAll(' $alias ', ' ');
        }
      }
    }
    final providers = <String>{};
    for (final c in radar.contracts) {
      final name = normalizeQuestion(c.bill.provider ?? '');
      if (name.length >= 3 && query.contains(' $name ')) {
        providers.add(name);
        query = query.replaceAll(' $name ', ' ');
      }
    }
    final items = radar.contracts
        .where(
          (c) =>
              (selected == null || c == selected) &&
              (categories.isEmpty || categories.contains(c.bill.category)) &&
              (providers.isEmpty || providers.contains(normalizeQuestion(c.bill.provider ?? ''))),
        )
        .toList();
    if (items.isEmpty) {
      return const Answer('Je ne trouve pas de facture correspondante dans cette sélection.');
    }
    final intent = _Classifier.classify(query);
    final priced = items.where((c) => c.cents != null).toList();
    final sources = [for (final c in items) c.bill];
    switch (intent) {
      case _Intent.monthly:
      case _Intent.annual:
        if (priced.isEmpty) {
          return Answer(
            'Aucune mensualité en euros lisible. Le total de la facture peut couvrir plusieurs mois.',
            sources,
          );
        }
        final sum = priced.fold<int>(0, (s, c) => s + c.cents!);
        final annual = intent == _Intent.annual;
        return Answer(
          '${euros(sum * (annual ? 12 : 1) / 100)} ${annual ? 'sur 12 mois à tarif constant' : 'par mois'} pour ${priced.length} groupe${priced.length > 1 ? 's' : ''} sur ${items.length}. ${Radar.caveat}',
          [for (final c in priced) c.bill],
        );
      case _Intent.biggest:
        if (priced.isEmpty) return Answer('Aucune mensualité en euros disponible.', sources);
        return Answer(
          '${priced.first.label} · ${euros(priced.first.cents! / 100)} par mois avant remises éventuelles.',
          [priced.first.bill],
        );
      case _Intent.due:
      case _Intent.end:
        final end = intent == _Intent.end;
        for (final e in radar.events) {
          if (e.commitment == end && items.any((c) => c.history.contains(e.bill))) {
            return Answer(
              '${e.label} le ${e.date} · ${e.bill.title}.${end ? '' : ' La date de prélèvement peut être différente.'}',
              [e.bill],
            );
          }
        }
        return Answer(
          end ? 'Aucune fin d’engagement à venir indiquée.' : 'Aucune échéance à venir indiquée.',
          sources,
        );
      case _Intent.savings:
        final known = items.where((c) => c.bill.currency == 'EUR' && savings.containsKey(c.bill.id)).toList();
        if (known.isEmpty) {
          return Answer('Je n’ai pas de comparaison chiffrée pour ces dernières factures.', sources);
        }
        final sum = known.fold<double>(0, (s, c) => s + savings[c.bill.id]!);
        return Answer(
          '${euros(sum)} d’économies potentielles par an d’après ${known.length == 1 ? 'la dernière facture comparée' : 'les ${known.length} dernières factures comparées'}. Ce montant reste une estimation.',
          [for (final c in known) c.bill],
        );
      case _Intent.consumption:
        final energy = items.where((c) => c.bill.kwh != null).map((c) => c.bill).toList();
        if (energy.isEmpty) return Answer('Je ne trouve pas de consommation en kWh.', sources);
        return Answer(
          energy
              .map(
                (b) =>
                    '${b.title} · ${b.kwh} kWh${b.period == null ? '' : ' ${b.period}'}${b.unitPrice != null && b.currency == 'EUR' ? ' à ${euros(b.unitPrice!, decimals: 4)}/kWh' : ''}',
              )
              .join('\n'),
          energy,
        );
      case _Intent.increase:
        final comparable = items.where((c) => c.previous != null && c.bill.currency == 'EUR').toList();
        if (comparable.isEmpty) {
          return Answer('Il me faut deux factures datées en euros du même groupe pour comparer.', sources);
        }
        final details = <String>[];
        final evidence = <Bill>[];
        for (final c in comparable) {
          final a = c.previous!, b = c.bill;
          final parts = <String>[];
          void delta(String what, double? before, double? after, String unit, {int digits = 2}) {
            if (before == null || after == null) return;
            final d = (after - before).toStringAsFixed(digits);
            if (double.parse(d) == 0) return;
            parts.add('$what ${after > before ? '+' : ''}${d.replaceAll('.', ',')} $unit');
          }

          delta('total', a.total, b.total, '€');
          delta('abonnement', a.monthly, b.monthly, '€/mois');
          delta('consommation', a.kwh, b.kwh, 'kWh');
          delta('prix unitaire', a.unitPrice, b.unitPrice, '€/kWh', digits: 5);
          details.add('${c.label} · ${parts.isEmpty ? 'aucun écart chiffrable' : parts.join(', ')}.');
          evidence.addAll([b, a]);
        }
        return Answer(
          '${details.join('\n')}\nLes périodes et les remises peuvent varier. Ces écarts ne prouvent pas la cause du changement.',
          evidence,
        );
      case _Intent.unknown:
        return const Answer(
          'Je peux comparer tes montants, tes dates et ta consommation. Choisis une question ci-dessous ou précise ta demande.',
        );
    }
  }
}
