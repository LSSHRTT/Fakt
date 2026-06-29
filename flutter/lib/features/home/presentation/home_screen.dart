import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/reveal.dart';
import '../data/dashboard_repository.dart';

/// Accueil = tableau de bord. Le bouton « Scanner » reste le TAP 1 du parcours.
/// La synthèse (économies trouvées, factures) vient de vraies données.
class HomeScreen extends StatelessWidget {
  final DashboardSummary? summary;
  final VoidCallback onScan;
  final VoidCallback onGoPremium;
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onGoPremium,
    this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final savings = (summary?.totalSavings ?? 0).round();
    final bills = summary?.billCount ?? 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        centerTitle: false,
        title: const FaktWordmark(fontSize: 22),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: staggered([
            Text('Salut Valentin 👋',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            _DashCard(savings: savings, bills: bills),
            const SizedBox(height: 14),
            _PromoBanner(onTap: onGoPremium),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onScan,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Scanner une facture'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            Text('Énergie, télécom, assurance… analyse en quelques secondes.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}

/// Carte héros : total des économies (compteur animé) + barre de progression.
class _DashCard extends StatelessWidget {
  final int savings;
  final int bills;
  const _DashCard({required this.savings, required this.bills});

  @override
  Widget build(BuildContext context) {
    final progress = bills == 0 ? 0.0 : (bills / 5).clamp(0.08, 1.0);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [AppColors.accent.withValues(alpha: .20), AppColors.accent2.withValues(alpha: .07)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.accent.withValues(alpha: .35)),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: .22),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ÉCONOMIES TROUVÉES',
              style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .3)),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: savings.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOut,
            builder: (_, v, __) => RichText(
              text: TextSpan(
                style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    height: 1),
                children: [
                  TextSpan(text: '${v.round()} €'),
                  TextSpan(
                      text: '  / an',
                      style: TextStyle(
                          fontSize: 17, color: AppColors.muted, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            bills == 0
                ? 'Scanne ta première facture pour démarrer.'
                : 'sur $bills facture${bills > 1 ? 's' : ''} analysée${bills > 1 ? 's' : ''} — il en reste sûrement d\'autres.',
            style: TextStyle(color: AppColors.muted, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 7,
                backgroundColor: Colors.white.withValues(alpha: .08),
                valueColor: const AlwaysStoppedAnimation(AppColors.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bannière promo Premium (or).
class _PromoBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _PromoBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(colors: [
            AppColors.premium.withValues(alpha: .16),
            AppColors.premium.withValues(alpha: .04),
          ]),
          border: Border.all(color: AppColors.premium.withValues(alpha: .4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.radar, color: AppColors.premium, size: 24),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Active la surveillance auto',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text('MyFakt veille 24/7 et t\'alerte si un prix grimpe.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.premium,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Premium',
                  style: TextStyle(
                      color: Color(0xFF1A1303), fontWeight: FontWeight.w800, fontSize: 11.5)),
            ),
          ],
        ),
      ),
    );
  }
}
