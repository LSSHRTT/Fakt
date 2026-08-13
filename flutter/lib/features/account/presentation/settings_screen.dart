import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/visual_signature.dart';

/// Écran Réglages : compte, déconnexion et suppression de compte.
/// La suppression (exigence Apple App Store + RGPD art.17) passe par une
/// confirmation explicite pour éviter tout effacement accidentel.
///
/// Piloté par callbacks (comme les autres écrans) afin d'être testable sans
/// réseau ni Supabase.
class SettingsScreen extends StatefulWidget {
  final String? email;
  final Future<void> Function()? onSignOut;
  final Future<void> Function()? onDeleteAccount;
  final Future<void> Function()? onExportData;
  final VoidCallback? onPremium;
  final VoidCallback? onReferral;
  final VoidCallback? onNotifications;
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode mode)? onThemeModeChanged;

  const SettingsScreen({
    super.key,
    this.email,
    this.onSignOut,
    this.onDeleteAccount,
    this.onExportData,
    this.onPremium,
    this.onReferral,
    this.onNotifications,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
    this.embedded = false,
    this.onNotificationsAction,
  });

  /// Mode tab : pas d'AppBar, header de marque inline (cohérent avec les
  /// autres onglets). La barre de navigation basse reste visible.
  final bool embedded;

  /// Action affichée à droite du header de marque (icône `notifications`
  /// par défaut quand le tab Profil est actif).
  final VoidCallback? onNotificationsAction;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  late ThemeMode _selectedTheme;

  @override
  void initState() {
    super.initState();
    _selectedTheme = widget.themeMode;
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer mon compte ?'),
        content: const Text(
          'Cette action est définitive. Toutes tes factures, analyses et '
          'données seront effacées immédiatement. Cette opération est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.canvas,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Supprimer définitivement'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(widget.onDeleteAccount, success: 'Compte supprimé.');
  }

  Future<void> _run(
    Future<void> Function()? action, {
    required String success,
  }) async {
    if (action == null) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de terminer cette action. Réessaie.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final tiles = <Widget>[
      const SizedBox(height: 12),
      FaktScene(
        tone: FaktSceneTone.calm,
        minHeight: 72,
        radius: theme.radii.lg,
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stackHeader = constraints.maxWidth < 280 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.3;
            final details = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ton espace, tes règles',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (widget.email != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.email!,
                    maxLines: stackHeader ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            );

            if (stackHeader) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FaktIconBadge(
                    icon: Icons.tune_rounded,
                    color: AppColors.accent2,
                    size: 40,
                  ),
                  SizedBox(height: theme.space.sm),
                  details,
                ],
              );
            }

            return Row(
              children: [
                const FaktIconBadge(
                  icon: Icons.tune_rounded,
                  color: AppColors.accent2,
                  size: 40,
                ),
                const SizedBox(width: 10),
                Expanded(child: details),
              ],
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      FaktSettingsGroup(
        title: 'MyFakt+',
        children: [
          // Bandeau d'upsell partagé (hairline or, glow) : ancre de conversion.
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
            child: PremiumUpsellBanner(
              headline: 'Passer à Premium',
              subtitle: 'Scans illimités, alertes prix, et plus.',
              icon: Icons.auto_awesome_rounded,
              showBadge: true,
              onTap: widget.onPremium,
            ),
          ),
          ListTile(
            leading: const _SettingsIcon(
              icon: Icons.card_giftcard_rounded,
              color: AppColors.accent2,
            ),
            title: const Text('Parrainer un ami'),
            subtitle: const Text(
              '30 jours de Premium offerts pour vous deux.',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: widget.onReferral,
          ),
        ],
      ),
      const SizedBox(height: 16),
      FaktSettingsGroup(
        title: 'Tes données',
        children: [
          ListTile(
            leading: const _SettingsIcon(
              icon: Icons.download_rounded,
              color: AppColors.accent,
            ),
            title: const Text('Exporter mes données'),
            subtitle: const Text(
              'Télécharge une copie (JSON) de tes données.',
            ),
            enabled: !_busy,
            onTap: () => _run(
              widget.onExportData,
              success: 'Export prêt à partager.',
            ),
          ),
          ListTile(
            leading: const _SettingsIcon(
              icon: Icons.logout_rounded,
              color: AppColors.muted,
            ),
            title: const Text('Se déconnecter'),
            enabled: !_busy,
            onTap: () => _run(widget.onSignOut, success: 'Déconnecté.'),
          ),
        ],
      ),
      const SizedBox(height: 16),
      FaktSettingsGroup(
        title: 'Zone sensible',
        children: [
          ListTile(
            leading: const _SettingsIcon(
              icon: Icons.delete_forever_rounded,
              color: AppColors.danger,
            ),
            title: const Text(
              'Supprimer mon compte',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: const Text(
              'Efface définitivement toutes tes données.',
            ),
            enabled: !_busy,
            onTap: _confirmDelete,
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (widget.onThemeModeChanged != null)
        FaktSettingsGroup(
          title: 'Apparence',
          children: [
            ListTile(
              leading: const _SettingsIcon(
                icon: Icons.brightness_6_rounded,
                color: AppColors.accent2,
              ),
              title: const Text('Thème'),
              subtitle: Text(_themeLabel(_selectedTheme)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _selectTheme(context),
            ),
          ],
        ),
      const SizedBox(height: 16),
      FaktSettingsGroup(
        title: 'Préférences',
        children: [
          ListTile(
            leading: const _SettingsIcon(
              icon: Icons.notifications_none_rounded,
              color: AppColors.info,
            ),
            title: const Text('Notifications'),
            subtitle: const Text(
              'Rappels quotidiens et alertes de prix.',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: widget.onNotifications,
          ),
        ],
      ),
      if (_busy) ...[
        const SizedBox(height: 20),
        const LinearProgressIndicator(minHeight: 4),
      ],
      const SizedBox(height: 24),
    ];

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: tiles,
    );

    if (widget.embedded) {
      return Column(
        children: [
          SafeArea(
            top: true,
            bottom: false,
            child: FaktBrandHeader(
              status: 'PROFIL',
              onAction: widget.onNotificationsAction ?? widget.onNotifications,
              actionIcon: Icons.notifications_none_rounded,
              actionTooltip: 'Notifications',
            ),
          ),
          Expanded(
            child: FaktBackground(child: body),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: FaktBackground(child: body),
    );
  }

  Future<void> _selectTheme(BuildContext context) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: RadioGroup<ThemeMode>(
          groupValue: _selectedTheme,
          onChanged: (value) => Navigator.of(sheetContext).pop(value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text('Choisir l’apparence'),
                subtitle: Text('Le changement est appliqué immédiatement.'),
              ),
              for (final mode in ThemeMode.values)
                RadioListTile<ThemeMode>(
                  value: mode,
                  title: Text(_themeLabel(mode)),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (selected != null) {
      setState(() => _selectedTheme = selected);
      await widget.onThemeModeChanged?.call(selected);
    }
  }

  static String _themeLabel(ThemeMode mode) => switch (mode) {
        ThemeMode.light => 'Clair',
        ThemeMode.dark => 'Sombre',
        ThemeMode.system => 'Système',
      };
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
