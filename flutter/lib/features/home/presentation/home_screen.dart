import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../data/dashboard_repository.dart';
import '../domain/spending_summary.dart';

/// Accueil de Fakt : une seule décision visible à la fois, scanner puis agir.
/// `embedded` permet au shell de fournir la navigation basse sans empiler
/// deux Scaffold.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onGoPremium,
    this.embedded = false,
    this.onMenu,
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
  final VoidCallback? onMenu;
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
            const Spacer(),
            if (onAlerts != null)
              _HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                badge: alertCount,
                tooltip: 'Surveillance des prix',
                onTap: onAlerts!,
              ),
            if (onMenu != null) ...[
              const SizedBox(width: 8),
              _HeaderIconButton(
                icon: Icons.tune_rounded,
                tooltip: 'Ouvrir ton espace',
                onTap: onMenu!,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final theme = context.faktTheme;
    final width = MediaQuery.sizeOf(context).width;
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
          padding: EdgeInsets.fromLTRB(24, 8, 24, embedded ? 132 : 32),
          children: [
            // Eyebrow : date courante (éditorial style).
            _DateEyebrow(),
            const SizedBox(height: 18),
            // H1 éditorial : "Bonjour {firstName}, vous avez *économisé*"
            _GreetingLine(firstName: firstName),
            const SizedBox(height: 24),
            // Hero number monumental (Fraunces serif).
            FaktHeroNumber(value: '$savings', size: 96),
            const SizedBox(height: 8),
            Text(
              '€ sur l’année · $bills factures analysées',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: theme.muted,
                letterSpacing: .2,
              ),
            ),
            const SizedBox(height: 24),
            _Hairline(),
            const SizedBox(height: 24),
            // Dépenses par catégorie — minimaliste et honnête.
            _SectionTitle(
              'Dépenses annualisées',
              hint: spending.isEmpty ? 'Bientôt alimenté par tes scans' : null,
            ),
            const SizedBox(height: 12),
            if (spending.isEmpty)
              _SpendingEmpty(onScan: onScan)
            else
              ..._spendingRows(spending),
            const SizedBox(height: 24),
            if (onGoPremium != null && !isPremium)
              _PremiumCompactRow(onTap: onGoPremium!),
            if (onGoPremium != null && !isPremium) const SizedBox(height: 6),
            if (width < 380)
              const SizedBox.shrink()
            else
              Text(
                'Données privées, chiffrées, supprimables à tout moment.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: theme.muted2,
                ),
              ),
          ],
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
          label: _categoryLabel(e.category),
          annual: e.annualizedEstimate,
          ratio: ratio,
        ),
      );
    }).toList();
  }
}

String _categoryLabel(String key) => switch (key) {
      'telecom_internet' => 'Internet',
      'telecom_mobile' => 'Mobile',
      'energie_electricite' => 'Électricité',
      'energie_gaz' => 'Gaz',
      'assurance_auto' => 'Assurance auto',
      'assurance_habitation' => 'Habitation',
      'assurance_sante' => 'Santé',
      'banque' => 'Banque',
      'eau' => 'Eau',
      _ => 'Autres',
    };

// ============================================================================
// Design system v2 : composants éditoriaux ajoutés pour la refonte.
// ============================================================================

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
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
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
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: theme.danger,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontSize: 9,
                          height: 1,
                        ),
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

class _DateEyebrow extends StatelessWidget {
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

class _Hairline extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      width: 48,
      color: context.faktTheme.border,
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
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: theme.muted2,
              letterSpacing: 1.6,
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

class _SpendingRow extends StatelessWidget {
  const _SpendingRow({
    required this.label,
    required this.annual,
    required this.ratio,
  });
  final String label;
  final double annual;
  final double ratio;
  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final annualText = annual >= 1000
        ? '${(annual / 1000).toStringAsFixed(1)} k€'
        : '${annual.toStringAsFixed(0)} €';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: theme.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$annualText / an',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: theme.text,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 4,
            color: theme.surfaceLow,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(color: theme.primary),
            ),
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
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.surface,
            border: Border.all(color: theme.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.camera_alt_rounded, color: theme.primary, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Scanne ta première facture pour commencer.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: theme.textSoft,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: theme.muted2, size: 18),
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

class _PremiumCompactRow extends StatelessWidget {
  const _PremiumCompactRow({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    // Bandeau d'upsell partagé : hairline or, glow, entrée douce. Le texte et
    // la navigation vers le paywall restent identiques à l'ancienne ligne.
    // NB : le montant des économies n'est pas repris dans le headline pour
    // garder un seul affichage éditorial du chiffre (hero number).
    return PremiumUpsellBanner(
      headline: 'Premium illimité — protège tes économies.',
      onTap: onTap,
    );
  }
}
