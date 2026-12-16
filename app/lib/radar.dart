import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'models.dart';

String normalizeQuestion(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[ïî]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll(RegExp('[^a-z0-9]+'), ' ')
    .trim();

DateTime? _date(String? s) {
  if (s == null || s.length != 10) return null;
  final d = DateTime.tryParse(s);
  return d != null && d.toIso8601String().startsWith(s) ? d : null;
}

DateTime? invoiceDate(Bill b) => _date(b.issueDate) ?? _date(b.periodEnd);
DateTime _rank(Bill b) => invoiceDate(b) ?? b.createdAt ?? DateTime(1970);
int? _monthly(Bill b) {
  final m = b.monthly;
  return b.currency == 'EUR' && m != null && m.isFinite && m >= 0 ? (m * 100).round() : null;
}

String _groupId(Bill b) {
  final provider = normalizeQuestion(b.provider ?? '');
  final fields = [
    b.category,
    provider,
    b.currency,
    provider.isEmpty
        ? 'id:${b.id}'
        : b.contractKey != null
        ? 'ref:${b.contractKey}'
        : 'plan:${normalizeQuestion(b.planName ?? '')}',
  ];
  return sha256.convert(utf8.encode(jsonEncode(fields))).toString();
}

class Contract {
  late final String groupId = _groupId(bill);
  Contract(this.history);
  final List<Bill> history;
  Bill get bill => history.first;
  int? get cents => _monthly(bill);
  bool get inferred => bill.contractKey == null;
  Bill? get previous {
    final date = invoiceDate(bill);
    if (date == null || (bill.provider ?? '').trim().isEmpty) return null;
    for (final b in history.skip(1)) {
      final prior = invoiceDate(b);
      if (prior != null && prior.isBefore(date)) return b;
    }
    return null;
  }

  int? get change {
    final old = previous;
    if (old == null || cents == null || _monthly(old) == null) return null;
    return cents! - _monthly(old)!;
  }

  String get label => [bill.title, if ((bill.planName ?? '').trim().isNotEmpty) bill.planName!].join(' · ');
}

class ContractEvent {
  const ContractEvent(this.bill, this.day, this.commitment);
  final Bill bill;
  final DateTime day;
  final bool commitment;
  String get label => commitment ? 'Fin d’engagement' : 'Échéance de facture';
  String get date => frDate(day.toIso8601String())!;
}

class Radar {
  Radar(List<Bill> bills, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final groups = <String, List<Bill>>{};
    for (final b in bills) {
      final key = _groupId(b);
      groups.putIfAbsent(key, () => []).add(b);
    }
    for (final list in groups.values) {
      list.sort((a, b) => _rank(b).compareTo(_rank(a)));
      final item = Contract(List.unmodifiable(list));
      contracts.add(item);
      final end = _date(item.bill.engagementEnd);
      if (end != null && !end.isBefore(start)) events.add(ContractEvent(item.bill, end, true));
      final seen = <DateTime>{};
      for (final b in list) {
        final due = _date(b.dueDate);
        if (due != null && !due.isBefore(start) && seen.add(due)) events.add(ContractEvent(b, due, false));
      }
    }
    contracts.sort((a, b) => (b.cents ?? -1).compareTo(a.cents ?? -1));
    events.sort((a, b) => a.day.compareTo(b.day));
  }
  Radar._filtered();

  Radar excluding(Set<String> ids) {
    if (ids.isEmpty) return this;
    final result = Radar._filtered();
    final active = <Bill>{};
    for (final c in contracts) {
      if (ids.contains(c.groupId)) continue;
      result.contracts.add(c);
      active.addAll(c.history);
    }
    result.events.addAll(events.where((e) => active.contains(e.bill)));
    return result;
  }

  final contracts = <Contract>[];
  final events = <ContractEvent>[];
  int get priced => contracts.where((c) => c.cents != null).length;
  int get monthly => contracts.fold(0, (s, c) => s + (c.cents ?? 0));
  int get increases => contracts.where((c) => (c.change ?? 0) > 0).length;
  static const caveat =
      'Dernier abonnement mensuel lu par groupe, hors consommation et avant remises éventuelles. Archive les contrats terminés pour les exclure du calcul.';
}
