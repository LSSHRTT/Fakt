import 'package:flutter/material.dart';

import '../../../core/format/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/visual_signature.dart';
import '../data/price_alerts_repository.dart';

/// Feed de surveillance des prix : liste les hausses détectées en fond par le
/// cron serveur (`price_alerts`). À l'ouverture, on marque les alertes « new »
/// comme lues ; chaque alerte peut être ignorée.
class PriceAlertsScreen extends StatefulWidget {
  const PriceAlertsScreen({super.key, PriceAlertsRepository? repository})
    : _repo = repository;

  final PriceAlertsRepository? _repo;

  @override
  State<PriceAlertsScreen> createState() => _PriceAlertsScreenState();
}

class _PriceAlertsScreenState extends State<PriceAlertsScreen> {
  late final PriceAlertsRepository _repo =
      widget._repo ?? PriceAlertsRepository();
  late Future<List<PriceAlert>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<PriceAlert>> _load() async {
    final list = await _repo.list();
    await _repo.markAllSeen(); // vues dès l'ouverture du feed
    return list;
  }

  Future<void> _refresh() async {
    final f = _load();
    setState(() {
      _future = f;
    });
    await f;
  }

  Future<void> _dismiss(PriceAlert a) async {
    await _repo.dismiss(a.id);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Surveillance des prix')),
      body: FaktBackground(
        accent: AppColors.accent2,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FaktScene(
                tone: FaktSceneTone.calm,
                minHeight: 112,
                radius: AppRadius.lg,
                padding: EdgeInsets.all(16),
                semanticLabel:
                    'Veille active. Les hausses ne passent plus inaperçues.',
                child: Row(
                  children: [
                    FaktMarketPulseVisual(size: 86),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'VEILLE ACTIVE',
                            style: TextStyle(
                              color: AppColors.accent2,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.3,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Tes prix sous contrôle',
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Chaque hausse devient un signal actionnable.',
                            style: TextStyle(
                              color: AppColors.textSoft,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                color: AppColors.accent,
                backgroundColor: AppColors.surfaceHigh,
                child: FutureBuilder<List<PriceAlert>>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return ListView(
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * .08,
                          ),
                          FaktEmptyState(
                            icon: Icons.cloud_off_rounded,
                            title: 'Surveillance indisponible',
                            message:
                                'Impossible de récupérer tes alertes. Vérifie ta connexion puis réessaie.',
                            color: AppColors.warning,
                            action: SizedBox(
                              width: 180,
                              child: FaktButton(
                                label: 'Réessayer',
                                icon: Icons.refresh_rounded,
                                onPressed: _refresh,
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    final alerts = snap.data ?? const <PriceAlert>[];
                    if (alerts.isEmpty) return const _EmptyState();
                    return ListView.separated(
                      padding: const EdgeInsets.all(AppSpace.lg),
                      itemCount: alerts.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpace.md),
                      itemBuilder: (_, i) => _AlertCard(
                        alert: alerts[i],
                        onDismiss: () => _dismiss(alerts[i]),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert, required this.onDismiss});
  final PriceAlert alert;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final style = BillCategoryStyle.fromKey(alert.category);
    final pct = (alert.deltaPct * 100).round();
    return FaktCard(
      tone: FaktCardTone.danger,
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FaktMarketPulseVisual(
                size: 74,
                color: AppColors.danger,
                alert: true,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        style.avatar(size: 30),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            style.label,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Hausse détectée',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '+${eurosSmart(alert.deltaMonthly)}/mois',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(color: AppColors.danger),
                    ),
                    const SizedBox(height: 4),
                    FaktPill(
                      label: '+$pct % · ~${eurosSmart(alert.deltaAnnual)} / an',
                      icon: Icons.trending_up_rounded,
                      color: AppColors.danger,
                      compact: true,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ignorer',
                icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                onPressed: onDismiss,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.canvas.withValues(alpha: .32),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'Tu payais ${eurosSmart(alert.previousMonthly)}/mois'
              '${alert.previousProvider != null ? ' (${alert.previousProvider})' : ''}, '
              'désormais ${eurosSmart(alert.currentMonthly)}/mois. '
              'Scanne à nouveau pour comparer et changer si besoin.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    // ListView pour rester « pull-to-refresh »-able même vide.
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.18),
        const Center(child: FaktMarketPulseVisual(size: 118)),
        const SizedBox(height: AppSpace.lg),
        const Center(
          child: Text(
            'Aucune hausse détectée',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.xl),
          child: Text(
            'MyFakt surveille tes contrats en fond. Dès qu\'un prix grimpe, '
            'tu le verras ici. Continue à scanner pour enrichir la surveillance.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}
