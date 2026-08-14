import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';

/// Onglet Réglages (v3) : carte profil (mascotte + statut Premium), groupes
/// regroupés par intention — MyFakt+, préférences, données, zone sensible —
/// et pied de page confidentialité.
///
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
    this.isPremium = false,
  });

  /// Mode tab : pas d'AppBar, header de marque inline (cohérent avec les
  /// autres onglets). La barre de navigation basse reste visible.
  final bool embedded;

  /// Action affichée à droite du header de marque (icône `notifications`
  /// par défaut quand le tab Profil est actif).
  final VoidCallback? onNotificationsAction;

  /// Statut d'abonnement : remplace l'upsell par un statut doré quand actif.
  final bool isPremium;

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
      _ProfileCard(
        email: widget.email,
        isPremium: widget.isPremium,
        onPremium: widget.onPremium,
      ),
      const SizedBox(height: 18),
      FaktSettingsGroup(
        title: 'MyFakt+',
        children: [
          if (!widget.isPremium)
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
        title: 'Préférences',
        children: [
          if (widget.onThemeModeChanged != null)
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
      if (_busy) ...[
        const SizedBox(height: 20),
        const LinearProgressIndicator(minHeight: 4),
      ],
      const SizedBox(height: 20),
      Text(
        'Tes données restent privées, chiffrées et supprimables à tout moment.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: theme.muted2,
        ),
      ),
      const SizedBox(height: 24),
    ];

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 132),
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

/// Carte profil : mascotte en avatar, identité, statut Premium. Sans
/// abonnement, elle porte le CTA de conversion doré.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.email,
    required this.isPremium,
    this.onPremium,
  });

  final String? email;
  final bool isPremium;
  final VoidCallback? onPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (isPremium ? theme.premium : theme.primary).withValues(alpha: .10),
            theme.surface.withValues(alpha: .0),
            theme.surface,
          ],
          stops: const [0, .45, 1],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: (isPremium ? theme.premium : theme.primary)
              .withValues(alpha: .28),
        ),
        boxShadow: [
          BoxShadow(
            color: (isPremium ? theme.premium : theme.primary)
                .withValues(alpha: .10),
            blurRadius: 30,
            spreadRadius: -10,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: theme.surfaceLow,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: theme.border),
                ),
                child: const FaktLogo(size: 46),
              ),
              if (isPremium)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          theme.premium,
                          theme.premium.withValues(alpha: .7),
                        ],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.surface,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.workspace_premium_rounded,
                      size: 14,
                      color: theme.onPremium,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ton espace, tes règles',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (email != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    email!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: theme.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                if (isPremium)
                  const PremiumBadge(label: 'Premium actif', glow: true)
                else if (onPremium != null)
                  Pressable(
                    onTap: onPremium,
                    scale: .97,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    semanticLabel: 'Découvrir Premium',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            theme.premium.withValues(alpha: .22),
                            theme.premium.withValues(alpha: .06),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: theme.premium.withValues(alpha: .5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 13,
                            color: theme.premium,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Débloque tout le potentiel',
                            style: TextStyle(
                              color: theme.premium,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
