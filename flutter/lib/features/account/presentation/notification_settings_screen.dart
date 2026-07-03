import 'package:flutter/material.dart';

import '../../../core/notifications/notification_prefs.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_theme.dart';

/// Réglages des notifications : l'utilisateur garde la main sur les rappels
/// quotidiens (activation + heure) et les alertes de hausse de prix.
/// Auto-suffisant (lit/écrit `NotificationPrefs`, ré-applique la planification).
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, NotificationPrefs? prefs})
      : _prefs = prefs;

  final NotificationPrefs? _prefs;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  late final NotificationPrefs _prefs = widget._prefs ?? NotificationPrefs.instance;

  bool _loading = true;
  bool _dailyEnabled = true;
  int _dailyHourUtc = 18;
  bool _alertsEnabled = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final daily = await _prefs.dailyEnabled();
    final hour = await _prefs.dailyHourUtc();
    final alerts = await _prefs.alertsEnabled();
    if (!mounted) return;
    setState(() {
      _dailyEnabled = daily;
      _dailyHourUtc = hour;
      _alertsEnabled = alerts;
      _loading = false;
    });
  }

  Future<void> _setDaily(bool v) async {
    setState(() => _dailyEnabled = v);
    await _prefs.setDailyEnabled(v);
    await NotificationService.instance
        .applyDailyEngagement(enabled: v, hourUtc: _dailyHourUtc);
  }

  Future<void> _setAlerts(bool v) async {
    setState(() => _alertsEnabled = v);
    await _prefs.setAlertsEnabled(v);
  }

  Future<void> _pickHour() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _dailyHourUtc, minute: 0),
      helpText: 'Heure du rappel (UTC)',
    );
    if (picked == null) return;
    setState(() => _dailyHourUtc = picked.hour);
    await _prefs.setDailyHourUtc(picked.hour);
    await NotificationService.instance
        .applyDailyEngagement(enabled: _dailyEnabled, hourUtc: picked.hour);
  }

  String _hourLabel(int h) => '${h.toString().padLeft(2, '0')}:00 UTC';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.wb_sunny_outlined),
                  title: const Text('Rappel quotidien'),
                  subtitle: const Text(
                      'Un rappel malin par jour pour vérifier tes factures.'),
                  value: _dailyEnabled,
                  activeThumbColor: AppColors.accent,
                  onChanged: _setDaily,
                ),
                if (_dailyEnabled)
                  ListTile(
                    leading: const Icon(Icons.schedule_outlined),
                    title: const Text('Heure du rappel'),
                    subtitle: Text(_hourLabel(_dailyHourUtc)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _pickHour,
                  ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.trending_up, color: AppColors.danger),
                  title: const Text('Alertes de hausse de prix'),
                  subtitle: const Text(
                      'Reçois une alerte quand un de tes prix augmente.'),
                  value: _alertsEnabled,
                  activeThumbColor: AppColors.accent,
                  onChanged: _setAlerts,
                ),
                const Padding(
                  padding: EdgeInsets.all(AppSpace.lg),
                  child: Text(
                    'Astuce : si tu ne reçois aucune notification, vérifie qu\'elles '
                    'sont autorisées dans les Réglages de ton téléphone.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                  ),
                ),
              ],
            ),
    );
  }
}
