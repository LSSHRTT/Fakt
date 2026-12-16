import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RadarArchive extends ValueNotifier<Set<String>> {
  RadarArchive._(this._prefs, this._key, Set<String> ids) : super(Set.unmodifiable(ids));
  RadarArchive.memory() : this._(null, '', {});

  final SharedPreferences? _prefs;
  final String _key;

  static Future<RadarArchive> load(String user) async {
    final key = 'radar.archived.v1.$user';
    try {
      final prefs = await SharedPreferences.getInstance();
      return RadarArchive._(prefs, key, {...?prefs.getStringList(key)});
    } catch (_) {
      return RadarArchive.memory();
    }
  }

  Future<bool> toggle(String id) async {
    final next = {...value};
    if (!next.remove(id)) next.add(id);
    value = Set.unmodifiable(next);
    try {
      return await _prefs?.setStringList(_key, next.toList()) ?? false;
    } catch (_) {
      return false;
    }
  }
}
