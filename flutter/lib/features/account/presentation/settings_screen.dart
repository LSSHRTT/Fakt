import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/premium_teaser.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/reveal.dart';

/// Onglet Profil (v5) : carte d'identité (mascotte + statut Premium + stats
/// d'engagement optionnelles), carte de conversion Premium pleine largeur
/// (bénéfices + prix d'ancrage + CTA doré), groupes par intention —
/// abonnement, préférences, données, zone sensible — et pied de page
/// confidentialité.
///
/// Les tuiles sont des surfaces Pressable (scale .97 + haptique) alignées sur
/// le reste de l'app ; la suppression (exigence Apple App Store + RGPD art.17)
/// reste enfermée dans une « Zone sensible » à bord danger et passe par une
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
    this.scansLeft,
    this.streak = 0,
    this.loyaltyDays = 0,
  });

  /// Mode tab : pas d'AppBar, header de marque inline (cohérent avec les
  /// autres onglets). La barre de navigation basse reste visible.
  final bool embedded;

  /// Action affichée à droite du header de marque (icône `notifications`
  /// par défaut quand le tab Profil est actif).
  final VoidCallback? onNotificationsAction;

  /// Statut d'abonnement : remplace l'upsell par un statut doré quand actif.
  final bool isPremium;

  /// Scans restants ce mois-ci. `null` = quota inconnu → stat masquée.
  /// Ignoré visuellement si [isPremium] (« illimités »).
  final int? scansLeft;

  /// Jours consécutifs d'utilisation (série). 0 = stat masquée.
  final int streak;

  /// Ancienneté du compte en jours (« membre depuis N j »). 0 = masquée.
  final int loyaltyDays;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// Quelle action est en cours — cible le spinner 18 px dans la tuile
/// concernée plutôt qu'une barre de progression globale.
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

    // Sections révélées en cascade (~45 ms de décalage, cf. reveal.dart).
    final sections = staggered(
      <Widget>[
        _ProfileCard(
          email: widget.email,
          isPremium: widget.isPremium,
          onPremium: widget.onPremium,
          scansLeft: widget.scansLeft,
          streak: widget.streak,
          loyaltyDays: widget.loyaltyDays,
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.xl),
          child: FaktSettingsGroup(
            title: 'MyFakt+',
            children: [
              if (!widget.isPremium)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
                  child: PremiumTeaserCard(
                    // Le titre porte « Passer à Premium » : c'est le point
                    // d'entrée conversion principal du profil. Format
                    // bandeau pour préserver la compacité de la page.
                    compact: true,
                    showPrice: false,
                    headline: 'Passer à Premium',
                    subtitle: 'Scans illimités, alertes prix, historique '
                        'complet. 1,66 €/mois en annuel, 7 jours offerts.',
                    onTap: widget.onPremium ?? () {},
                  ),
                ),
              _SettingsTile(
                icon: Icons.card_giftcard_rounded,
                color: AppColors.accent2,
                title: 'Parrainer un ami',
                subtitle: '30 jours de Premium offerts pour vous deux.',
                onTap: widget.onReferral,
              ),
            ],
          ),
        ),
        // « Tes données » avant « Préférences » : l'export RGPD et la session
        // sont des sujets de confiance, pas des réglages secondaires.
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.xl),
          child: FaktSettingsGroup(
            title: 'Tes données',
            children: [
              _SettingsTile(
                icon: Icons.download_rounded,
                color: AppColors.accent,
                title: 'Exporter mes données',
                subtitle: 'Télécharge une copie (JSON) de tes données.',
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
          padding: const EdgeInsets.only(top: AppSpace.xl),
          child: FaktSettingsGroup(
            title: 'Préférences',
            children: [
              if (widget.onThemeModeChanged != null)
                _SettingsTile(
                  icon: Icons.brightness_6_rounded,
                  color: AppColors.accent2,
                  title: 'Thème',
                  subtitle: _themeLabel(_selectedTheme),
                  onTap: () => _selectTheme(context),
                ),
              _SettingsTile(
                icon: Icons.notifications_none_rounded,
                color: AppColors.info,
                title: 'Notifications',
                subtitle: 'Rappels quotidiens et alertes de prix.',
                onTap: widget.onNotifications,
              ),
            ],
          ),
        ),
        // Zone sensible : bord danger (.45) + marge haute XXL pour clôturer
        // visuellement l'action irréversible.
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.xxl),
          child: _DangerZone(
            busy: _busy && _busyAction == _BusyAction.delete,
            onDeleteAccount: _busy ? null : _confirmDelete,
          ),
        ),
      ],
      step: const Duration(milliseconds: 45),
    );

    final body = ListView(
      // Cache généreux : la page est courte, tout est toujours construit —
      // les actions compétentes (dont la « Zone sensible » en pied) restent
      // trouvables via ensureVisible quel que soit le viewport.
      cacheExtent: 1200,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 132),
      children: [
        ...sections,
        const SizedBox(height: 20),
        Text(
          'Tes données restent privées, chiffrées et supprimables à tout moment.',
          textAlign: TextAlign.center,
          style: textTheme.labelMedium?.copyWith(color: theme.muted2),
        ),
        const SizedBox(height: 24),
      ],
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

/// Carte profil : mascotte en avatar, identité, statut Premium et — quand ils
/// sont fournis — une rangée compacte de stats d'engagement calquée sur le
/// hero de l'accueil. Sans abonnement, elle porte le CTA de conversion doré.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.email,
    required this.isPremium,
    this.onPremium,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // Anneau dégradé autour de la mascotte : l'identité a un
                  // vrai cartouche, teinté or si Premium.
                  Container(
                    width: 66,
                    height: 66,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          (isPremium ? theme.premium : theme.primary)
                              .withValues(alpha: .7),
                          (isPremium ? theme.premium : theme.primary)
                              .withValues(alpha: .15),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.surfaceLow,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const FaktLogo(size: 48),
                    ),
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
                                style: textTheme.labelSmall?.copyWith(
                                  color: theme.premium,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0,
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
          if (showStats) ...[
            const SizedBox(height: AppSpace.lg),
            _EngagementStatRow(
              scansLeft: scansLeft,
              streak: streak,
              loyaltyDays: loyaltyDays,
              isPremium: isPremium,
            ),
          ],
        ],
      ),
    );
  }
}

/// Rangée compacte de stats d'engagement — même langage visuel que le hero
/// de l'accueil : pilules sur surfaceLow .5, rayon 16, séparateurs hairline.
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
    final textTheme = Theme.of(context).textTheme;
    // Copie locale : promotion non-nulle fiable même si scansLeft == null
    // (la rangée peut n'être activée que par streak / loyaltyDays).
    final scans = scansLeft;
    final stats = <(IconData, String, Color)>[
      if (scans != null)
        (
          Icons.document_scanner_outlined,
          isPremium
              ? 'illimités'
              : scans < 0
                  ? '—'
                  : '$scans restants',
          theme.premium,
        ),
      if (streak > 0)
        (
          Icons.local_fire_department_rounded,
          '$streak j de série',
          theme.warning,
        ),
      if (loyaltyDays > 0)
        (
          Icons.calendar_month_outlined,
          'membre depuis $loyaltyDays j',
          theme.primary,
        ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        color: theme.surfaceLow.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 26,
                  alignment: Alignment.center,
                  child: VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: theme.border,
                  ),
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  Icon(stats[i].$1, size: 17, color: stats[i].$3),
                  const SizedBox(height: 5),
                  Text(
                    stats[i].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.labelMedium?.copyWith(
                      color: theme.textSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tuile de réglage : Pressable (scale .97 + haptique + focus clavier),
/// icône costaud, chevron en slot trailing — remplacé par un spinner 18 px
/// quand l'action de cette tuile est en cours.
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
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Pressable(
        onTap: enabled ? onTap : null,
        scale: .97,
        borderRadius: BorderRadius.circular(AppRadius.md),
        semanticLabel: title,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 13),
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

/// Groupe « Zone sensible » : même grammaire que [FaktSettingsGroup] mais la
/// carte passe en [FaktCardTone.danger] (bord .45 + halo) pour clôturer
/// visuellement l'action irréversible de suppression de compte.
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
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: .22),
            color.withValues(alpha: .05),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: .32)),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
