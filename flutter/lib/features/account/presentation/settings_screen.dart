import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/fakt_brand.dart';
import 'package:fakt/core/widgets/fakt_ui.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/core/widgets/reveal.dart';

/// Onglet Profil (v10 — refonte « data-first ») : carte membre compacte +
/// groupes fonctionnels resserrés. Le verre dépoli reste le matériau signature
/// Surfaces denses, séparateurs fins
/// et la hiérarchie typographique plus nette. L'identité visuelle suit la
/// palette bleu acier / slate du thème (fintech utilitaire), sans violet ni
/// indigo par défaut.
///
/// Contrats de tests préservés : e-mail affiché, « Passer à Premium » et
/// « Exporter mes données » visibles au premier frame, dialogue de suppression
/// protégé. Voir `settings_screen_test.dart`.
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
    this.scansLeft,
    this.streak = 0,
    this.loyaltyDays = 0,
    this.appVersion = '',
  });

  /// Mode tab : pas d'AppBar, header de marque inline.
  final bool embedded;

  /// Action affichée à droite du header de marque.
  final VoidCallback? onNotificationsAction;

  /// Statut d'abonnement.
  final bool isPremium;

  /// Scans restants ce mois-ci. `null` = quota inconnu → stat masquée.
  final int? scansLeft;

  /// Jours consécutifs d'utilisation (série). 0 = stat masquée.
  final int streak;

  /// Ancienneté du compte en jours. 0 = masquée.
  final int loyaltyDays;

  /// Version + build number affichés en pied.
  final String appVersion;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

enum _BusyAction { export, signOut, delete }

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  _BusyAction? _busyAction;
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
    await _run(
      widget.onDeleteAccount,
      success: 'Compte supprimé.',
      busyAction: _BusyAction.delete,
    );
  }

  Future<void> _run(
    Future<void> Function()? action, {
    required String success,
    required _BusyAction busyAction,
  }) async {
    if (action == null) return;
    setState(() {
      _busy = true;
      _busyAction = busyAction;
    });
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
      if (mounted) {
        setState(() {
          _busy = false;
          _busyAction = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;

    final sections = staggered(<Widget>[
      _MembershipHeroCard(
        email: widget.email,
        isPremium: widget.isPremium,
        onPremium: widget.onPremium,
        scansLeft: widget.scansLeft,
        streak: widget.streak,
        loyaltyDays: widget.loyaltyDays,
      ),
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.lg),
        child: _SettingsGroup(
          title: 'Données & Compte',
          children: [
            _SettingsTile(
              icon: Icons.download_rounded,
              color: AppColors.accent,
              title: 'Exporter mes données',
              subtitle: 'Télécharge une copie JSON de tes données.',
              busy: _busy && _busyAction == _BusyAction.export,
              onTap: _busy
                  ? null
                  : () => _run(
                      widget.onExportData,
                      success: 'Export prêt à partager.',
                      busyAction: _BusyAction.export,
                    ),
            ),
            _SettingsTile(
              icon: Icons.logout_rounded,
              color: AppColors.muted,
              title: 'Se déconnecter',
              busy: _busy && _busyAction == _BusyAction.signOut,
              onTap: _busy
                  ? null
                  : () => _run(
                      widget.onSignOut,
                      success: 'Déconnecté.',
                      busyAction: _BusyAction.signOut,
                    ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.lg),
        child: _SettingsGroup(
          title: 'Préférences',
          children: [
            if (widget.onThemeModeChanged != null)
              _SettingsTile(
                icon: Icons.brightness_6_rounded,
                color: AppColors.warning,
                title: 'Apparence',
                subtitle: _themeLabel(_selectedTheme),
                onTap: () => _selectTheme(context),
              ),
            _SettingsTile(
              icon: Icons.notifications_none_rounded,
              color: AppColors.warning,
              title: 'Notifications',
              subtitle: 'Rappels quotidiens et alertes de prix.',
              onTap: widget.onNotifications,
            ),
            _SettingsTile(
              icon: Icons.card_giftcard_rounded,
              color: AppColors.success,
              title: 'Parrainer un ami',
              subtitle: '30 jours offerts pour vous deux.',
              onTap: widget.onReferral,
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.xl),
        child: _DangerZone(
          busy: _busy && _busyAction == _BusyAction.delete,
          onDeleteAccount: _busy ? null : _confirmDelete,
        ),
      ),
    ], step: const Duration(milliseconds: 40));

    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      child: Column(
        children: [
          ...sections,
          const SizedBox(height: 24),
          Text(
            'Tes données restent privées, chiffrées et supprimables à tout moment.',
            textAlign: TextAlign.center,
            style: textTheme.labelMedium?.copyWith(color: theme.muted2),
          ),
          if (widget.appVersion.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              widget.appVersion,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(color: theme.muted2),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );

    if (widget.embedded) {
      // Structure alignée sur l'onglet Budget (référence) :
      // LayoutBuilder + CustomScrollView + slivers, header inline.
      return Scaffold(
        backgroundColor: theme.surface,
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.maxWidth < 390
                  ? AppSpace.md
                  : AppSpace.lg;
              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      MediaQuery.paddingOf(context).top + 10,
                      horizontal,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      // Notifications gérées nativement par iOS : pas de bouton in-app.
                      child: const FaktBrandHeader(status: 'PROFIL'),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      AppSpace.sm,
                      horizontal,
                      120,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        ...sections,
                        const SizedBox(height: 24),
                        Text(
                          'Tes données restent privées, chiffrées et supprimables à tout moment.',
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium?.copyWith(color: theme.muted2),
                        ),
                        if (widget.appVersion.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            widget.appVersion,
                            textAlign: TextAlign.center,
                            style: textTheme.labelSmall?.copyWith(color: theme.muted2),
                          ),
                        ],
                        const SizedBox(height: 24),
                      ]),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: Container(child: body),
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

/// Groupe de réglages : titre eyebrow + carte avec séparateurs fins.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 14, bottom: AppSpace.sm),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              color: theme.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
        ),
        FaktCard(
          radius: 18,
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i != children.length - 1)
                    Divider(
                      indent: 64,
                      endIndent: 16,
                      color: theme.border.withValues(alpha: .6),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Carte membre compacte : identité + plan + stats d'engagement dans un seul
/// bloc de verre. Le gratuit y trouve l'action d'upgrade ; le Premium y lit
/// son statut. Composition > décoration.
class _MembershipHeroCard extends StatelessWidget {
  const _MembershipHeroCard({
    required this.email,
    required this.isPremium,
    required this.onPremium,
    this.scansLeft,
    this.streak = 0,
    this.loyaltyDays = 0,
  });

  final String? email;
  final bool isPremium;
  final VoidCallback? onPremium;
  final int? scansLeft;
  final int streak;
  final int loyaltyDays;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    final showStats = scansLeft != null || streak > 0 || loyaltyDays > 0;
    final accent = isPremium ? theme.premium : theme.primary;

    return FaktCard(
      tone: isPremium ? FaktCardTone.premium : FaktCardTone.brand,
      radius: 22,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MemberAvatar(isPremium: isPremium, accent: accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ton espace',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (email != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          email!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _PlanPill(isPremium: isPremium),
              ],
            ),
            if (showStats) ...[
              const SizedBox(height: 14),
              _EngagementStatRow(
                scansLeft: scansLeft,
                streak: streak,
                loyaltyDays: loyaltyDays,
                isPremium: isPremium,
              ),
            ],
            if (isPremium) ...[
              const SizedBox(height: 14),
              Divider(color: theme.border.withValues(alpha: .6), height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.verified_rounded, size: 15, color: theme.premium),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Tout Fakt est débloqué, sans limite.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: theme.muted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 14),
              Divider(color: theme.border.withValues(alpha: .6), height: 1),
              const SizedBox(height: 10),
              Text(
                'Gratuit : 3 scans et 1 lettre par mois. '
                'Premium : tout en illimité + surveillance des prix.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: theme.muted,
                  height: 1.35,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: onPremium,
                icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                label: const Text('Passer à Premium'),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.premium,
                  foregroundColor: theme.onPremium,
                  minimumSize: const Size.fromHeight(44),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({required this.isPremium, required this.accent});

  final bool isPremium;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 58,
          height: 58,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: .6),
                accent.withValues(alpha: .12),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.surfaceLow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const FaktLogo(size: 40),
          ),
        ),
        if (isPremium)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [theme.premium, theme.premium.withValues(alpha: .7)],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: theme.surface, width: 2),
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                size: 12,
                color: theme.onPremium,
              ),
            ),
          ),
      ],
    );
  }
}

class _PlanPill extends StatelessWidget {
  const _PlanPill({required this.isPremium});

  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    if (isPremium) {
      return const PremiumBadge(compact: true, glow: true);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: theme.surfaceTop,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        'GRATUIT',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: theme.muted,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _EngagementStatRow extends StatelessWidget {
  const _EngagementStatRow({
    required this.scansLeft,
    required this.streak,
    required this.loyaltyDays,
    required this.isPremium,
  });

  final int? scansLeft;
  final int streak;
  final int loyaltyDays;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final scans = scansLeft;
    final stats = <(IconData, String, Color)>[
      if (scans != null)
        (
          Icons.document_scanner_outlined,
          isPremium
              ? 'scans illimités'
              : scans < 0
              ? 'scans —'
              : '$scans scan${scans > 1 ? 's' : ''} restant${scans > 1 ? 's' : ''}',
          theme.premium,
        ),
      if (streak > 0)
        (
          Icons.local_fire_department_rounded,
          '$streak jour${streak > 1 ? 's' : ''} de série',
          theme.warning,
        ),
      if (loyaltyDays > 0)
        (
          Icons.calendar_month_outlined,
          'membre depuis $loyaltyDays j',
          theme.primary,
        ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (icon, label, color) in stats)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: color.withValues(alpha: .25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: theme.textSoft,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.onTap,
    this.busy = false,
    this.titleStyle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool busy;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    final enabled = onTap != null;
    final disabled = !enabled && !busy;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Pressable(
        onTap: enabled ? onTap : null,
        scale: .97,
        borderRadius: BorderRadius.circular(AppRadius.md),
        semanticLabel: title,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12),
          child: Row(
            children: [
              _SettingsIcon(icon: icon, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: (titleStyle ?? textTheme.titleMedium)?.copyWith(
                        color: disabled ? theme.muted : null,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: disabled ? theme.muted2 : theme.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (busy)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    strokeCap: StrokeCap.round,
                    color: color,
                  ),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: disabled ? theme.muted2 : theme.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DangerZone extends StatelessWidget {
  const _DangerZone({required this.onDeleteAccount, this.busy = false});

  final VoidCallback? onDeleteAccount;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpace.sm),
          child: Text(
            'Zone sensible'.toUpperCase(),
            style: TextStyle(
              color: theme.danger.withValues(alpha: .85),
              fontSize: theme.type.caption,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
        ),
        FaktCard(
          tone: FaktCardTone.danger,
          radius: 18,
          padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
          child: _SettingsTile(
            icon: Icons.delete_forever_rounded,
            color: AppColors.danger,
            title: 'Supprimer mon compte',
            subtitle: 'Efface définitivement toutes tes données.',
            titleStyle: textTheme.titleMedium?.copyWith(
              color: theme.danger,
              fontWeight: FontWeight.w700,
            ),
            busy: busy,
            onTap: onDeleteAccount,
          ),
        ),
      ],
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
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: .18), color.withValues(alpha: .04)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Icon(icon, color: color, size: 19),
    );
  }
}
