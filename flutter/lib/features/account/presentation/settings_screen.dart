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
      const FaktSectionHeader(index: '01', title: 'Abonnement'),
      const SizedBox(height: AppSpace.sm),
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
          index: '02',
          title: 'Données & compte',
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
          index: '03',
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
        backgroundColor: theme.canvas,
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
                      child: const FaktScreenHeader(
                        eyebrow: 'Réglages',
                        title: 'Ton',
                        emphasis: 'compte',
                        subtitle: 'Abonnement, données et préférences.',
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      AppSpace.sm,
                      horizontal,
                      // Dégage la barre de navigation flottante.
                      144,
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
      body: body,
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
                title: Text('Apparence'),
                subtitle: Text(
                  'Nuit : fond encre, surfaces en verre. '
                  'Brume : fond papier, surfaces pleines. '
                  'Le changement est appliqué immédiatement.',
                ),
              ),
              for (final mode in ThemeMode.values)
                RadioListTile<ThemeMode>(
                  value: mode,
                  title: Text(_themeLabel(mode)),
                  subtitle: Text(_themeHint(mode)),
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

  /// Les deux directions de la v6, sous leurs noms de produit (cf. docs/13).
  static String _themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'Brume',
    ThemeMode.dark => 'Nuit',
    ThemeMode.system => 'Système',
  };

  static String _themeHint(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'Fond papier, lumière du jour',
    ThemeMode.dark => 'Fond encre, nappes colorées',
    ThemeMode.system => 'Suit le réglage de l’appareil',
  };
}

/// Groupe de réglages — section numérotée du bordereau.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.index,
    required this.title,
    required this.children,
  });

  final String index;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FaktSectionHeader(index: index, title: title),
        const SizedBox(height: AppSpace.xs),
        FaktCard(
          padding: EdgeInsets.zero,
          radius: AppRadius.xs,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.xs),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i != children.length - 1)
                    Divider(
                      indent: 62,
                      endIndent: 12,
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
      radius: AppRadius.xs,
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
                        style: context.serif(size: 19, height: 1.1),
                      ),
                      if (email != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          email!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.mono(
                            size: 10,
                            color: theme.muted,
                            letterSpacing: .02,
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
              FaktButton(
                label: 'Passer à Premium',
                tone: FaktButtonTone.premium,
                onPressed: onPremium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Sceau du compte : la marque du document, jamais un avatar dégradé.
class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({required this.isPremium, required this.accent});

  final bool isPremium;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return FaktMark(size: 44, tone: isPremium ? accent : null);
  }
}

class _PlanPill extends StatelessWidget {
  const _PlanPill({required this.isPremium});

  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    if (isPremium) return const PremiumBadge(compact: true);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: theme.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        'GRATUIT',
        style: context.mono(
          size: 8.5,
          weight: FontWeight.w700,
          caps: true,
          color: theme.muted,
          height: 1,
        ),
      ),
    );
  }
}

/// Repères d'engagement imprimés : une valeur au-dessus de son libellé, séparés
/// par un filet vertical. Plus de pastilles colorées.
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
    final stats = <(String, String)>[
      if (scans != null)
        (
          isPremium ? '∞' : (scans < 0 ? '—' : '$scans'),
          isPremium ? 'scans' : 'scans restants',
        ),
      if (streak > 0) ('$streak j', 'série'),
      if (loyaltyDays > 0) ('$loyaltyDays j', 'membre'),
    ];
    if (stats.isEmpty) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stats.length; i++) ...[
          if (i > 0) Container(width: 1, height: 28, color: theme.border),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    stats[i].$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.mono(size: 13, weight: FontWeight.w500),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    stats[i].$2.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.mono(
                      size: 8.5,
                      caps: true,
                      color: theme.muted,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.mono(
                          size: 9.5,
                          caps: true,
                          color: disabled ? theme.muted2 : theme.muted,
                          height: 1.35,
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
                Text(
                  '→',
                  style: context.mono(
                    size: 13,
                    color: disabled ? theme.muted2 : theme.muted,
                  ),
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
        const FaktSectionHeader(index: '04', title: 'Zone sensible'),
        const SizedBox(height: AppSpace.xs),
        FaktCard(
          tone: FaktCardTone.danger,
          radius: AppRadius.xs,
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
    final theme = context.faktTheme;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color.withValues(alpha: theme.isDark ? .10 : .05),
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: color.withValues(alpha: .30)),
      ),
      child: Icon(icon, color: color, size: 17),
    );
  }
}
