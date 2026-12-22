import 'package:fakt/confirmed_savings.dart';
import 'package:fakt/models.dart';
import 'package:fakt/radar.dart';
import 'package:fakt/radar_archive.dart';
import 'package:fakt/screens/home_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Store implements ArchiveStore {
  final groups = <String, Set<String>>{};
  bool offline = false;
  bool restoreDuringLink = false;
  int writes = 0;

  @override
  Future<Map<String, Set<String>>> read() async {
    if (offline) throw StateError('RPC absente');
    return groups.map((id, bills) => MapEntry(id, {...bills}));
  }

  @override
  Future<bool> save(String group, Set<String> bills, {required bool archived, bool onlyIfArchived = false}) async {
    if (offline) throw StateError('Hors connexion');
    writes++;
    if (onlyIfArchived && restoreDuringLink) groups.remove(group);
    if (onlyIfArchived && !groups.containsKey(group)) return false;
    if (archived) {
      groups.putIfAbsent(group, () => <String>{}).addAll(bills);
    } else {
      groups.remove(group);
    }
    return true;
  }
}

void main() {
  final before = Bill(
    id: 'a', category: 'telecom_mobile', provider: 'A', monthly: 24.99, createdAt: DateTime(2026, 8),
  );
  final second = Bill(
    id: 'b', category: 'telecom_mobile', provider: 'A', monthly: 24.99, createdAt: DateTime(2026, 9),
  );
  final after = Bill(
    id: 'c', category: 'telecom_mobile', provider: 'B', monthly: 17.49, createdAt: DateTime(2026, 10),
  );
  final all = [before, second, after];
  final id = Radar([before]).contracts.single.groupId;
  late _Store server;

  Future<RadarArchive> open({List<Bill>? rows}) => RadarArchive.load(
        'alice',
        contracts: Radar(rows ?? all).contracts,
        remote: server,
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = _Store();
  });

  test('Le format local migre une seule fois et respecte une restauration distante', () async {
    SharedPreferences.setMockInitialValues({'radar.archived.v1.alice': [id]});
    expect((await open()).value, {id});
    expect(server.groups[id], {'a', 'b'});
    expect((await RadarArchive.load('bob')).value, isEmpty);
    server.groups.remove(id);
    expect((await open()).value, isEmpty);
    expect(server.writes, 1);
  });

  test('Une archive reçue exclut toutes les factures du groupe et rattache les nouvelles', () async {
    server.groups[id] = {'a', 'outside-page'};
    final archive = await open();
    expect(archive.archivedBills, {'a', 'b', 'outside-page'});
    expect(server.groups[id], archive.archivedBills);
    await open();
    expect(server.writes, 1);
  });

  test('Un rattachement automatique ne recrée pas une archive restaurée ailleurs', () async {
    server.groups[id] = {'a'};
    server.restoreDuringLink = true;
    expect((await open()).value, isEmpty);
    expect(server.groups, isEmpty);
  });

  test('Hors connexion, les deux sens sont persistants, puis synchronisés après reconnexion', () async {
    server.offline = true;
    final archive = await open();
    expect(await archive.toggle(id), isTrue);
    expect(archive.pendingSync, isTrue);
    expect((await open()).value, {id});
    server.offline = false;
    final online = await open();
    expect(online.pendingSync, isFalse);
    expect(server.groups[id], {'a', 'b'});
    server.offline = true;
    expect(await online.toggle(id), isTrue);
    expect((await open()).value, isEmpty);
    server.offline = false;
    expect((await open()).value, isEmpty);
    expect(server.groups, isEmpty);
  });

  test('Archiver puis restaurer immédiatement et actualiser garde la dernière action', () async {
    final archive = await open();
    final actions = [archive.toggle(id), archive.toggle(id)];
    expect((await open()).value, isEmpty);
    expect(await Future.wait(actions), [true, true]);
    expect(server.groups, isEmpty);
  });

  test('Le potentiel exclut les archives sans toucher à l’historique ni aux gains observés', () async {
    final archive = await open();
    final dashboard = Dashboard(
      bills: all,
      savings: const {'a': 70, 'b': 90, 'c': 12},
      archive: archive,
    );
    expect(dashboard.totalSavings, 102);
    expect(dashboard.potentialSavings, {'b': 90, 'c': 12});
    final saved = archive.toggle(id);
    expect(dashboard.totalSavings, 12);
    expect(dashboard.potentialSavings, {'c': 12});
    expect(dashboard.savings.keys, containsAll(['a', 'b', 'c']));
    expect(dashboard.bills, all);
    expect(confirmedSavings(dashboard.bills).single.perYear, 90);
    await saved;
    await archive.toggle(id);
    expect(dashboard.totalSavings, 102);
  });
}
