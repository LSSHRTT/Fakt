import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Préférence d'apparence globale de Fakt.
///
/// Les deux directions de la v6 sont exposées sous leurs noms de produit :
/// **Nuit** (`ThemeMode.dark`, fond encre) et **Brume** (`ThemeMode.light`,
/// fond papier). Nuit est la direction validée par défaut ; le mode système
/// reste offert à ceux qui veulent suivre leur appareil.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();
  static const _key = 'fakt_theme_mode';

  ThemeMode _mode = ThemeMode.dark;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key);
    _mode = switch (value) {
      'brume' || 'light' => ThemeMode.light,
      'nuit' || 'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, switch (mode) {
      ThemeMode.light => 'brume',
      ThemeMode.dark => 'nuit',
      ThemeMode.system => 'system',
    });
  }

  String get label => switch (_mode) {
    ThemeMode.light => 'Brume',
    ThemeMode.dark => 'Nuit',
    ThemeMode.system => 'Système',
  };
}
