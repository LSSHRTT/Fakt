import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/premium_teaser.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/reveal.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/dashboard_repository.dart';
import '../domain/spending_summary.dart';

/// Accueil de Fakt (v5) : une hiérarchie en trois temps —
/// 1. le hero économie (le chiffre qui compte, dans sa carte signature, avec
///    le geste principal « Scanner » intégré — le chemin le plus court vers
///    la valeur reste collé à la preuve de valeur),
/// 2. les gestes secondaires (alertes, partage),
/// 3. le détail (dépenses par catégorie) puis l'ancre de conversion Premium.
///
/// Avancées de design :
/// - une chorégraphie d'entrée en quatre temps (30 → 165 ms, via `staggered`),
/// - un état de chargement honnête (skeletons, jamais de « 0 € » fictif),
/// - une typo hero à deux niveaux + chiffres tabulaires sur les dépenses,
/// - un teaser Premium contextualisé (prix d'ancrage, bénéfices, CTA doré).
///
/// `embedded` permet au shell de fournir la navigation basse sans empiler
/// deux Scaffold.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onGoPremium,
    this.embedded = false,
    this.summary,
    this.isPremium = false,
    this.scansLeft = -1,
    this.loyaltyDays = 0,
    this.onRefresh,
    this.onAlerts,
    this.alertCount = 0,
    this.streak = 0,
    this.onShare,
  });

  final DashboardSummary? summary;
  final VoidCallback onScan;
  final VoidCallback onGoPremium;
  final bool embedded;
  final bool isPremium;
  final int scansLeft;
  final int loyaltyDays;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onAlerts;
  final int alertCount;
  final int streak;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final shell = _content(context);
    if (embedded) {
      return SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            _brandHeader(context),
            Expanded(child: shell),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: _brandHeader(context),
      ),
      body: shell,
      // Hors shell (mode standalone) : le CTA scan reste visible dans la
      // nav flottante — le shell embarqué fournit déjà le FAB central.
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _ScanFloatingButton(onPressed: onScan),
    );
  }

  Widget _brandHeader(BuildContext context) {
    final theme = context.faktTheme;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 16, 0),
        child: Row(
          children: [
            Text(
              'Fakt.',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 22,
                color: theme.text,
                letterSpacing: -.3,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isPremium) ...[
              const SizedBox(width: 10),
              const PremiumBadge(compact: true),
            ],
            const Spacer(),
            if (onAlerts != null)
              _HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                badge: alertCount,
                tooltip: 'Surveillance des prix',
                onTap: onAlerts!,
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final theme = context.faktTheme;
    // Chargement honnête : sans données, le hero devient skeletons —
    // on n'invente jamais un « 0 € · 0 factures ».
    final loading = summary == null;
    final savings = (summary?.totalSavings ?? 0).round();
    final bills = summary?.billCount ?? 0;
    final firstName = summary?.firstName ?? 'toi';
    final spending = summary?.spending.byCategory ?? const [];
    return FaktBackground(
      tone: FaktBackgroundTone.brand,
      child: RefreshIndicator(
        onRefresh: onRefresh ?? () async {},
        color: theme.primary,
        backgroundColor: theme.surface,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 8, 20, embedded ? 132 : 32),
          // Chorégraphie d'entrée en quatre temps (défauts staggered :
          // départ 30 ms, pas 45 ms) — eyebrow/hero 30, actions 75,
          // dépenses 120, ancre Premium 165.
          children: staggered([
            // 1 — La une éditoriale : date + carte signature.
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _DateEyebrow(),
                const SizedBox(height: 14),
                if (loading)
                  _HeroSkeleton(firstName: firstName)
                else
                  _SavingsHeroCard(
                    firstName: firstName,
                    savings: savings,
                    bills: bills,
                    streak: streak,
                    scansLeft: scansLeft,
                    loyaltyDays: loyaltyDays,
                    isPremium: isPremium,
                    onScan: onScan,
                  ),
              ],
            ),
            // 2 — Réassurance confidentialité collée au geste principal :
            // la promesse de confidentialité se lit au point de décision
            // (scan), pas enfouie en pied de page.
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: Text(
                  'Données privées, chiffrées, supprimables à tout moment.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: theme.muted2,
                  ),
                ),
              ),
            ),
            // 3 — Les gestes secondaires (le scan vit dans le hero).
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _QuickActions(
                onAlerts: onAlerts,
                alertCount: alertCount,
                onShare: onShare,
                bills: bills,
              ),
            ),
            // 4 — Le détail : dépenses annualisées par catégorie.
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionTitle(
                    'Dépenses annualisées',
                    hint: spending.isEmpty ? 'Bientôt alimenté par tes scans' : null,
                  ),
                  const SizedBox(height: 12),
                  if (spending.isEmpty)
                    _SpendingEmpty(onScan: onScan)
                  else
                    ..._spendingRows(spending),
                ],
              ),
            ),
            // 5 — L'ancre conversion (couronne la page).
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Column(
                children: [
                  if (!isPremium)
                    PremiumTeaserCard(
                      headline: 'Ne laisse plus filer tes économies',
                      subtitle:
                          'Fakt veille sur tous tes contrats et te prévient '
                          'dès qu’un prix bouge.',
                      onTap: onGoPremium,
                    ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  List<Widget> _spendingRows(List<CategorySpending> spending) {
    final max = spending
        .map((e) => e.annualizedEstimate)
        .fold<double>(0, (a, b) => a > b ? a : b);
    return spending.take(4).map((e) {
      final ratio = max > 0
          ? (e.annualizedEstimate / max).clamp(0.04, 1.0).toDouble()
          : 0.1;
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: _SpendingRow(
          style: _spendingStyle(e.category),
          annual: e.annualizedEstimate,
          ratio: ratio,
        ),
      );
    }).toList();
  }
}

/// Les clés de `SpendingSummary` suivent le schéma SQL (`energie_electricite`)
/// alors que `BillCategoryStyle` indexe les catégories métier (`electricite`) :
/// petit pont de traduction, sans invention.
BillCategoryStyle _spendingStyle(String key) => BillCategoryStyle.fromKey(
      switch (key) {
        'energie_electricite' => 'electricite',
        'energie_gaz' => 'gaz',
        _ => key,
      },
    );

/// Coque signature du hero : halo émeraude, hairline teintée, glow bas.
/// Partagée par la carte chargée et son état skeleton (transition douce).
BoxDecoration _heroShellDecoration(FaktTheme theme) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          theme.primary.withValues(alpha: .10),
          theme.surface.withValues(alpha: .0),
          theme.surface,
        ],
        stops: const [0, .45, 1],
      ),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: theme.primary.withValues(alpha: .28)),
      boxShadow: [
        BoxShadow(
          color: theme.primary.withValues(alpha: .10),
          blurRadius: 30,
          spreadRadius: -10,
          offset: const Offset(0, 14),
        ),
      ],
    );

// ============================================================================
// Composants éditoriaux v5.
// ============================================================================

/// Bouton icône du header : pression unifiée (Pressable, échelle .94) tout
/// en préservant le contrat sémantique `Semantics(button:, label:)`.
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.badge = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        scale: .94,
        borderRadius: BorderRadius.circular(999),
        semanticLabel: tooltip,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: theme.border, width: 1),
          ),
          alignment: Alignment.center,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: 18, color: theme.textSoft),
              if (badge > 0)
                Positioned(
                  top: -4,
                  right: -6,
                  child: _AlertBadge(count: badge),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Badge d'alertes : compte exact en chiffres, micro-pulse one-shot
/// (1 → 1.12 → 1, 240 ms, transform uniquement) quand le compteur passe
/// de 0 à >0. Borné, isolé (RepaintBoundary), désactivé si reduce-motion.
class _AlertBadge extends StatefulWidget {
  const _AlertBadge({required this.count});
  final int count;

  @override
  State<_AlertBadge> createState() => _AlertBadgeState();
}

class _AlertBadgeState extends State<_AlertBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(begin: 1, end: 1.12)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.12, end: 1)
          .chain(CurveTween(curve: Curves.easeInOutCubic)),
      weight: 1,
    ),
  ]).animate(_pulse);

  @override
  void didUpdateWidget(covariant _AlertBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Un seul signal : la transition « rien à voir » → « des alertes ».
    if (widget.count > 0 && oldWidget.count == 0) {
      final reduceMotion =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (!reduceMotion) _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return RepaintBoundary(
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: theme.danger,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            widget.count > 9 ? '9+' : '${widget.count}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontSize: 9,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _DateEyebrow extends StatelessWidget {
  const _DateEyebrow();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final now = DateTime.now();
    final months = [
      'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
    ];
    return Text(
      '${months[now.month - 1]} ${now.year}',
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: theme.muted2,
        letterSpacing: 1.6,
      ),
    );
  }
}

/// Hero économie : carte signature avec halo émeraude, salutation éditoriale,
/// chiffre monumental (le seul de l'écran), sous-titre à deux niveaux,
/// repères compacts et — nouveauté v5 — le geste principal « Scanner une
/// facture » intégré à la carte : la preuve de valeur et l'action qui la
/// prolonge sont voisines, sans détour par la barre d'actions.
class _SavingsHeroCard extends StatelessWidget {
  const _SavingsHeroCard({
    required this.firstName,
    required this.savings,
    required this.bills,
    required this.streak,
    required this.scansLeft,
    required this.loyaltyDays,
    required this.isPremium,
    required this.onScan,
  });

  final String firstName;
  final int savings;
  final int bills;
  final int streak;
  final int scansLeft;
  final int loyaltyDays;
  final bool isPremium;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      decoration: _heroShellDecoration(theme),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // Halos d'ambiance confinés à la carte (profondeur, pure déco).
            Positioned(
              top: -50,
              right: -40,
              child: _HeroHalo(color: theme.primary, size: 170, alpha: .16),
            ),
            Positioned(
              bottom: -60,
              left: -50,
              child: _HeroHalo(color: theme.premium, size: 140, alpha: .08),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _GreetingLine(firstName: firstName)),
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: FaktMascot(size: 30),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Compteur animé : le chiffre « monte » vers la valeur
                  // réelle — célébration discrète de la preuve de valeur.
                  Center(child: _CountUpHero(value: savings)),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      '€ sur l’année',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.textSoft,
                        letterSpacing: .2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Center(
                    child: Text(
                      '$bills factures analysées',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: theme.muted2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _HeroStatRow(
                    bills: bills,
                    streak: streak,
                    scansLeft: scansLeft,
                    loyaltyDays: loyaltyDays,
                    isPremium: isPremium,
                  ),
                  const SizedBox(height: 16),
                  _HeroScanCta(
                    onPressed: onScan,
                    scansLeft: scansLeft,
                    isPremium: isPremium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chiffre monumental animé : montée 0 → valeur (650 ms, easeOutCubic,
/// coupée si reduce-motion). Borne courte : le test hero (pump 1 s) voit
/// toujours la valeur finale.
class _CountUpHero extends StatelessWidget {
  const _CountUpHero({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return FaktHeroNumber(value: '$value', size: 88);
    }
    return RepaintBoundary(
      child: TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: value),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => FaktHeroNumber(value: '$v', size: 88),
      ),
    );
  }
}

/// Disque radial décoratif du hero (ambiance 3D douce, jamais interactif).
class _HeroHalo extends StatelessWidget {
  const _HeroHalo({
    required this.color,
    required this.size,
    required this.alpha,
  });

  final Color color;
  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
        child: SizedBox.square(dimension: size),
      ),
    );
  }
}

/// CTA scan intégré au hero : grande pill émeraude haloée, avec rappel doux
/// du quota gratuit sous le bouton (urgence honnête, jamais de culpabilisation).
class _HeroScanCta extends StatelessWidget {
  const _HeroScanCta({
    required this.onPressed,
    required this.scansLeft,
    required this.isPremium,
  });

  final VoidCallback onPressed;
  final int scansLeft;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final showQuota = !isPremium && scansLeft >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: 'Scanner une facture',
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              boxShadow: [
                BoxShadow(
                  color: theme.primary.withValues(alpha: .38),
                  blurRadius: 24,
                  spreadRadius: -6,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.document_scanner_outlined, size: 20),
              label: const Text('Scanner une facture'),
              style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.onPrimary,
                minimumSize: const Size.fromHeight(54),
                textStyle: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
        ),
        if (showQuota) ...[
          const SizedBox(height: 8),
          Center(
            child: Text(
              scansLeft > 0
                  ? 'Il te reste $scansLeft scan${scansLeft > 1 ? 's' : ''} '
                      'gratuit${scansLeft > 1 ? 's' : ''} ce mois-ci'
                  : 'Quota du mois épuisé — Premium débloque les scans',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scansLeft > 0 ? theme.muted : theme.warning,
                letterSpacing: .1,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Hero en chargement : même coque signature, salutation conservée (elle
/// n'invente rien), le reste attend les données réelles en skeletons —
/// chiffre, sous-titre, repères et CTA, calqués sur la carte chargée.
class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton({required this.firstName});
  final String firstName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      decoration: _heroShellDecoration(context.faktTheme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GreetingLine(firstName: firstName),
          const SizedBox(height: 24),
          const Center(
            child: Skeleton(
              width: 176,
              height: 82,
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
          ),
          const SizedBox(height: 18),
          const Center(child: Skeleton(width: 190, height: 12)),
          const SizedBox(height: 18),
          const Skeleton(height: 56),
          const SizedBox(height: 16),
          const Skeleton(
            height: 54,
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
          ),
        ],
      ),
    );
  }
}

class _GreetingLine extends StatelessWidget {
  const _GreetingLine({required this.firstName});
  final String firstName;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Text.rich(
      TextSpan(
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: theme.text,
          fontSize: 22,
          height: 1.22,
        ),
        children: [
          TextSpan(text: 'Bonjour $firstName, vous avez '),
          TextSpan(
            text: 'économisé',
            style: TextStyle(
              fontStyle: FontStyle.italic,
              color: theme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const TextSpan(text: '.'),
        ],
      ),
    );
  }
}

/// Repères du hero : factures, série, puis scans — ou fidélité pour les
/// membres Premium (« illimités » n'apporterait rien), complétée en 4e
/// repère sur écran large quand le slot scans reste visible.
class _HeroStatRow extends StatelessWidget {
  const _HeroStatRow({
    required this.bills,
    required this.streak,
    required this.scansLeft,
    required this.loyaltyDays,
    required this.isPremium,
  });

  final int bills;
  final int streak;
  final int scansLeft;
  final int loyaltyDays;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scanLabel = isPremium
            ? 'illimités'
            : scansLeft < 0
                ? '—'
                : '$scansLeft restants';
        final loyaltyLabel = 'membre depuis $loyaltyDays j';
        final loyaltyInSlot = isPremium && loyaltyDays > 0;
        final stats = <(IconData, String, Color)>[
          (Icons.receipt_long_rounded, '$bills factures', theme.primary),
          if (streak > 0)
            (
              Icons.local_fire_department_rounded,
              '$streak j de série',
              theme.warning,
            ),
          if (loyaltyInSlot)
            (Icons.loyalty_rounded, loyaltyLabel, theme.premium)
          else
            (Icons.document_scanner_outlined, scanLabel, theme.premium),
          if (!loyaltyInSlot && loyaltyDays > 0 && constraints.maxWidth >= 460)
            (Icons.loyalty_rounded, loyaltyLabel, theme.premium),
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
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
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
      },
    );
  }
}

/// Gestes secondaires : alertes (avec badge) + partage. Le scan, geste
/// principal, a rejoint le hero (voir _HeroScanCta).
class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onAlerts,
    required this.onShare,
    required this.alertCount,
    required this.bills,
  });

  final VoidCallback? onAlerts;
  final VoidCallback? onShare;
  final int alertCount;
  final int bills;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionChip(
            icon: Icons.notifications_none_rounded,
            label: 'Alertes',
            badge: alertCount,
            color: context.faktTheme.info,
            onTap: onAlerts,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionChip(
            icon: Icons.ios_share_rounded,
            label: 'Partager',
            badge: 0,
            color: context.faktTheme.primary,
            onTap: bills > 0 ? onShare : null,
          ),
        ),
      ],
    );
  }
}

/// Chip d'action rapide. Deux états visuellement tranchés : actif (surface,
/// hairline forte, icône teintée, Pressable) vs désactivé (opacité .6,
/// hairline douce, fond bas) — la disponibilité se lit d'un coup d'œil.
class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.badge,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final int badge;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final enabled = onTap != null;
    return Pressable(
      onTap: onTap,
      scale: .97,
      borderRadius: BorderRadius.circular(AppRadius.md),
      semanticLabel: label,
      child: Opacity(
        opacity: enabled ? 1 : .6,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: enabled ? theme.surface : theme.surfaceLow,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: enabled ? theme.borderStrong : theme.border,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                      child: Icon(
                        icon,
                        size: 16,
                        color: enabled ? color : theme.muted2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style:
                          Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: enabled ? theme.text : theme.muted2,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                    ),
                  ],
                ),
              ),
              // Point discret (le compte exact vit sur la cloche du header).
              if (badge > 0)
                Positioned(
                  top: 9,
                  right: 12,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: theme.danger,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.surface, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.hint});
  final String title;
  final String? hint;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 14,
          height: 3,
          margin: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
            color: theme.primary,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: theme.muted,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (hint != null)
          Text(
            hint!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: theme.muted2,
            ),
          ),
      ],
    );
  }
}

/// Ligne de dépense annualisée : avatar coloré de la catégorie (repère
/// visuel immédiat), montant en chiffres tabulaires, suffixe « / an » en
/// muted, barre animée isolée dans son RepaintBoundary.
class _SpendingRow extends StatelessWidget {
  const _SpendingRow({
    required this.style,
    required this.annual,
    required this.ratio,
  });
  final BillCategoryStyle style;
  final double annual;
  final double ratio;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final annualText = annual >= 1000
        ? '${(annual / 1000).toStringAsFixed(1)} k€'
        : '${annual.toStringAsFixed(0)} €';
    Widget fill(double factor) => FractionallySizedBox(
          widthFactor: factor,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                style.color,
                style.color.withValues(alpha: .6),
              ]),
            ),
          ),
        );
    return Row(
      children: [
        style.avatar(size: 38),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      style.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: theme.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  FaktMoneyText(
                    annualText,
                    suffix: '/ an',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.text,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Barre animée : repaint confiné, la liste ne re-peint jamais.
              RepaintBoundary(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 6,
                    color: theme.surfaceLow,
                    alignment: Alignment.centerLeft,
                    child: reduceMotion
                        ? fill(ratio)
                        : TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: ratio),
                            duration: AppMotion.slow,
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) => fill(value),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpendingEmpty extends StatelessWidget {
  const _SpendingEmpty({required this.onScan});
  final VoidCallback onScan;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Pressable(
        onTap: onScan,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                theme.primary.withValues(alpha: .12),
                theme.primary.withValues(alpha: .04),
              ],
            ),
            border: Border.all(color: theme.primary.withValues(alpha: .30)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.document_scanner_rounded,
                  color: theme.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Scanne ta première facture pour commencer.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: theme.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.primary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bouton scan flottant (mode standalone, hors shell) : pill menthe, même
/// signature que le FAB du shell.
class _ScanFloatingButton extends StatelessWidget {
  const _ScanFloatingButton({required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Semantics(
      button: true,
      label: 'Scanner une facture',
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.document_scanner_outlined, size: 20),
        label: const Text('Scan'),
        style: FilledButton.styleFrom(
          backgroundColor: theme.primary,
          foregroundColor: theme.onPrimary,
          minimumSize: const Size(112, 56),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),
    );
  }
}
