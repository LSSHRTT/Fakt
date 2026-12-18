/// Modèles et formatage, sans dépendance Flutter (testables en pur Dart).
library;

import 'dart:convert';
import 'package:crypto/crypto.dart' show sha256;

// Only a comparison key lives in memory, never the clear contract number.
String? _contractKey(Object? raw) {
  if (raw is! Map || raw['customer'] is! Map) return null;
  final value = raw['customer']['contract_number'];
  if (value is! String || value.trim().isEmpty || value.contains('*')) return null;
  return sha256.convert(utf8.encode(value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ''))).toString();
}

double? toDouble(Object? v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

const categoryLabels = <String, String>{
  'electricite': 'Électricité',
  'gaz': 'Gaz',
  'energie_duale': 'Électricité + gaz',
  'telecom_mobile': 'Forfait mobile',
  'telecom_internet': 'Box internet',
  'assurance_auto': 'Assurance auto',
  'assurance_habitation': 'Assurance habitation',
  'assurance_sante': 'Mutuelle santé',
  'banque': 'Banque',
  'eau': 'Eau',
  'autre': 'Autre',
};

String categoryLabel(String? category) => categoryLabels[category] ?? 'Facture';

/// 1234.5 → « 1 234,50 € » ; avec [decimals] = 0 → « 1 235 € ».
String euros(double value, {int decimals = 2}) {
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    final fromEnd = intPart.length - i;
    buf.write(intPart[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(' ');
  }
  final dec = parts.length > 1 ? ',${parts[1]}' : '';
  return '${negative ? '-' : ''}$buf$dec €';
}

/// « 2026-03-14 » → « 14/03/2026 ».
String? frDate(String? iso) {
  if (iso == null || iso.length < 10) return null;
  final d = DateTime.tryParse(iso);
  if (d == null) return null;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}

/// Les pages transmises et les groupes qui ont fourni des valeurs.
/// Un groupe ne localise pas un chiffre sur une page précise.
class ScanCoverage {
  const ScanCoverage._(this.pageCount, this.pageNumbers, this._sources, this._conflicts);

  final int pageCount;
  final List<int> pageNumbers;
  final Map<String, List<int>> _sources;
  final Set<String> _conflicts;

  static ScanCoverage? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final count = raw['page_count'];
    if (count is! int || count < 1) return null;
    List<int>? pages(Object? value) {
      if (value is! List || value.isEmpty) return null;
      final result = <int>[];
      for (final n in value) {
        if (n is! int || n < 1 || n > count || (result.isNotEmpty && n <= result.last)) return null;
        result.add(n);
      }
      return List<int>.unmodifiable(result);
    }

    final numbers = pages(raw['page_numbers']);
    if (numbers == null) return null;
    final sources = <String, List<int>>{};
    final fields = raw['sources'];
    if (fields is Map) {
      for (final key in fields.keys.whereType<String>()) {
        final group = pages(fields[key]);
        if (group != null && group.every(numbers.contains)) sources[key] = group;
      }
    }
    final conflicts = raw['conflicts'];
    return ScanCoverage._(count, numbers, sources,
        conflicts is List ? conflicts.whereType<String>().toSet() : <String>{});
  }

  static String _ranges(List<int> pages) {
    final parts = <String>[];
    for (var i = 0; i < pages.length; i++) {
      final first = pages[i];
      while (i + 1 < pages.length && pages[i + 1] == pages[i] + 1) {
        i++;
      }
      parts.add(first == pages[i] ? '$first' : '$first–${pages[i]}');
    }
    return 'p. ${parts.join(', ')}';
  }

  String get summary {
    if (pageCount == 1) return 'PDF · 1 page transmise';
    final n = pageNumbers.length;
    final sent = n == 1 ? '1 page transmise' : '$n pages transmises';
    final selection = n == pageCount ? '' : ' · ${_ranges(pageNumbers)}';
    return 'PDF · $sent sur $pageCount$selection';
  }

  String? source(String key) {
    final keys = key == 'period' ? ['period_start', 'period_end'] : [key];
    final pages = <int>{for (final k in keys) ...?_sources[k]}.toList()..sort();
    final conflict = keys.any(_conflicts.contains);
    if (pages.isEmpty || pages.length == pageNumbers.length) return conflict ? 'À vérifier' : null;
    return '${conflict ? 'À vérifier' : 'Voir'} ${_ranges(pages)}';
  }

  bool get hasConflict => _conflicts.isNotEmpty;

  String? get conflictHint {
    if (!hasConflict) return null;
    if (_conflicts.contains('amount_ttc')) {
      return 'Les totaux TTC diffèrent selon les pages. Vérifie le total de la période, hors solde précédent et remboursements.';
    }
    if (_conflicts.any((key) => key.startsWith('energy_'))) {
      return 'Les consommations diffèrent selon les pages. Vérifie les kWh facturés pour la même période.';
    }
    if (_conflicts.contains('subscription_monthly')) {
      return 'Plusieurs prix mensuels apparaissent. Vérifie le tarif du forfait après remise, hors frais ponctuels.';
    }
    if (_conflicts.contains('period_start') || _conflicts.contains('period_end')) {
      return 'Les dates de facturation diffèrent. Repère la période du total TTC et sélectionne le détail correspondant.';
    }
    if (_conflicts.contains('data_go')) {
      return 'Les volumes de données diffèrent. Vérifie les Go inclus dans le forfait et les Go utilisés.';
    }
    if (_conflicts.contains('credit_due')) {
      return 'Les crédits indiqués diffèrent. Vérifie le remboursement prévu sur le récapitulatif.';
    }
    return 'Les pages se contredisent. Vérifie que ta sélection correspond à une seule facture et à la même période.';
  }
}

class Bill {
  const Bill({
    required this.id,
    required this.category,
    this.provider,
    this.total,
    this.monthly,
    this.planName,
    this.issueDate,
    this.dueDate,
    this.engagementEnd,
    this.contractKey,
    this.currency = 'EUR',
    this.kwh,
    this.peakKwh,
    this.offpeakKwh,
    this.powerKva,
    this.creditDue,
    this.partial = false,
    this.scan,
    this.tariffOption,
    this.unitPrice,
    this.periodStart,
    this.periodEnd,
    this.createdAt,
  });

  final String id;
  final String category;
  final String? provider;
  final double? total;
  final double? monthly;
  final String? planName;
  final String? issueDate;
  final String? dueDate;
  final String? engagementEnd;
  final String? contractKey;
  final String currency;
  final double? kwh;
  final double? peakKwh;
  final double? offpeakKwh;
  final double? powerKva;
  final double? creditDue;
  final bool partial;
  final ScanCoverage? scan;
  final String? tariffOption;
  final double? unitPrice;
  final String? periodStart;
  final String? periodEnd;
  final DateTime? createdAt;

  factory Bill.fromRow(Map<String, dynamic> r) {
    final raw = r['raw_extraction'];
    final contract = raw is Map ? raw['contract'] : null;
    final option = r['option_type'] ?? (contract is Map ? contract['option_type'] : null);
    double? field(String section, String key) {
      final values = raw is Map ? raw[section] : null;
      final n = values is Map ? toDouble(values[key]) : null;
      return n != null && n.isFinite && n >= 0 ? n : null;
    }
    return Bill(
      id: r['id'] as String,
      category: (r['category'] as String?) ?? 'autre',
      provider: r['provider_raw_name'] as String?,
      total: toDouble(r['total_amount_incl_tax']),
      monthly: toDouble(r['subscription_monthly']),
      planName: r['plan_name'] as String?,
      issueDate: r['issue_date'] as String?,
      dueDate: r['due_date'] as String?,
      engagementEnd: r['engagement_end_date'] as String?,
      currency: (r['currency'] as String? ?? 'EUR').toUpperCase(),
      contractKey: _contractKey(r['raw_extraction']),
      kwh: toDouble(r['energy_kwh']),
      peakKwh: field('consumption', 'energy_hp_kwh'),
      offpeakKwh: field('consumption', 'energy_hc_kwh'),
      powerKva: field('contract', 'power_kva'),
      creditDue: field('amounts', 'credit_due'),
      partial: raw is Map && raw['partial'] == true,
      scan: raw is Map ? ScanCoverage.fromJson(raw['scan']) : null,
      tariffOption: option is String ? option : null,
      unitPrice: toDouble(r['unit_price_kwh']),
      periodStart: r['period_start'] as String?,
      periodEnd: r['period_end'] as String?,
      createdAt: DateTime.tryParse((r['created_at'] as String?) ?? ''),
    );
  }

  String get title => (provider != null && provider!.trim().isNotEmpty) ? provider! : categoryLabel(category);

  String? get tariffLabel => switch (tariffOption) {
    'base' => 'Base',
    'heures_creuses' => 'Heures pleines / creuses',
    _ => null,
  };

  String? get period {
    final a = frDate(periodStart), b = frDate(periodEnd);
    if (a != null && b != null) return 'du $a au $b';
    return frDate(issueDate) != null ? 'émise le ${frDate(issueDate)}' : null;
  }
}

class Offer {
  const Offer({
    required this.name,
    this.url,
    this.label,
    this.monthlyPrice,
    this.annualPrice,
    this.checkedAt,
    this.highlight = false,
    this.partner = false,
  });

  final String name;
  final String? url;
  final String? label;
  final double? monthlyPrice;
  final double? annualPrice;
  final String? checkedAt;
  final bool highlight;

  /// Lien partenaire (affiliation) : à signaler à l'utilisateur.
  final bool partner;

  factory Offer.fromJson(Map<String, dynamic> j) => Offer(
    name: (j['name'] as String?) ?? 'Offre',
    url: j['url'] as String?,
    label: j['label'] as String?,
    monthlyPrice: toDouble(j['monthly_price']),
    annualPrice: toDouble(j['annual_price']),
    checkedAt: j['checked_at'] as String?,
    highlight: j['highlight'] == true,
    partner: j['partner'] == true,
  );
}

/// Réponse de l'Edge Function `compare-bill`.
class Comparison {
  const Comparison({
    required this.available,
    this.reason,
    this.annualUser,
    this.marketAvgAnnual,
    this.savingsVsAvg,
    this.savingsVsBest,
    this.wellPositioned = false,
    this.offers = const [],
    this.needsDataVolume = false,
    this.dataGo,
    this.dataUnlimited = false,
    this.needsPersons = false,
    this.persons,
  });

  final bool available;
  final String? reason;
  final double? annualUser;
  final double? marketAvgAnnual;
  final double? savingsVsAvg;
  final double? savingsVsBest;
  final bool wellPositioned;
  final List<Offer> offers;

  /// Forfait mobile dont on ne connaît pas le volume de data : l'app le demande.
  final bool needsDataVolume;

  /// Volume retenu pour la comparaison (null si inconnu ou illimité).
  final double? dataGo;
  final bool dataUnlimited;

  /// Mutuelle dont on ne connaît pas le nombre de personnes couvertes : l'app le demande.
  final bool needsPersons;
  final int? persons;

  static const unavailable = Comparison(available: false);

  factory Comparison.fromJson(Map<String, dynamic> j) {
    final raw = j['best_offers'] ?? j['suggested_providers'];
    // Un ancien serveur pouvait renvoyer un partenaire et une moyenne sans lien.
    final offers = j['recommendation_version'] == 1 && raw is List && raw.length == 1
        ? raw.whereType<Map>().map((m) => Offer.fromJson(Map<String, dynamic>.from(m))).toList()
        : <Offer>[];
    return Comparison(
      available: j['comparison_available'] == true,
      reason: j['reason'] as String?,
      annualUser: toDouble(j['annual_cost_user']),
      marketAvgAnnual: toDouble(j['market_avg_annual']),
      savingsVsAvg: toDouble(j['savings_vs_avg']),
      savingsVsBest: toDouble(j['savings_vs_best']),
      wellPositioned: j['is_well_positioned'] == true,
      offers: offers,
      needsDataVolume: j['needs_data_volume'] == true,
      dataGo: j['data_volume'] is num ? toDouble(j['data_volume']) : null,
      dataUnlimited: j['data_volume'] == 'unlimited',
      needsPersons: j['needs_persons'] == true,
      persons: (j['persons'] as num?)?.toInt(),
    );
  }

  /// La seule économie affichable est la différence avec l’offre retenue.
  double get bestSavings {
    if (!available || wellPositioned || needsDataVolume || needsPersons ||
        offers.length != 1 || reason != 'cheaper_offer') {
      return 0;
    }
    final offer = offers.single;
    final uri = Uri.tryParse(offer.url ?? '');
    final before = annualUser, after = offer.annualPrice;
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty ||
        offer.name.trim().isEmpty || frDate(offer.checkedAt) == null ||
        before == null || !before.isFinite || after == null || !after.isFinite || after <= 0) {
      return 0;
    }
    final gain = ((before - after) * 100).round() / 100;
    return gain >= 1 ? gain : 0;
  }

  bool get hasSavings => bestSavings > 0;
}
