import 'dart:async';

import 'package:fakt/models.dart';
import 'package:fakt/services/bill_service.dart';
import 'package:fakt/services/import_queue.dart';
import 'package:flutter_test/flutter_test.dart';

ImportResult result(
  String id, {
  double saving = 0,
  String? warning,
  String? contract,
  String date = '2026-03-01',
  String currency = 'EUR',
}) =>
    (
      billId: id,
      bill: Bill(
        id: id,
        provider: 'Opérateur ${contract ?? id}',
        category: 'telecom_mobile',
        contractKey: contract ?? id,
        issueDate: date,
        total: 30,
        monthly: 30,
        currency: currency,
      ),
      saving: saving,
      warning: warning,
    );

void main() {
  test('les pages couvrent tout le PDF une seule fois, même si les débuts sont cochés dans le désordre', () {
    expect(invoiceRanges(7, {6, 3, 7}), [
      (first: 1, last: 2),
      (first: 3, last: 5),
      (first: 6, last: 6),
      (first: 7, last: 7),
    ]);
    expect(invoiceRanges(5, {}), [(first: 1, last: 5)]);
    expect(() => invoiceRanges(5, {6}), throwsArgumentError);
    expect(() => invoiceRanges(5, {1}), throwsArgumentError);
  });

  test('traitement séquentiel sans réentrance et sans envoi des fichiers décochés', () async {
    final queue = ImportQueue(['a', 'b', 'c']);
    queue.entries[1].selected = false;
    final seen = <String>[];
    final gate = Completer<void>();
    final first = Completer<void>();
    Future<void> start() => queue.run(
      changed: () {},
      remaining: () async => 3,
      analyze: (name) async {
        seen.add(name);
        if (name == 'a') {
          first.complete();
          await gate.future;
        }
        return result(name);
      },
    );
    final pending = start();
    await first.future;
    await start();
    expect(seen, ['a']);
    gate.complete();
    await pending;
    expect(seen, ['a', 'c']);
    expect(queue.entries[1].result, isNull);
    expect(queue.running, isFalse);
  });

  test('un échec isolé n’empêche pas la suite et se relance indépendamment', () async {
    final queue = ImportQueue(['a', 'b', 'c']);
    final seen = <String>[];
    Future<void> start() => queue.run(
      changed: () {},
      remaining: () async => 3,
      analyze: (name) async {
        seen.add(name);
        if (seen.length == 2) throw const UserFacingError('Document inaccessible');
        return result(name);
      },
    );
    await start();
    expect(queue.entries[1].error, 'Document inaccessible');
    expect(queue.entries[2].result?.billId, 'c');
    expect(queue.selected, 0);
    queue.entries[1].selected = true;
    await start();
    expect(seen, ['a', 'b', 'c', 'b']);
    expect(queue.entries[1].error, isNull);
    expect(queue.entries[1].result?.billId, 'b');
  });

  test('arrêt avant l’envoi si le solde change ou si le compteur est indisponible', () async {
    final queue = ImportQueue(['a', 'b']);
    final seen = <String>[];
    Future<ImportResult> analyze(String name) async {
      seen.add(name);
      return result(name);
    }
    await queue.run(remaining: () async => 1 - seen.length, analyze: analyze, changed: () {});
    expect(seen, ['a']);
    expect(queue.selected, 1);
    expect(queue.interruption, isNotNull);
    await queue.run(remaining: () async => throw StateError('offline'), analyze: analyze, changed: () {});
    expect(seen, ['a']);
    expect(queue.selected, 1);
  });

  test('un refus serveur de quota interrompt le lot sans perdre les fichiers restants', () async {
    final queue = ImportQueue(['a', 'b']);
    final seen = <String>[];
    await queue.run(
      remaining: () async => 2,
      changed: () {},
      analyze: (name) async {
        seen.add(name);
        throw const UserFacingError('Plafond atteint', kind: ProblemKind.quota);
      },
    );
    expect(seen, ['a']);
    expect(queue.interruption, 'Plafond atteint');
    expect(queue.selected, 2);
    expect(queue.current, isNull);
  });

  test('l’arrêt conserve le résultat en cours et laisse la suite en attente', () async {
    final queue = ImportQueue(['a', 'b']);
    await queue.run(
      remaining: () async => 2,
      changed: () {},
      analyze: (name) async {
        queue.stop();
        return result(name);
      },
    );
    expect(queue.entries.first.result?.billId, 'a');
    expect(queue.entries.last.result, isNull);
    expect(queue.selected, 1);
  });

  test('une seule priorité sans additionner les gains, les doublons ou les lectures partielles', () async {
    final queue = ImportQueue([
      result('a', saving: 40),
      result('a', saving: 90),
      result('b', saving: 60),
      result('c', saving: 80, warning: 'Lecture partielle'),
    ]);
    await queue.run(remaining: () async => 10, changed: () {}, analyze: (source) async => source);
    expect(queue.entries[1].duplicate, isTrue);
    expect(queue.priority?.result?.billId, 'b');
    expect(queue.priority?.result?.saving, 60);
  });

  test('un mois ancien ne redevient pas prioritaire si le plus récent ne rapporte rien', () async {
    final old = result('mars', contract: 'mobile', date: '2026-03-01', saving: 180);
    final recent = result('avril', contract: 'mobile', date: '2026-04-01');
    final other = result('autre', saving: 25);
    for (final sources in [[old, recent, other], [recent, other, old]]) {
      final queue = ImportQueue(sources);
      await queue.run(remaining: () async => 5, changed: () {}, analyze: (source) async => source);
      expect(queue.priority?.result?.billId, 'autre');
      queue.updateResult(result('avril', contract: 'mobile', date: '2026-04-01', saving: 45));
      expect(queue.priority?.result?.billId, 'avril');
      expect(queue.priority?.result?.saving, 45);
    }
  });

  test('une correction actualise le lot et les doublons, sans comparer des devises différentes', () async {
    final queue = ImportQueue([
      result('a', saving: 100),
      result('a', saving: 100),
      result('b', saving: 50),
      result('c', saving: 500, currency: 'CHF'),
    ]);
    await queue.run(remaining: () async => 5, changed: () {}, analyze: (source) async => source);
    expect(queue.priority?.result?.billId, 'a');
    queue.updateResult(result('a'));
    expect(queue.entries[1].duplicate, isTrue);
    expect(queue.entries[1].result?.saving, 0);
    expect(queue.priority?.result?.billId, 'b');
    queue.updateResult(result('b', warning: 'Lecture partielle'));
    expect(queue.priority, isNull);
  });
}
