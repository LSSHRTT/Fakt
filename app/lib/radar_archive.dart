import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'radar.dart';

/// Les RPC utilisent la session courante. Aucun nom, montant ni numéro de
/// contrat ne quitte le téléphone lors de la synchronisation du Radar.
abstract interface class ArchiveStore {
  Future<Map<String, Set<String>>> read();
  Future<bool> save(String group, Set<String> bills, {required bool archived, bool onlyIfArchived = false});
}

class SupabaseArchiveStore implements ArchiveStore {
  const SupabaseArchiveStore(this.user);
  final String user;

  Future<dynamic> _rpc(String name, [Map<String, dynamic>? params]) async {
    final db = Supabase.instance.client;
    if (db.auth.currentUser?.id != user) throw StateError('Session expirée');
    final result = await db.rpc(name, params: params).timeout(const Duration(seconds: 5));
    if (db.auth.currentUser?.id != user) throw StateError('Session expirée');
    return result;
  }

  @override
  Future<Map<String, Set<String>>> read() async {
    final rows = await _rpc('get_radar_archives') as List;
    return {
      for (final row in rows)
        (row['group_id'] as String): Set<String>.from(row['bill_ids'] as List),
    };
  }

  @override
  Future<bool> save(String group, Set<String> bills, {required bool archived, bool onlyIfArchived = false}) async {
    return await _rpc('set_radar_archive', {
      'p_group_id': group,
      'p_bill_ids': bills.toList(),
      'p_archived': archived,
      'p_only_if_archived': onlyIfArchived,
    }) as bool;
  }
}

/// État et intentions non acquittées sont enregistrés ensemble. Une
/// restauration hors connexion se distingue ainsi d'une absence de cache.
class _Snapshot {
  _Snapshot(this.groups, this.pending);
  final Map<String, Set<String>> groups;
  final Set<String> pending;

  static _Snapshot read(SharedPreferences? prefs, String user) {
    final raw = prefs?.getString('radar.archived.v2.$user');
    if (raw != null) {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return _Snapshot(
        (json['groups'] as Map<String, dynamic>).map((id, bills) => MapEntry(id, Set<String>.from(bills as List))),
        Set<String>.from(json['pending'] as List),
      );
    }
    // Une seule reprise du format local, jamais d'union aveugle avec un
    // ancien cache à chaque lancement (cela annulerait les restaurations).
    final old = prefs?.getStringList('radar.archived.v1.$user') ?? const <String>[];
    return _Snapshot({for (final id in old) id: <String>{}}, old.toSet());
  }

  Future<bool> persist(SharedPreferences? prefs, String user) async {
    if (prefs == null) return false;
    try {
      return await prefs.setString('radar.archived.v2.$user', jsonEncode({
        'groups': groups.map((id, bills) => MapEntry(id, bills.toList())),
        'pending': pending.toList(),
      }));
    } catch (_) {
      return false;
    }
  }
}

class RadarArchive extends ValueNotifier<Set<String>> {
  RadarArchive._(this._prefs, this._user, this._remote, this._members, this._state)
      : super(Set<String>.unmodifiable(_state.groups.keys));
  RadarArchive.memory() : this._(null, '', null, {}, _Snapshot({}, {}));

  final SharedPreferences? _prefs;
  final String _user;
  final ArchiveStore? _remote;
  final Map<String, Set<String>> _members;
  final _Snapshot _state;

  bool get pendingSync => _remote != null && _state.pending.isNotEmpty;

  Set<String> get archivedBills => {
        for (final group in value) ...?_members[group],
        for (final group in value) ...?_state.groups[group],
      };

  // La lecture d'un nouveau tableau de bord attend la fin des écritures,
  // notamment si l'on quitte le Radar juste après avoir touché « Archiver ».
  static Future<void> _tail = Future.value();
  static Future<T> _serial<T>(Future<T> Function() action) {
    final task = _tail.then<T>((_) => action());
    _tail = task.then<void>((_) {}, onError: (Object _) {});
    return task;
  }

  static Future<RadarArchive> load(
    String user, {
    Iterable<Contract> contracts = const [],
    ArchiveStore? remote,
  }) {
    return _serial(() async {
      final members = {for (final c in contracts) c.groupId: c.history.map((b) => b.id).toSet()};
      SharedPreferences? prefs;
      _Snapshot state;
      try {
        prefs = await SharedPreferences.getInstance();
        state = _Snapshot.read(prefs, user);
      } catch (_) {
        state = _Snapshot({}, {});
      }
      if (remote != null) {
        try {
          final server = await remote.read();
          // Ne rejouer que les gestes en attente. Un contrat restauré
          // sur un autre appareil ne doit pas revenir via un ancien cache.
          for (final id in state.pending) {
            if (state.groups.containsKey(id)) {
              server.putIfAbsent(id, () => <String>{});
            } else {
              server.remove(id);
            }
          }
          state = _Snapshot(server, state.pending);
          for (final id in {...state.pending, ...server.keys}) {
            final archived = server.containsKey(id);
            final ids = members[id] ?? const <String>{};
            if (archived && ids.isEmpty) continue;
            final explicit = state.pending.contains(id);
            if (!explicit && server[id]!.containsAll(ids)) continue;
            final ok = await remote.save(
              id,
              archived ? ids : <String>{},
              archived: archived,
              onlyIfArchived: !explicit,
            );
            if (!ok) {
              if (!explicit) server.remove(id); // Restauré entre les deux RPC.
              continue;
            }
            server[id]?.addAll(ids);
            state.pending.remove(id);
          }
        } catch (_) {
          // Réseau, session ou migration indisponible : garder le cache et
          // les gestes en attente, sans bloquer l'accès au tableau de bord.
        }
        await state.persist(prefs, user);
      }
      return RadarArchive._(prefs, user, remote, members, state);
    });
  }

  Future<bool> toggle(String id) {
    final next = {...value};
    final archived = next.add(id);
    if (!archived) next.remove(id);
    value = Set.unmodifiable(next);
    return _serial(() async {
      final bills = _members[id] ?? <String>{};
      if (archived) {
        _state.groups[id] = {...bills};
      } else {
        _state.groups.remove(id);
      }
      _state.pending.add(id);
      final local = await _state.persist(_prefs, _user);
      final remote = _remote;
      if (remote == null || (archived && bills.isEmpty)) return local;
      try {
        if (await remote.save(id, archived ? bills : <String>{}, archived: archived)) {
          _state.pending.remove(id);
          await _state.persist(_prefs, _user);
          return true;
        }
      } catch (_) {
        // La prochaine actualisation rejouera cet état, jamais une inversion.
      }
      return local;
    });
  }
}
