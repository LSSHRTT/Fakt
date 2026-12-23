/// Le verdict calculé par le serveur (`verdict.ts`) et les phrases affichées.
/// Dart pur, testé (verdict_test.dart).
library;

import 'dart:math';

import 'models.dart';

enum VerdictStatus { overpaying, wellPlaced, aboveAverage, average, belowAverage, question, blocked }

const verdictStatuses = <String, VerdictStatus>{
  'overpaying': VerdictStatus.overpaying,
  'well_placed': VerdictStatus.wellPlaced,
  'above_average': VerdictStatus.aboveAverage,
  'average': VerdictStatus.average,
  'below_average': VerdictStatus.belowAverage,
  'question': VerdictStatus.question,
  'blocked': VerdictStatus.blocked,
};
const verdictNotes = {
  'temporary_discount', 'check_fibre', 'estimated_year', 'estimated_use', 'estimated_power', 'estimated_option', 'estimated_split',
};
const blockedReasons = {'partial', 'currency', 'category', 'dual', 'schedule', 'small_bill', 'no_offer'};

/// Montants en euros TTC sur 12 mois, 0 si le serveur ne les donne pas.
class Verdict {
  const Verdict._({
    required this.status, required this.current, required this.gap, required this.lowest, required this.highest,
    required this.count, required this.average, required this.source, required this.questions, required this.doubts,
    required this.notes, required this.known, required this.counted, this.best, this.insurer, this.engagedUntil, this.reason,
  });

  final VerdictStatus status;
  final double current, gap, lowest, highest, average;
  final int count;
  final String source;
  final List<String> questions, doubts;
  final Set<String> notes;

  /// Faits retenus pour le calcul, lus ou donnés par la personne.
  final Map<String, Object?> known;

  /// Économie sûre : elle compte dans « À récupérer ».
  final bool counted;
  final Offer? best, insurer;
  final String? engagedUntil, reason;

  /// Null si la réponse est inconnue ou incomplète : mieux vaut relancer qu'afficher un verdict faux.
  static Verdict? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final status = verdictStatuses[raw['status']];
    if (status == null) return null;
    double number(String key) {
      final n = toDouble(raw[key]);
      return n != null && n.isFinite && n > 0 ? n : 0;
    }

    List<String> names(String key) => raw[key] is List ? (raw[key] as List).whereType<String>().toList() : const [];
    final best = _offer(raw['best']);
    final reason = raw['reason'] as String?;
    final v = Verdict._(
      status: status,
      current: number('current'),
      gap: number('gap'),
      lowest: number('lowest'),
      highest: number('highest'),
      count: number('count').round(),
      average: number('average'),
      source: raw['source'] as String? ?? '',
      questions: names('questions'),
      doubts: names('doubts'),
      notes: names('notes').toSet(),
      known: raw['known'] is Map ? Map<String, Object?>.from(raw['known'] as Map) : const {},
      counted: raw['counted'] == true && status == VerdictStatus.overpaying,
      best: best,
      insurer: _offer(raw['insurer']),
      engagedUntil: raw['engaged_until'] as String?,
      reason: status != VerdictStatus.blocked ? null : blockedReasons.contains(reason) ? reason : 'no_offer',
    );
    final scale = v.current > 0 && v.lowest > 0 && v.highest > 0 && v.count > 0;
    final complete = switch (status) {
      VerdictStatus.overpaying => scale && v.gap > 0 && (best?.annualPrice ?? 0) > 0,
      VerdictStatus.wellPlaced => scale && (raw['best'] == null || (best?.annualPrice ?? 0) > 0),
      VerdictStatus.aboveAverage || VerdictStatus.average || VerdictStatus.belowAverage =>
        v.current > 0 && v.average > 0 && v.source.isNotEmpty,
      VerdictStatus.question => v.questions.isNotEmpty,
      VerdictStatus.blocked => true,
    };
    return complete ? v : null;
  }

  static Offer? _offer(Object? raw) {
    if (raw is! Map) return null;
    final offer = Offer.fromJson(Map<String, dynamic>.from(raw));
    final uri = Uri.tryParse(offer.url ?? '');
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && offer.name.trim().isNotEmpty ? offer : null;
  }
}

// ───────────── Nombres ─────────────

String _solid(String s) => s.replaceAll(' ', '\u00a0');

/// « 2 210 € », sans coupure en fin de ligne.
String _money(double v, {int decimals = 0}) => _solid(euros(v, decimals: decimals));

/// « 74 € » ou « 39,99 € ».
String _price(double v) => _money(v, decimals: (v * 100).round() % 100 == 0 ? 0 : 2);

/// Le prix comparé, arrondi pour que « toi » moins « lui » donne bien l'écart affiché.
String _against(double mine, double other) => _money(mine.roundToDouble() - (mine - other).round());

/// « 11 000 », « 12,5 ».
String formatNumber(double v) =>
    _solid(euros(v).replaceFirst(RegExp(r'\s€$'), '').replaceFirstMapped(RegExp(r',(\d?)0+$'), (m) => m[1]!.isEmpty || m[1] == '0' ? '' : ',${m[1]}'));

String _amount(Bill b, double v) =>
    b.currency == 'EUR' ? _money(v, decimals: 2) : '${_money(v, decimals: 2).replaceFirst('€', '')}${b.currency.isEmpty ? 'devise inconnue' : b.currency}';

/// Durée couverte : « 2 mois », « 45 jours ». Moins de 28 jours : la réponse de la personne, sinon rien.
String? coveredText(Bill b) {
  final start = DateTime.tryParse(b.periodStart ?? ''), end = DateTime.tryParse(b.periodEnd ?? '');
  var days = 0;
  if (start != null && end != null) {
    final next = DateTime.utc(end.year, end.month, end.day + 1);
    days = next.difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    // « Du 1er juin au 1er juillet » : le dernier jour n'est pas compris, comme sur le serveur.
    if (next.day != start.day) days--;
  }
  if (days >= 28 && days <= 400) {
    final months = days * 12 / 365, near = months.round();
    return (months - near).abs() <= .15 ? '$near\u00a0mois' : '$days\u00a0jours';
  }
  final span = toDouble(b.facts['span']);
  return span == null ? null : '${span.round()}\u00a0mois';
}

/// « Gaz · 2 210 € par an », « Box internet · 39,99 € par mois ».
String billSubtitle(Bill b, Verdict? v) {
  // Prix refusé par le serveur (box et mobile ensemble, remise obscure) : on montre le total.
  final price = !b.perMonth ? null : toDouble(v?.known['price']) ?? (v?.status == VerdictStatus.question ? null : b.monthly);
  final covered = coveredText(b);
  final cost = price != null && b.currency == 'EUR' ? '${_price(price)} par mois'
      : b.total == null ? null
      : b.perMonth || covered == null || b.currency != 'EUR' ? _amount(b, b.total!)
      : '${_price(b.total!)} ${covered.startsWith('12\u00a0mois') ? 'par an' : 'pour $covered'}';
  return [categoryLabel(b.category), ?cost].join(' · ');
}

// ───────────── Offres ─────────────

/// Les relevés officiels écrivent « ZEN ONLINE » : on affiche « Zen Online ».
String _planName(String plan) {
  final text = plan.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (text != text.toUpperCase()) return text;
  const keep = {'TV', 'HC', 'HP', 'HP/HC', 'HC/HP', 'SFR', 'EDF', 'RED'};
  return text.split(' ').map((w) => w.length < 2 || keep.contains(w) || w.contains(RegExp(r'\d')) ? w : w[0] + w.substring(1).toLowerCase()).join(' ');
}

/// « SFR Fibre Starter », « Lebara 350 Go 5G » : la marque une seule fois.
String offerTitle(String name, String plan) {
  final text = _planName(plan).replaceFirst(RegExp(r'^(?:forfait|offre|abonnement)\s+', caseSensitive: false), '').replaceAll(' - ', ' ');
  if (text.isEmpty) return name;
  return text.toLowerCase().startsWith(name.toLowerCase()) ? text : '$name $text';
}

/// Nom court pour un bouton : « Octopus Energy » → « Octopus ».
String _brand(String name) {
  final short = name.replaceFirst(RegExp(r'\s+(?:energy|[ée]nergies?|france)$', caseSensitive: false), '');
  return short.isEmpty ? name : short;
}

String? _plan(Offer o) => o.detail['plan'] as String?;

String _title(Offer o) => offerTitle(o.name, _plan(o) ?? '');

/// Énergie : les noms à rallonge passent dans « Ce qui change », sauf chez son propre fournisseur.
String _supplier(Bill b, Offer o) {
  final own = (b.provider ?? '').toLowerCase().contains(_brand(o.name).toLowerCase());
  return _title(o).length > 34 && !own ? o.name : _title(o);
}

/// Promo ou frais : le prix affiché est une moyenne sur la première année.
bool _averaged(Offer o) => o.detail['promo_months'] != null || (toDouble(o.detail['setup_fee']) ?? 0) > 0;

const _techs = {'fibre': 'Fibre', 'adsl': 'ADSL', '4g': '4G', '5g': '5G', '4g5g': '4G ou 5G'};

/// Ce que l'offre garde ou ajoute, en fin de phrase.
String _extra(Bill b, Verdict v, Offer o) {
  if (b.category == 'telecom_mobile') {
    if (!o.detail.containsKey('data_go')) return '';
    final offer = toDouble(o.detail['data_go']), mine = v.known['data'];
    if (offer == null) return mine == 'unlimited' ? ', toujours en illimité' : ', en illimité';
    final more = mine is num ? offer - mine : 0.0;
    return more > 0 ? ', avec ${formatNumber(more)}\u00a0Go de plus' : mine is num ? ', avec autant de Go' : '';
  }
  final tech = v.known['tech'] == null ? null : _techs[o.detail['tech']];
  final tv = o.detail['tv'] == true ? v.known['tv'] : null;
  final line = tech == null ? '' : tech == 'Fibre' ? ', en fibre' : ', en $tech';
  if (tv == true) return tech == 'Fibre' ? ', fibre et TV comprises' : '$line, TV comprise';
  return tv == false ? '$line, avec la TV en plus' : line;
}

String _offerSentence(Bill b, Verdict v) {
  final o = v.best, now = b.perMonth ? _price(v.current / 12) : _money(v.current);
  if (o == null) {
    return v.count == 1
        ? 'Tu as déjà le meilleur prix : la seule offre équivalente n’est pas vraiment moins chère.'
        : 'Tu as déjà le meilleur prix : aucune des ${v.count} offres équivalentes n’est vraiment moins chère.';
  }
  final price = b.perMonth ? _price(o.annualPrice! / 12) : _against(v.current, o.annualPrice!);
  final who = b.perMonth ? _title(o) : _supplier(b, o);
  if (v.status == VerdictStatus.wellPlaced) {
    final about = v.notes.any((n) => n.startsWith('estimated')) ? 'environ ' : '';
    return 'Tu paies $about$now par ${b.perMonth ? 'mois' : 'an'}. La moins chère, $who, est à $price'
        '${b.perMonth && _averaged(o) ? ' en moyenne la première année' : ''}. Rien ne presse.';
  }
  if (!b.perMonth) return 'Pour la même consommation, $who te coûterait $price par an au lieu de $now.';
  return _averaged(o)
      ? '$who te coûterait $price par mois en moyenne la première année, au lieu de $now${_extra(b, v, o)}.'
      : '$who est à $price par mois au lieu de $now${_extra(b, v, o)}.';
}

String _when(String? iso, DateTime today) {
  final date = DateTime.tryParse(iso ?? '')?.toLocal();
  if (date == null) return 'récemment';
  final days = DateTime.utc(today.year, today.month, today.day).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
  return days <= 0 ? 'aujourd’hui' : days == 1 ? 'hier' : 'le ${frDate(date.toIso8601String())}';
}

const _partner = ' Lien partenaire : MyFakt peut toucher une commission, sans influencer le choix.';

/// D'où viennent les prix, et à quoi la facture a été comparée.
String _offerProof(Bill b, Verdict v, DateTime today) {
  final o = v.best, partner = o?.partner == true ? _partner : '';
  if (b.category == 'electricite') {
    return 'Comparateur officiel du Médiateur de l’énergie, à puissance et consommation égales.'
        '${frDate(o?.checkedAt) == null ? '' : ' Relevé du ${frDate(o!.checkedAt)}.'}$partner';
  }
  final data = v.known['data'], tech = _techs[v.known['tech']];
  final mobile = b.category == 'telecom_mobile';
  final pool = mobile
      ? 'forfaits ${data is num ? 'd’au moins ${formatNumber(data.toDouble())}\u00a0Go' : 'illimités'}'
      : b.category == 'gaz' ? 'offres de gaz'
      : 'offres${tech == null ? '' : ' ${tech == 'Fibre' ? 'fibre' : tech}'}${v.known['tv'] == true ? ' avec TV' : ''}';
  if (o == null) return 'Comparé à ${v.count} $pool, relevé${mobile ? '' : 'e'}s chaque jour.';
  final when = _when(o.checkedAt, today);
  final found = v.count == 1 ? 'Seule offre équivalente, relevée $when' : 'Prix relevé $when parmi ${v.count} ${b.category == 'gaz' ? 'offres' : pool}';
  return '$found${b.category == 'gaz' ? ', taxes comprises. Il peut varier un peu selon ta commune' : ''}.$partner';
}

// ───────────── Moyennes ─────────────

String _averageSentence(Bill b, VerdictStatus status) {
  if (b.category == 'eau') {
    return status == VerdictStatus.belowAverage
        ? 'À volume égal, ton eau coûte moins cher que la moyenne.'
        : 'À volume égal. Le prix de l’eau est fixé par ta commune : pour payer moins, seule ta consommation compte.';
  }
  final depends = switch (b.category) {
    'assurance_auto' => 'ton prix dépend de ton âge, de ta voiture et de tes garanties',
    'assurance_habitation' => 'ton prix dépend de ton logement et de tes garanties',
    'assurance_sante' => 'ton prix dépend de ton âge et de tes garanties',
    _ => 'ton total dépend de ta carte et des services que tu utilises',
  };
  if (b.category == 'banque' && status == VerdictStatus.aboveAverage) {
    return 'C’est un repère : $depends. Demande à ta banque d’enlever les options que tu n’utilises pas.';
  }
  return switch (status) {
    VerdictStatus.aboveAverage => 'C’est un repère, pas une économie promise : $depends.',
    VerdictStatus.belowAverage => b.category == 'banque'
        ? 'Tes frais sont déjà bas. C’est un repère : $depends.'
        : 'Ton prix est déjà bas. Vérifie surtout que tes garanties te suffisent.',
    _ => 'Tu es au prix habituel. C’est un repère : $depends.',
  };
}

// ───────────── Ce que montre la carte ─────────────

typedef VerdictText = ({
  /// [value] : le montant arrondi, pour le faire défiler jusqu'à [amount].
  String pill, double value, String amount, String unit, String sentence, String proof,
  /// Null : aucune offre à proposer. [soft] : bouton discret, rien ne presse.
  String? button, String? url, bool soft,
});

/// Textes d'un verdict chiffré (ni question, ni blocage).
VerdictText verdictText(Bill b, Verdict v, {DateTime? today}) {
  final date = today ?? DateTime.now();
  if (v.average > 0) {
    final gap = b.perMonth ? v.gap / 12 : v.gap, per = b.perMonth ? 'mois' : 'an';
    final (pill, unit) = switch (v.status) {
      VerdictStatus.aboveAverage => ('Au-dessus de la moyenne', 'de plus par $per que la moyenne'),
      VerdictStatus.belowAverage => ('En dessous de la moyenne', 'de moins par $per que la moyenne'),
      _ => ('Dans la moyenne', 'd’écart par $per avec la moyenne'),
    };
    final quote = v.insurer;
    return (
      pill: pill, value: gap.roundToDouble(), amount: gap < 1 ? '<\u00a01\u00a0€' : _money(gap), unit: unit, sentence: _averageSentence(b, v.status),
      proof: '${v.source}.${quote == null ? '' : ' Devis chez ${quote.name}.'}${quote?.partner == true ? _partner : ''}',
      button: quote == null ? null : 'Faire un devis gratuit', url: quote?.url, soft: v.status != VerdictStatus.aboveAverage,
    );
  }
  final over = v.status == VerdictStatus.overpaying, best = v.best;
  return (
    pill: over ? 'Tu paies trop' : 'Bien placé',
    value: best == null ? 0 : v.gap.roundToDouble(),
    amount: _money(best == null ? 0 : v.gap),
    unit: over ? 'de trop par an' : best == null ? 'de trop' : 'd’écart par an avec le moins cher',
    sentence: _offerSentence(b, v),
    proof: _offerProof(b, v, date),
    button: best == null ? null : over ? 'Voir l’offre ${_brand(best.name)}' : 'Voir l’offre quand même',
    url: best?.url,
    soft: !over || v.engagedUntil != null,
  );
}

/// Ce que la personne peut faire quand rien n'est comparable. [search] : « Trouver une offre », énergie par énergie.
enum NextStep { retry, rescan, addPage, correct, search }

typedef NoticeText = ({String title, String body, NextStep? step, String? button});

/// Pas de chiffre possible : la raison et la suite. Sans verdict, il suffit de relancer.
NoticeText noticeText(Bill b, Verdict? v) {
  final paid = v == null || v.current <= 0 ? '' : 'Tu paies ${b.perMonth ? '${_price(v.current / 12)} par mois' : '${_money(v.current)} par an'}. ';
  return switch (v?.reason) {
    'partial' => (
        title: 'Il manque des pages', body: 'Je n’ai pas pu lire toute la facture. Importe-la en entier pour un résultat fiable.',
        step: NextStep.rescan, button: 'Importer à nouveau',
      ),
    'currency' => (
        title: 'Facture dans une autre devise', body: 'MyFakt compare seulement les contrats en euros. Ta facture est enregistrée.', step: null, button: null,
      ),
    'category' => (
        title: 'Je ne compare pas encore ça', body: 'MyFakt compare forfait mobile, box, énergie, assurances, banque et eau. Si ta facture en fait partie, corrige son type.',
        step: NextStep.correct, button: 'Corriger le type',
      ),
    'dual' => (
        title: 'Électricité et gaz ensemble', body: 'Une seule facture pour les deux : je ne peux pas séparer les prix. Compare-les un par un, ça prend une minute.',
        step: NextStep.search, button: null,
      ),
    'schedule' => (
        title: 'C’est un échéancier, pas une facture',
        body: 'Il liste tes mensualités, pas ta consommation. Prends ta dernière facture en photo${b.canAddPage ? ', c’est le même scan' : ''}.',
        step: b.canAddPage ? NextStep.addPage : NextStep.rescan, button: b.canAddPage ? 'Ajouter ma facture' : 'Scanner ma facture',
      ),
    'small_bill' => (
        title: 'Cette facture ne suffit pas',
        body: 'Elle compte ${formatNumber(b.kwh ?? 0)}\u00a0kWh sur les ${formatNumber(toDouble(v!.known['annual_kwh']) ?? 0)} de ton année : mon calcul serait faux. '
            'Prends une facture d’hiver, ou celle qui fait le bilan de l’année. Si un de ces chiffres est faux, corrige-le.',
        step: NextStep.rescan, button: 'Scanner une autre facture',
      ),
    'no_offer' => (
        title: 'Pas d’offre à comparer aujourd’hui', body: '${paid}Je n’ai pas d’offre équivalente dans mes derniers relevés. Ta facture est gardée, relance dans quelques jours.',
        step: NextStep.retry, button: 'Relancer la comparaison',
      ),
    _ => (
        title: 'Comparaison à relancer', body: 'Ta facture est enregistrée. Pas besoin de la scanner à nouveau.',
        step: NextStep.retry, button: 'Relancer la comparaison',
      ),
  };
}

/// Position de la facture entre le moins cher (0) et le plus cher (1), ou autour d'une moyenne (0,5).
typedef PriceScale = ({double at, String you, (String, String) left, (String, String) right, String? mid});

PriceScale? priceScale(Bill b, Verdict v) {
  String show(double yearly) => b.perMonth ? _price(yearly / 12) : _money(yearly);
  final you = 'Toi · ${show(v.current)}';
  if (v.average > 0) {
    // De 40 % sous la moyenne à 40 % au-dessus.
    final at = .5 + (v.current / v.average - 1) / .8;
    final unit = b.perMonth ? 12 : 1;
    return (at: at.clamp(0, 1).toDouble(), you: you, left: ('Moins cher', ''), right: ('Plus cher', ''),
      mid: 'Moyenne · ${_against(v.current / unit, v.average / unit)}');
  }
  if (v.count < 2 || v.highest <= v.lowest) return null;
  final at = (v.current - v.lowest) / (max(v.highest, v.current) - v.lowest);
  return (
    at: at.clamp(0, 1).toDouble(), you: you,
    left: (v.best == null ? 'Le moins cher ailleurs' : 'Le moins cher', b.perMonth ? show(v.lowest) : _against(v.current, v.lowest)),
    right: (v.current > v.highest ? 'Le plus cher ailleurs' : 'Le plus cher', show(v.highest)),
    mid: null,
  );
}

/// À savoir avant d'agir : engagement, remise qui s'arrête, box peut-être indisponible.
List<String> warningLines(Bill b, Verdict v) {
  final later = toDouble(v.known['price_later']);
  return [
    if (v.engagedUntil != null && v.status == VerdictStatus.overpaying)
      'Tu es engagé jusqu’au ${frDate(v.engagedUntil)}. Change à cette date, ou demande d’abord les frais de départ.',
    if (v.notes.contains('temporary_discount'))
      'Ta remise est temporaire${later == null ? '' : ' : sans elle, tu paierais ${_price(later)} par mois'}.',
    if (v.notes.contains('check_fibre')) 'Je ne connais pas ta connexion : vérifie d’abord que cette box est disponible chez toi.',
  ];
}

/// Ce que le calcul a supposé, faute de l'avoir lu.
List<String> assumptionLines(Bill b, Verdict v) {
  final covered = coveredText(b), typed = toDouble(b.facts['annual_kwh']), touched = toDouble(b.facts['gas_use']);
  return [
    if (v.notes.contains('estimated_power')) 'Puissance inconnue : calcul fait avec 6\u00a0kVA, la plus courante.',
    if (v.notes.contains('estimated_option')) 'Option inconnue : calcul fait au tarif Base.',
    if (v.notes.contains('estimated_split')) 'Répartition entre heures pleines et creuses estimée.',
    if (v.notes.contains('estimated_use') && touched != null) 'Année estimée avec ${formatNumber(touched)}\u00a0kWh, d’après ton usage.'
    else if (v.notes.contains('estimated_year') && typed != null) 'Année estimée avec ${formatNumber(typed)}\u00a0kWh, la consommation que tu as donnée.'
    else if (v.notes.contains('estimated_year')) 'Année estimée${covered == null ? '' : ' à partir de $covered de facture'}.',
  ];
}

// ───────────── « Ce que j'ai lu » et « Ce qui change » ─────────────

enum FactTone { normal, good, missing, read }

enum FactIcon { price, plan, data, network, tech, tv, speed, commitment, energy, power, option, period, persons, water }

class FactRow {
  const FactRow(this.icon, this.label, this.value, {this.tone = FactTone.normal, this.source});

  final FactIcon icon;
  final String label, value;
  final FactTone tone;

  /// « Voir p. 2 » ou « À vérifier p. 2 » quand la valeur vient d'une page précise.
  final String? source;
}

const missingValue = 'à préciser';

/// « Ce que j'ai lu » : les valeurs qui comptent pour cette facture, celles qui manquent en évidence.
/// Facture non comparable : seulement ce qui a été lu, rien n'est réclamé.
List<FactRow> readRows(Bill b, Verdict? v) {
  final rows = _readRows(b, v);
  return v?.status == VerdictStatus.blocked ? rows.where((r) => r.tone != FactTone.missing).toList() : rows;
}

/// « Ce que je lis », pendant l'analyse : une coche par valeur trouvée, et ce qui n'est pas sur les pages.
List<FactRow> readingRows(Bill b, {required int pages}) {
  final provider = (b.provider ?? '').trim();
  return [
    FactRow(FactIcon.plan, 'Fournisseur', provider, tone: provider.isEmpty ? FactTone.missing : FactTone.normal),
    ..._readRows(b, null, reading: true),
  ].map((r) => r.tone == FactTone.missing
      ? FactRow(r.icon, r.label, pages > 1 ? 'pas sur ces pages' : 'pas sur cette page', tone: FactTone.missing)
      : FactRow(r.icon, r.label, r.value, tone: FactTone.read)).toList();
}

List<FactRow> _readRows(Bill b, Verdict? v, {bool reading = false}) {
  // Le serveur dit ce qu'il a retenu. Sans son avis, on montre la lecture brute.
  final trusted = v != null && v.status != VerdictStatus.blocked;
  Object? fact(String key, Object? read) => v?.known[key] ?? (trusted ? null : read);
  FactRow row(FactIcon icon, String label, String? value, String key) => FactRow(icon, label, value ?? missingValue,
      tone: value == null ? FactTone.missing : FactTone.normal, source: value == null ? null : b.scan?.source(key));

  final price = toDouble(fact('price', b.monthly));
  final end = b.engagementEnd, future = end != null && end.compareTo(DateTime.now().toIso8601String().substring(0, 10)) >= 0;
  final assumed = {for (final n in ['power', 'option']) n: v?.notes.contains('estimated_$n') == true ? ', supposée' : ''};
  final monthly = row(FactIcon.price, 'Prix par mois', price == null ? null : _amount(b, price), 'subscription_monthly');
  final total = row(FactIcon.price, b.category == 'banque' ? 'Total des frais' : 'Total TTC', b.total == null ? null : _amount(b, b.total!), 'amount_ttc');
  final credit = [
    if ((b.creditDue ?? 0) > 0) row(FactIcon.price, 'Crédit en ta faveur', _amount(b, b.creditDue!), 'credit_due'),
  ];
  final energy = row(FactIcon.energy, 'Consommation', b.kwh == null ? null : '${formatNumber(b.kwh!)}\u00a0kWh', 'energy_kwh');
  final period = row(FactIcon.period, 'Période', coveredText(b), 'period');
  final plan = (b.planName ?? '').trim();
  final offer = [if (plan.isNotEmpty) row(FactIcon.plan, 'Offre', plan, 'plan_name')];
  final commitment = [if (future) row(FactIcon.commitment, 'Engagement', 'jusqu’au ${frDate(end)}', 'engagement_end_date')];

  switch (b.category) {
    case 'telecom_mobile':
      final data = fact('data', b.dataUnlimited ? 'unlimited' : b.dataGo);
      return [
        monthly, ...offer,
        if (v != null || data != null)
          row(FactIcon.data, 'Données', data == null ? null : data == 'unlimited' ? 'illimitées' : '${formatNumber(toDouble(data)!)}\u00a0Go', 'data_go'),
        ...commitment,
      ];
    case 'telecom_internet':
      final tech = _techs[fact('tech', null)], tv = fact('tv', null);
      final unsure = b.facts['box_tech'] == 'unknown' && tech == null;
      return [
        monthly, ...offer,
        if (v != null) row(FactIcon.tech, 'Technologie', tech ?? (unsure ? 'inconnue' : null), 'technology'),
        if (v != null) row(FactIcon.tv, 'TV', tv == null ? null : tv == true ? 'comprise' : 'non comprise', 'tv_included'),
        ...commitment,
      ];
    case 'electricite' || 'gaz':
      final kva = toDouble(fact('kva', b.powerKva)), option = fact('option', b.tariffOption);
      final annual = toDouble(b.facts['annual_kwh']) ?? b.annualKwh ?? toDouble(b.facts['gas_use']);
      return [
        total, ...credit, energy,
        if (option == 'heures_creuses' && (b.offpeakKwh ?? 0) > 0)
          row(FactIcon.energy, 'En heures creuses', '${formatNumber(b.offpeakKwh!)}\u00a0kWh', 'energy_hc_kwh'),
        period,
        if (annual != null) row(FactIcon.energy, 'Sur un an', '${formatNumber(annual)}\u00a0kWh', 'annual_kwh'),
        if (b.category == 'electricite') ...[
          if (v != null || reading || kva != null) row(FactIcon.power, 'Puissance', kva == null ? null : '${formatNumber(kva)}\u00a0kVA${assumed['power']}', 'power_kva'),
          if (v != null || reading || option != null)
            row(FactIcon.option, 'Option', option == null ? null : '${option == 'base' ? 'Base' : option == 'autre' ? 'Autre' : 'Heures creuses'}${assumed['option']}', 'option_type'),
        ],
      ];
    case 'assurance_auto' || 'assurance_habitation' || 'assurance_sante':
      final persons = toDouble(fact('persons', b.persons));
      return [
        monthly,
        if (b.category == 'assurance_sante') row(FactIcon.persons, 'Personnes couvertes', persons == null ? null : formatNumber(persons), 'insured_persons'),
        row(FactIcon.commitment, 'Échéance', frDate(end), 'engagement_end_date'),
      ];
    case 'eau':
      return [total, ...credit, row(FactIcon.water, 'Volume', b.waterM3 == null ? null : '${formatNumber(b.waterM3!)}\u00a0m³', 'water_m3'), period];
    case 'banque':
      return [total, period];
    default:
      return [total, ...credit, if (b.kwh != null) energy, if (coveredText(b) != null) period];
  }
}

String _speed(double mbps, {bool unit = true}) =>
    mbps >= 1000 ? '${formatNumber(mbps / 1000)}${unit ? '\u00a0Gb/s' : ''}' : '${formatNumber(mbps)}${unit ? '\u00a0Mb/s' : ''}';

/// « Ce qui change » avec la meilleure offre. Vide si l'offre ne diffère que par son prix.
List<FactRow> changeRows(Bill b, Verdict v) {
  final o = v.best;
  if (o == null) return const [];
  const good = FactTone.good;
  final d = o.detail, commitment = toDouble(d['commitment_months']), promo = toDouble(d['promo_months']);
  final after = toDouble(d['price_after_promo']), fee = toDouble(d['setup_fee']) ?? 0;
  final contract = [
    if (commitment != null) FactRow(FactIcon.commitment, 'Engagement', commitment == 0 ? 'sans' : '${commitment.round()}\u00a0mois', tone: commitment == 0 ? good : FactTone.normal),
    if (promo != null && after != null) FactRow(FactIcon.price, 'Après ${promo.round()} mois', '${_price(after)} par mois'),
    if (fee > 0) FactRow(FactIcon.price, 'Mise en service', _money(fee, decimals: 2)),
  ];
  if (b.category == 'telecom_mobile') {
    final mine = v.known['data'], data = toDouble(d['data_go']);
    final same = data == null ? mine == 'unlimited' : mine is num && data == mine;
    final text = data == null ? 'illimitées' : '${formatNumber(data)}\u00a0Go';
    return [
      FactRow(FactIcon.data, 'Données', tone: good,
          same ? '$text, comme avant' : '$text au lieu de ${mine is num ? '${formatNumber(mine.toDouble())}${data == null ? '\u00a0Go' : ''}' : 'l’illimité'}'),
      if (d['network'] is String) FactRow(FactIcon.network, 'Réseau', d['network']! as String),
      ...contract,
    ];
  }
  if (b.category == 'telecom_internet') {
    final speed = toDouble(d['speed_mbps']), mine = toDouble(v.known['speed_mbps']);
    final sameUnit = speed != null && mine != null && (speed >= 1000) == (mine >= 1000);
    return [
      if (d['tv'] == true) FactRow(FactIcon.tv, 'TV', v.known['tv'] == true ? 'comprise, comme avant' : 'comprise, en plus', tone: good),
      if (speed != null)
        FactRow(FactIcon.speed, 'Débit', mine == null ? _speed(speed) : speed == mine ? '${_speed(speed)}, comme avant'
            : '${_speed(speed)} au lieu de ${_speed(mine, unit: !sameUnit)}', tone: mine != null && speed >= mine ? good : FactTone.normal),
      ...contract,
    ];
  }
  final plan = _planName(_plan(o) ?? '');
  final type = d['price_type'];
  return [
    if (plan.isNotEmpty && _supplier(b, o) == o.name) FactRow(FactIcon.plan, 'Offre', plan),
    if (type is String) FactRow(FactIcon.price, 'Prix du kWh', type),
  ];
}
