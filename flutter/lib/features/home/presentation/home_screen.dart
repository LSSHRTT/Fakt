import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/core/widgets/fakt_brand.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/core/widgets/reveal.dart';
import 'package:fakt/core/widgets/skeleton.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';

/// Accueil Fakt — registre financier, refonte 2026.
///
/// Hiérarchie :
/// 1. Header compact : logo + wordmark + badge statut + cloche alertes.
/// 2. KPI hero : économies annuelles en displayLarge tabulaire, compteur
///    animé (odometer) désactivable via `disableAnimations`.
/// 3. Dépenses annualisées par catégorie : barres horizontales
///    proportionnelles animées (AnimatedContainer, easeOutCubic).
/// 4. Teaser premium sobre (si non-premium).
/// 5. Footer confidentialité.
///
/// Aucun effet gratuit : pas de glassmorphism, pas de glow, pas de
/// gradient. Ombres ≤ 0.08, hairlines, tokens AppSpace/AppRadius.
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
    this.loadFailed = false,
    this.loadError,
    this.appVersion = '',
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
  final bool loadFailed;
  final String? loadError;
  final String appVersion;

  @override
  Widget build(BuildContext context) {
    // Structure v2 : le header flotte EN OVERLAY au-dessus du contenu qui
    // défile dessous (plus de bande fixe qui coupe le scroll). Le hero
    // commence sous la barre d'état, pleine largeur.
    final header = _FloatingHeader(
      onAlerts: onAlerts,
      alertCount: alertCount,
      isPremium: isPremium,
    );
    final body = _content(context);

    if (embedded) {
      return Stack(
        children: [
          Positioned.fill(child: body),
          Positioned(top: 0, left: 0, right: 0, child: header),
        ],
      );
    }

    return Scaffold(
      backgroundColor: context.faktTheme.canvas,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: header,
      ),
      body: body,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _ScanFab(onPressed: onScan),
    );
  }

  Widget _content(BuildContext context) {
    final theme = context.faktTheme;
    final loading = summary == null;
    final savings = (summary?.totalSavings ?? 0).round();
    final bills = summary?.billCount ?? 0;
    final firstName = summary?.firstName ?? 'toi';
    final spending = summary?.spending.byCategory ?? const [];

    // En mode embedded, le header flotte en overlay : il faut réserver
    // sa hauteur (56 px) + la safe area top pour que le contenu ne passe
    // pas dessous et que le scroll ne le fasse pas « sortir » de l'écran.
    final topPadding = embedded
        ? MediaQuery.paddingOf(context).top + 56 + AppSpace.sm
        : AppSpace.md;
    return RefreshIndicator(
      onRefresh: onRefresh ?? () async {},
      color: theme.primary,
      backgroundColor: theme.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpace.lg,
          topPadding,
          AppSpace.lg,
          embedded ? 120 : AppSpace.xxl,
        ),
        children: staggered([
          // ── KPI hero ───────────────────────────────────────────────────
          if (loading)
            loadFailed
                ? _ErrorCard(
                    onRetry: onRefresh,
                    detail: loadError,
                    version: appVersion,
                  )
                : _HeroSkeleton(version: appVersion)
          else
            _SavingsHero(
              firstName: firstName,
              savings: savings,
              bills: bills,
              onScan: onScan,
              partial: summary?.partial ?? false,
            ),

          // ── Bande métrique compacte ───────────────────────────────────
          if (!loading && !loadFailed) ...[
            const SizedBox(height: AppSpace.md),
            _MetricStrip(
              bills: bills,
              streak: streak,
              scansLeft: scansLeft,
              isPremium: isPremium,
            ),
          ],

          // ── Dépenses annualisées ───────────────────────────────────────
          if (!loading && !loadFailed) ...[
            const SizedBox(height: AppSpace.xl),
            _SectionHeader(
              'Dépenses annualisées',
              hint: spending.isEmpty ? 'En attente de scans' : null,
            ),
            const SizedBox(height: AppSpace.md),
            if (spending.isEmpty)
              _SpendingEmpty(onScan: onScan)
            else
              ..._spendingRows(spending),
          ],

          // ── Teaser premium ─────────────────────────────────────────────
          if (!isPremium) ...[
            const SizedBox(height: AppSpace.xl),
            _PremiumTeaser(onTap: onGoPremium),
          ],

          // ── Footer confidentialité ─────────────────────────────────────
          const SizedBox(height: AppSpace.lg),
          const _PrivacyFooter(),
        ]),
      ),
    );
  }

  List<Widget> _spendingRows(List<CategorySpending> spending) {
    final max = spending.fold<double>(
      0,
      (a, b) => a > b.annualizedEstimate ? a : b.annualizedEstimate,
    );
    return spending.take(5).map((e) {
      final ratio = max > 0
          ? (e.annualizedEstimate / max).clamp(0.05, 1.0).toDouble()
          : 0.05;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.md),
        child: _SpendingRow(
          style: _spendingStyle(e.category),
          annual: e.annualizedEstimate,
          ratio: ratio,
        ),
      );
    }).toList();
  }
}

BillCategoryStyle _spendingStyle(String key) =>
    BillCategoryStyle.fromKey(switch (key) {
      'energie_electricite' => 'electricite',
      'energie_gaz' => 'gaz',
      _ => key,
    });

// ============================================================================
// Header compact — logo, wordmark, badge statut, cloche alertes
// ============================================================================

class _FloatingHeader extends StatelessWidget {
  const _FloatingHeader({
    required this.onAlerts,
    required this.alertCount,
    required this.isPremium,
  });
  final VoidCallback? onAlerts;
  final int alertCount;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final dark = theme.canvas.computeLuminance() < .35;
    final animate = !MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: 56,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: FaktGlass.instance.blurSigma,
            sigmaY: FaktGlass.instance.blurSigma,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            decoration: BoxDecoration(
              color: theme.canvas.withValues(
                alpha: animate ? (dark ? .60 : .70) : 1,
              ),
              border: Border(
                bottom: BorderSide(color: theme.border.withValues(alpha: .5)),
              ),
            ),
            child: Row(
              children: [
                const FaktLogo(size: 28),
                const SizedBox(width: AppSpace.sm + 2),
                const FaktWordmark(fontSize: 19),
                if (isPremium) ...[
                  const SizedBox(width: AppSpace.sm),
                  _StatusBadge(label: 'PREMIUM', color: theme.premium),
                ],
                const Spacer(),
                IconButton(
                  onPressed: onAlerts,
                  tooltip: 'Alertes',
                  icon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text(
                      '$alertCount',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      size: 22,
                      color: theme.textSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: color.withValues(alpha: .40)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: .8,
          color: theme.brightnessOfText(color),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

extension on FaktTheme {
  Color brightnessOfText(Color badgeColor) => badgeColor;
}

// ============================================================================
// KPI hero — économies annuelles, compteur odometer animé
// ============================================================================

/// Odomètre : chaque chiffre roule verticalement (roll digit) dans une
/// colonne clipée ; largeurs stables via tabular figures. Désactivé en
/// reduce-motion (affichage statique).
class _Odometer extends StatelessWidget {
  const _Odometer({required this.value, required this.style});
  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final text = '$value €';
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        for (var i = 0; i < text.length; i++)
          _OdometerChar(char: text[i], style: style, animate: !reduceMotion),
      ],
    );
  }
}

class _OdometerChar extends StatefulWidget {
  const _OdometerChar({
    required this.char,
    required this.style,
    this.animate = true,
  });
  final String char;
  final TextStyle style;
  final bool animate;

  @override
  State<_OdometerChar> createState() => _OdometerCharState();
}

class _OdometerCharState extends State<_OdometerChar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final CurvedAnimation _a;
  String? _previous;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: AppMotion.slow, value: 1);
    _a = CurvedAnimation(parent: _c, curve: AppMotion.emphasized);
  }

  @override
  void didUpdateWidget(_OdometerChar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.char != widget.char) {
      _previous = oldWidget.char;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _a.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final digit = int.tryParse(widget.char);
    final previous = _previous;
    if (digit == null || !widget.animate || previous == null) {
      return Text(widget.char, style: style);
    }
    final previousDigit = int.tryParse(previous);
    if (previousDigit == null) {
      return Text(widget.char, style: style);
    }
    // Rouleau : l'ancien chiffre glisse vers le haut pendant que le
    // nouveau monte depuis le bas, en fondu croisé.
    final t = _a.value;
    return ClipRect(
      child: SizedBox(
        height: style.fontSize != null ? style.fontSize! * 1.2 : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: Offset(0, -t * 36),
              child: Opacity(
                opacity: t,
                child: Text(widget.char, style: style),
              ),
            ),
            Transform.translate(
              offset: Offset(0, (1 - t) * 36),
              child: Opacity(
                opacity: 1 - t,
                child: Text(previous, style: style),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavingsHero extends StatelessWidget {
  const _SavingsHero({
    required this.firstName,
    required this.savings,
    required this.bills,
    required this.onScan,
    this.partial = false,
  });
  final String firstName;
  final int savings;
  final int bills;
  final VoidCallback onScan;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return GlassPane(
      radius: AppRadius.xxl,
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Bonjour $firstName',
                style: theme
                    .textTheme(context)
                    .headlineSmall
                    ?.copyWith(color: theme.text),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm + 4),
          Text(
            'Économies réalisées',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: theme.muted,
              letterSpacing: .6,
            ),
          ),
          const SizedBox(height: AppSpace.xxs),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: savings.toDouble()),
            duration: reduceMotion ? Duration.zero : AppMotion.entrance,
            curve: AppMotion.emphasized,
            builder: (context, value, _) {
              return _Odometer(
                value: value.round(),
                style: Theme.of(context).textTheme.displayLarge!.copyWith(
                  color: theme.primary,
                  fontSize: 48,
                ),
              );
            },
          ),
          const SizedBox(height: AppSpace.xxs + 2),
          Text(
            '$bills factures analysées',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: theme.textSoft,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (partial) ...[
            const SizedBox(height: AppSpace.md),
            Text(
              'Chiffres partiels — certaines sources n\'ont pas répondu.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: theme.warning),
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          Text(
            bills == 0
                ? 'Analyse gratuite — résultat en moins d\'une minute.'
                : 'Continue à scanner pour cumuler tes économies.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: theme.textSoft),
          ),
          const SizedBox(height: AppSpace.sm),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onScan,
              icon: const Icon(Icons.document_scanner_outlined, size: 18),
              label: Text(
                bills == 0 ? 'Scanner ma facture' : 'Scanner une facture',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.onPrimary,
                minimumSize: const Size.fromHeight(48),
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension on FaktTheme {
  TextTheme textTheme(BuildContext context) => Theme.of(context).textTheme;
}

// ============================================================================
// En-tête de section
// ============================================================================

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {this.hint});
  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: theme.textSoft,
            letterSpacing: .6,
          ),
        ),
        const Spacer(),
        if (hint != null)
          Text(
            hint!,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: theme.muted),
          ),
      ],
    );
  }
}

// ============================================================================
// Ligne de dépense — barre horizontale proportionnelle animée
// ============================================================================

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

    return GlassPane(
      radius: AppRadius.lg,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.md,
      ),
      child: Row(
        children: [
          style.avatar(size: 32),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        style.label,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Text(
                      annualText,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: theme.text,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const Text(' /an'),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: theme.surfaceTop,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                    ),
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: AnimatedFractionallySizedBox(
                          duration: reduceMotion
                              ? Duration.zero
                              : AppMotion.slow,
                          curve: Curves.easeOutCubic,
                          widthFactor: ratio,
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: style.color,
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendingEmpty extends StatelessWidget {
  const _SpendingEmpty({required this.onScan});
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Pressable(
      onTap: onScan,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.lg,
        ),
        decoration: BoxDecoration(
          color: theme.primary.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: theme.primary.withValues(alpha: .20)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.document_scanner_rounded,
              size: 18,
              color: theme.primary,
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text(
                'Scanne ta première facture pour commencer.',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: theme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: theme.primary),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Teaser premium — sobre, hairline dorée
// ============================================================================

class _PremiumTeaser extends StatelessWidget {
  const _PremiumTeaser({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: GlassPane(
        radius: AppRadius.xl,
        accent: theme.premium,
        borderColor: theme.premium.withValues(alpha: .35),
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.premium.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                size: 20,
                color: theme.premium,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Débloquer la surveillance continue',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: theme.text),
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  Text(
                    'Alertes prix illimitées · historique complet · export comptable',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: theme.textSoft,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: theme.premium),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Footer confidentialité
// ============================================================================

class _PrivacyFooter extends StatelessWidget {
  const _PrivacyFooter();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline_rounded, size: 12, color: theme.muted),
          const SizedBox(width: AppSpace.xxs + 2),
          Text(
            'Données chiffrées · supprimables à tout moment',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: theme.muted),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// États skeleton / erreur
// ============================================================================

class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton({this.version = ''});
  final String version;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Skeleton(width: 120, height: 14),
          const SizedBox(height: AppSpace.lg),
          const Skeleton(width: 180, height: 48),
          const SizedBox(height: AppSpace.md),
          const Skeleton(width: 200, height: 12),
          const SizedBox(height: AppSpace.lg),
          const Skeleton(height: 48),
          if (version.isNotEmpty) ...[
            const SizedBox(height: AppSpace.md),
            Center(
              child: Text(
                version,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.onRetry, this.detail, this.version = ''});
  final Future<void> Function()? onRetry;
  final String? detail;
  final String version;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_off_rounded, size: 20, color: theme.warning),
              const SizedBox(width: AppSpace.sm),
              Text(
                'Chargement impossible',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: theme.text),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Vérifie ta connexion et réessaie.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: theme.textSoft),
          ),
          if (detail != null && detail!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xs + 2),
            Text(
              detail!.length > 120 ? '${detail!.substring(0, 120)}…' : detail!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.muted, height: 1.3),
            ),
          ],
          if (version.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xs + 2),
            Center(
              child: Text(
                version,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.muted),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onRetry == null ? null : () => onRetry!(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
              style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: theme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Bande métrique compacte — factures, série, scans
// ============================================================================

class _MetricStrip extends StatelessWidget {
  const _MetricStrip({
    required this.bills,
    required this.streak,
    required this.scansLeft,
    required this.isPremium,
  });
  final int bills;
  final int streak;
  final int scansLeft;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final scanLabel = isPremium
        ? 'Illimités'
        : scansLeft < 0
        ? '—'
        : '$scansLeft restants';
    return GlassPane(
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: _MetricItem(
              label: 'Factures',
              value: '$bills',
              icon: Icons.receipt_long_rounded,
            ),
          ),
          VerticalDivider(width: 1, thickness: 1, color: theme.border),
          Expanded(
            child: _MetricItem(
              label: streak > 0 ? 'Série' : 'Objectif',
              value: streak > 0 ? '$streak j' : 'En cours',
              icon: streak > 0
                  ? Icons.local_fire_department_rounded
                  : Icons.trending_up_rounded,
            ),
          ),
          VerticalDivider(width: 1, thickness: 1, color: theme.border),
          Expanded(
            child: _MetricItem(
              label: 'Scans',
              value: scanLabel,
              icon: Icons.document_scanner_outlined,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
      child: Column(
        children: [
          Icon(icon, size: 16, color: theme.textSoft),
          const SizedBox(height: AppSpace.xs + 2),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: theme.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: theme.muted,
              letterSpacing: .4,
            ),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// FAB scan (mode standalone)
// ============================================================================

class _ScanFab extends StatelessWidget {
  const _ScanFab({required this.onPressed});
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
          minimumSize: const Size(100, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          elevation: 0,
          shadowColor: theme.text.withValues(alpha: .08),
        ),
      ),
    );
  }
}
