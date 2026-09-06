import 'package:flutter/material.dart';

import 'package:fakt/features/account/core/notifications/notification_prefs.dart';
import 'package:fakt/features/account/core/notifications/notification_service.dart';
import 'package:fakt/features/account/core/theme/app_theme.dart';
import 'package:fakt/features/account/core/widgets/fakt_ui.dart';

/// Réglages granulaires des notifications intelligentes.
/// Le local reste immédiatement fonctionnel ; la synchronisation serveur est
/// best-effort et transparente pour l'utilisateur.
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
  late final NotificationPrefs _prefs =
      widget._prefs ?? NotificationPrefs.instance;

  SmartNotificationPreferences? _value;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await _prefs.load();
    if (!mounted) return;
    setState(() => _value = value);
  }

  Future<void> _save(SmartNotificationPreferences next) async {
    final previous = _value;
    setState(() => _value = next);
    await _prefs.save(next);
    await NotificationService.instance.applyPreferences(next);
    if (next.scanReminder && previous?.scanReminder == false) {
      await NotificationService.instance.scheduleRescanReminder();
    }
  }

  Future<int?> _pickTime(int initialMinutes, String helpText) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: initialMinutes ~/ 60,
        minute: initialMinutes % 60,
      ),
      helpText: helpText,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return null;
    return picked.hour * 60 + picked.minute;
  }

  String _timeLabel(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  Widget _toggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
    Color? color,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: color),
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      activeThumbColor: AppColors.accent,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Container(
        child: value == null
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (context, constraints) => ListView(
                  padding: EdgeInsets.fromLTRB(
                    constraints.maxWidth < 420 ? 16 : 24,
                    8,
                    constraints.maxWidth < 420 ? 16 : 24,
                    36,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: _buildSettings(context, value),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSettings(
    BuildContext context,
    SmartNotificationPreferences value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Container(
          title: 'Utile, jamais envahissant',
          message:
              'Le digest serveur remplace les rappels quotidiens et ne part que lorsqu’il résume des données réelles. Les alertes urgentes respectent aussi tes heures silencieuses.',
        ),
        const SizedBox(height: 20),
        FaktSettingsGroup(
          title: 'Résumé et rappels',
          children: [
            _toggle(
              icon: Icons.summarize_outlined,
              title: 'Digest hebdomadaire',
              subtitle:
                  'Un point groupé à 08:00 dans ton fuseau, uniquement quand des données réelles le justifient.',
              value: value.digest,
              onChanged: (enabled) => _save(value.copyWith(digest: enabled)),
            ),
            _toggle(
              icon: Icons.document_scanner_outlined,
              title: 'Rappel de scan',
              subtitle: 'Une relance contextuelle après une longue période.',
              value: value.scanReminder,
              onChanged: (enabled) =>
                  _save(value.copyWith(scanReminder: enabled)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FaktSettingsGroup(
          title: 'Alertes intelligentes',
          children: [
            _toggle(
              icon: Icons.trending_up_rounded,
              title: 'Hausses de prix',
              subtitle: 'Seulement au-delà des deux seuils définis ci-dessous.',
              value: value.priceIncreaseAlerts,
              color: AppColors.danger,
              onChanged: (enabled) =>
                  _save(value.copyWith(priceIncreaseAlerts: enabled)),
            ),
            _toggle(
              icon: Icons.savings_outlined,
              title: 'Économies détectées',
              subtitle: 'Quand une économie concrète mérite d’être regardée.',
              value: value.savingsAlerts,
              color: AppColors.success,
              onChanged: (enabled) =>
                  _save(value.copyWith(savingsAlerts: enabled)),
            ),
            _toggle(
              icon: Icons.event_available_outlined,
              title: 'Échéances',
              subtitle: 'Avant une date utile de contrat ou de facture.',
              value: value.dueDateAlerts,
              onChanged: (enabled) =>
                  _save(value.copyWith(dueDateAlerts: enabled)),
            ),
            _toggle(
              icon: Icons.mark_email_read_outlined,
              title: 'Suivi de lettre',
              subtitle: 'Étapes importantes d’une démarche en cours.',
              value: value.letterTracking,
              onChanged: (enabled) =>
                  _save(value.copyWith(letterTracking: enabled)),
            ),
            _toggle(
              icon: Icons.speed_outlined,
              title: 'Renouvellement du quota',
              subtitle:
                  'Préférence préparée, mais aucune date fiable de renouvellement n’est encore disponible.',
              value: false,
              onChanged: null,
            ),
          ],
        ),
        const SizedBox(height: 20),
        FaktSettingsGroup(
          title: 'Seuils de hausse',
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Variation minimale · ${value.priceThresholdPercent.toStringAsFixed(0)} %',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Slider(
                    value: value.priceThresholdPercent.clamp(1, 25),
                    min: 1,
                    max: 25,
                    divisions: 24,
                    label:
                        '${value.priceThresholdPercent.toStringAsFixed(0)} %',
                    activeColor: AppColors.accent,
                    onChanged: value.priceIncreaseAlerts
                        ? (threshold) => setState(
                            () => _value = value.copyWith(
                              priceThresholdPercent: threshold,
                            ),
                          )
                        : null,
                    onChangeEnd: value.priceIncreaseAlerts
                        ? (threshold) => _save(
                            (_value ?? value).copyWith(
                              priceThresholdPercent: threshold,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Impact mensuel minimal · ${value.priceThresholdEuros.toStringAsFixed(0)} €',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Slider(
                    value: value.priceThresholdEuros.clamp(0, 20),
                    min: 0,
                    max: 20,
                    divisions: 20,
                    label: '${value.priceThresholdEuros.toStringAsFixed(0)} €',
                    activeColor: AppColors.accent,
                    onChanged: value.priceIncreaseAlerts
                        ? (threshold) => setState(
                            () => _value = value.copyWith(
                              priceThresholdEuros: threshold,
                            ),
                          )
                        : null,
                    onChangeEnd: value.priceIncreaseAlerts
                        ? (threshold) => _save(
                            (_value ?? value).copyWith(
                              priceThresholdEuros: threshold,
                            ),
                          )
                        : null,
                  ),
                  Text(
                    'Une hausse doit dépasser les deux seuils pour déclencher une alerte.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FaktSettingsGroup(
          title: 'Heures silencieuses',
          children: [
            _toggle(
              icon: Icons.bedtime_outlined,
              title: 'Ne pas déranger',
              subtitle: value.quietHours
                  ? 'De ${_timeLabel(value.quietStartMinutes)} à ${_timeLabel(value.quietEndMinutes)}'
                  : 'Les alertes peuvent arriver à toute heure.',
              value: value.quietHours,
              onChanged: (enabled) =>
                  _save(value.copyWith(quietHours: enabled)),
            ),
            if (value.quietHours)
              ListTile(
                leading: const Icon(Icons.nightlight_outlined),
                title: const Text('Début du silence'),
                subtitle: Text(_timeLabel(value.quietStartMinutes)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final minutes = await _pickTime(
                    value.quietStartMinutes,
                    'Début des heures silencieuses',
                  );
                  if (minutes != null) {
                    await _save(value.copyWith(quietStartMinutes: minutes));
                  }
                },
              ),
            if (value.quietHours)
              ListTile(
                leading: const Icon(Icons.wb_sunny_outlined),
                title: const Text('Fin du silence'),
                subtitle: Text(_timeLabel(value.quietEndMinutes)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final minutes = await _pickTime(
                    value.quietEndMinutes,
                    'Fin des heures silencieuses',
                  );
                  if (minutes != null) {
                    await _save(value.copyWith(quietEndMinutes: minutes));
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: 20),
        const Container(
          message:
              'Les autorisations iOS restent prioritaires. La synchronisation des choix et du token APNs se retente automatiquement à la prochaine ouverture.',
          icon: Icons.info_outline_rounded,
        ),
      ],
    );
  }
}
