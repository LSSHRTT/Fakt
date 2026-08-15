import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/reveal.dart';

/// Onglet Profil (v9 — « verre iOS ») : UNE carte « membre » héros + listes
/// groupées, tous en **verre dépoli** ([_GlassPane]) — l'aura de marque du
/// fond ([FaktBackground]) filtre à travers, comme les panneaux d'iOS
/// (Control Center, Apple Music). Thème et palette inchangés : l'effet est
/// dans le matériau, pas la couleur. L'app étant iOS-only, on adopte
/// franchement ce langage Apple.
///
/// Contrats de tests préservés : e-mail affiché, « Passer à Premium » et
/// « Exporter mes données » visibles au premier frame, dialogue de
/// suppression protégé. Voir `settings_screen_test.dart`.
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
    // Carte « membre » (héros unique) → listes fonctionnelles.
    final sections = staggered(
      <Widget>[
        _MembershipHeroCard(
          email: widget.email,
          isPremium: widget.isPremium,
          onPremium: widget.onPremium,
          scansLeft: widget.scansLeft,
          streak: widget.streak,
          loyaltyDays: widget.loyaltyDays,
        ),
        // « Tes données » avant « Préférences » : l'export RGPD et la session
        // sont des sujets de confiance, pas des réglages secondaires.
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.xl),
          child: _GlassSettingsGroup(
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
          child: _GlassSettingsGroup(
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
        // Zone sensible : verre teinté danger + marge haute XXL pour clôturer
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

/// Panneau de verre dépoli (« frosted glass » iOS) : [BackdropFilter] +
/// surface FORTEMENT translucide (le fond passe à travers) + hairline
/// lumineuse + liseré supérieur (le « bord de verre » qui vend l'effet) +
/// ombre douce. Option [accent] : un blob flouté de la couleur d'accent est
/// posé SOUS le verre — à haute intensité, il colore tout le panneau comme
/// les panneaux teintés d'iOS.
///
/// Accessibilité : si `disableAnimations` / reduce-motion, le flou est
/// remplacé par une surface quasi opaque (même hiérarchie, aucun coût GPU).
class _GlassPane extends StatelessWidget {
  const _GlassPane({
    required this.child,
    this.radius = 24,
    this.tint,
    this.accent,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;

  /// Teinte posée SUR le flou (défaut : `surface` du thème).
  final Color? tint;

  /// Couleur du blob d'accent flouté sous le verre (optionnel).
  final Color? accent;

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final rr = BorderRadius.circular(radius);
    final base = tint ?? theme.surface;
    // Très translucide en verre, quasi opaque seulement en repli reduce-motion.
    final surfaceAlpha = reduceMotion ? (dark ? .92 : .95) : (dark ? .38 : .5);

    final pane = Container(
      decoration: BoxDecoration(
        color: base.withValues(alpha: surfaceAlpha),
        borderRadius: rr,
        border: Border.all(
          color: Colors.white.withValues(alpha: dark ? .16 : .45),
        ),
      ),
      padding: padding,
      child: child,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: rr,
        boxShadow: [
          BoxShadow(
            color: theme.canvas.withValues(alpha: dark ? .35 : .12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: rr,
        child: Stack(
          children: [
            // Blob d'accent sous le verre : plus grand et plus intense —
            // il colore le panneau entier à travers le flou.
            if (accent != null)
              Positioned(
                top: -60,
                right: -40,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent!.withValues(alpha: dark ? .55 : .35),
                          accent!.withValues(alpha: 0),
                        ],
                      ),
                    ),
                    child: const SizedBox.square(dimension: 220),
                  ),
                ),
              ),
            if (accent != null)
              Positioned(
                bottom: -70,
                left: -50,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent!.withValues(alpha: dark ? .30 : .18),
                          accent!.withValues(alpha: 0),
                        ],
                      ),
                    ),
                    child: const SizedBox.square(dimension: 190),
                  ),
                ),
              ),
            if (reduceMotion)
              pane
            else
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: pane,
              ),
            // Liseré supérieur : le bord de verre qui rend l'effet visible.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: radius + 22,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(radius)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: dark ? .09 : .22),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Liste groupée « inset » façon Réglages iOS, en verre dépoli : titre
/// eyebrow en retrait + carte [_GlassPane] avec séparateurs fins.
class _GlassSettingsGroup extends StatelessWidget {
  const _GlassSettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: AppSpace.sm),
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
        _GlassPane(
          radius: 18,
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
                      indent: 66,
                      endIndent: 16,
                      color: theme.border.withValues(alpha: .7),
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

/// Carte « membre » (héros unique de la page, v9) : UN seul bloc de verre
/// dépoli ([_GlassPane], blob d'accent flouté sous-jacent) qui fusionne
/// identité (avatar en anneau), plan actuel (pill) et engagement (chips).
/// Le gratuit y trouve l'action d'upgrade factuelle ; le Premium y lit son
/// statut. Composition & matériau > décoration.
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

    return _GlassPane(
      radius: 24,
      accent: accent,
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
              Divider(color: theme.border.withValues(alpha: .7), height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 15,
                    color: theme.premium,
                  ),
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
              Divider(color: theme.border.withValues(alpha: .7), height: 1),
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

/// Avatar de membre : mascotte dans un anneau dégradé (or si Premium) avec
/// pastille de statut Premium. Extrait pour la lisibilité de la carte mère.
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
          width: 62,
          height: 62,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: .7),
                accent.withValues(alpha: .15),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.surfaceLow,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const FaktLogo(size: 44),
          ),
        ),
        if (isPremium)
          Positioned(
            right: -5,
            top: -5,
            child: Container(
              width: 22,
              height: 22,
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
                border: Border.all(color: theme.surface, width: 2),
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                size: 13,
                color: theme.onPremium,
              ),
            ),
          ),
      ],
    );
  }
}

/// Pill du plan actuel — fait, pas de déco : « Gratuit » en neutre,
/// « Premium » en badge or.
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

/// Rangée de stats d'engagement (v7) : chips à largeur naturelle en Wrap
/// plutôt qu'une rangée à 3 colonnes égales — fini les libellés tronqués
/// (« 2 j de s… »), chaque repère porte son texte complet sur une ligne.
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
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: color.withValues(alpha: .30)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: color),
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

/// Groupe « Zone sensible » : même grammaire que [_GlassSettingsGroup] mais en
/// verre teinté danger (tint + blob rouge sous le flou) pour clôturer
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
        _GlassPane(
          radius: 18,
          tint: theme.danger.withValues(alpha: .4),
          accent: theme.danger,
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
