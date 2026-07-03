import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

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

  const SettingsScreen({
    super.key,
    this.email,
    this.onSignOut,
    this.onDeleteAccount,
    this.onExportData,
    this.onPremium,
    this.onReferral,
    this.onNotifications,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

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
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        children: [
          if (widget.email != null)
            ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('Compte'),
              subtitle: Text(widget.email!),
            ),
          ListTile(
            leading: const Icon(Icons.star_rounded, color: AppColors.accent),
            title: const Text('Passer à Premium'),
            subtitle: const Text('Scans illimités, alertes prix, et plus.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: widget.onPremium,
          ),
          ListTile(
            leading: const Icon(Icons.card_giftcard, color: AppColors.premium),
            title: const Text('Parrainer un ami'),
            subtitle: const Text('30 jours de Premium offerts pour vous deux.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: widget.onReferral,
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notifications'),
            subtitle: const Text('Rappels quotidiens et alertes de prix.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: widget.onNotifications,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Exporter mes données'),
            subtitle: const Text('Télécharge une copie (JSON) de tes données.'),
            enabled: !_busy,
            onTap: () => _run(widget.onExportData, success: 'Export prêt à partager.'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Se déconnecter'),
            enabled: !_busy,
            onTap: () => _run(widget.onSignOut, success: 'Déconnecté.'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text(
              'Supprimer mon compte',
              style: TextStyle(color: Colors.red),
            ),
            subtitle: const Text('Efface définitivement toutes tes données.'),
            enabled: !_busy,
            onTap: _confirmDelete,
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
