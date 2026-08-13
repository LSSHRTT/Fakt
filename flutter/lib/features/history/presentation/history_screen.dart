import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/premium/premium_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/visual_signature.dart';
import '../../actions/presentation/letter_screen.dart';
import '../../result/presentation/result_screen.dart';
import '../data/history_repository.dart';
import '../domain/history_logic.dart';

/// Historique des factures scannées.
///
/// Premium : chaque facture est re-consultable (on rejoue le résultat depuis le
/// JSON conservé). Gratuit : la liste reste visible, mais l'ouverture propose
/// de passer premium (la re-consultation est incluse dans l'abonnement).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repo = HistoryRepository();
  final _search = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future;
  bool _opening = false;
  String _query = '';
  BillSort _sort = BillSort.dateDesc;

  @override
  void initState() {
    super.initState();
    _future = _repo.list();
    // Pré-charge le statut premium (met en cache pour l'affichage des cadenas).
    PremiumService.instance.isPremium();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _onTapBill(Map<String, dynamic> billRow) async {
    if (_opening) return;
    final premium = await PremiumService.instance.isPremium();
    if (!mounted) return;

    if (!premium) {
      _showPremiumNudge();
      return;
    }

    setState(() => _opening = true);
    try {
      final outcome = await _repo.replay(billRow);
      if (!mounted) return;
      if (outcome == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Détail indisponible pour cette facture.'),
          ),
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (resCtx) => ResultScreen(
            bill: outcome.bill,
            comparison: outcome.comparison,
            offers: outcome.offers,
            offersFraming: outcome.offersFraming,
            onGenerateLetter: () => Navigator.of(resCtx).push(
              MaterialPageRoute(
                builder: (_) =>
                    LetterScreen(bill: outcome.bill, billId: outcome.billId),
              ),
            ),
            onChangeProvider: () => Navigator.of(resCtx).push(
              MaterialPageRoute(
                builder: (_) =>
                    LetterScreen(bill: outcome.bill, billId: outcome.billId),
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'ouvrir cette facture. Réessaie.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  void _showPremiumNudge() {
    final theme = context.faktTheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.premium.withValues(alpha: .16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.workspace_premium,
                color: AppColors.premium,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Re-consulte toutes tes factures',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Avec Premium, rouvre n\'importe quelle facture scannée : analyse, '
              'comparaison à jour et meilleures offres du moment — autant de fois que tu veux.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.muted,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(sheetCtx).pop();
                context.push('/premium');
              },
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text('Découvrir Premium'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.premium,
                foregroundColor: AppColors.onPremium,
                minimumSize: const Size.fromHeight(50),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(sheetCtx).pop(),
              child: Text(
                'Plus tard',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final shortViewport = MediaQuery.sizeOf(context).height < 720;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final euro = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: '€',
      decimalDigits: 0,
    );
    return Scaffold(
      backgroundColor: theme.canvas,
      body: FaktBackground(
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    PopupMenuButton<BillSort>(
                      icon: const Icon(Icons.sort_rounded),
                      tooltip: 'Trier',
                      onSelected: (s) => setState(() => _sort = s),
                      itemBuilder: (_) => BillSort.values
                          .map(
                            (s) => CheckedPopupMenuItem<BillSort>(
                              value: s,
                              checked: s == _sort,
                              child: Text(s.label),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            if (!keyboardVisible && !shortViewport && !largeText)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FaktPageHero(
                  eyebrow: 'Mes factures',
                  title: 'Ton historique, en un coup dœil',
                  subtitle:
                      'Retrouve chaque contrat, observe sa trajectoire et reviens sur une décision importante en un tap.',
                  icon: Icons.timeline_rounded,
                  tone: FaktSceneTone.calm,
                  showVisual: false,
                  footer: FaktSignalRail(
                    labels: ['Scan', 'Analyse', 'Suivi', 'Décision'],
                    active: 2,
                    color: AppColors.accent2,
                  ),
                ),
              ),
            if (!keyboardVisible && (shortViewport || largeText))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Semantics(
                  container: true,
                  header: true,
                  label: 'Mes factures. Ton historique en un coup dœil.',
                  child: ExcludeSemantics(
                    child: FaktScene(
                      tone: FaktSceneTone.calm,
                      showVisual: false,
                      minHeight: 0,
                      radius: AppRadius.lg,
                      padding: const EdgeInsets.all(AppSpace.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'MES FACTURES',
                            style: TextStyle(
                              color: AppColors.accent2,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          Text(
                            'Ton historique, en un coup dœil',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Rechercher (fournisseur, catégorie)…',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded),
                                tooltip: 'Effacer',
                                onPressed: () {
                                  _search.clear();
                                  setState(() => _query = '');
                                },
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _future,
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: 6,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, __) => Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Skeleton(
                                height: 72,
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        );
                      }
                      if (snap.hasError) {
                        return FaktEmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: 'Impossible de charger tes factures',
                          message:
                              'Vérifie ta connexion puis relance le chargement.',
                          color: AppColors.warning,
                          action: SizedBox(
                            width: 180,
                            child: FaktButton(
                              label: 'Réessayer',
                              icon: Icons.refresh_rounded,
                              onPressed: () =>
                                  setState(() => _future = _repo.list()),
                            ),
                          ),
                        );
                      }
                      final all = snap.data ?? [];
                      final items = filterAndSortBills(
                        all,
                        query: _query,
                        sort: _sort,
                      );
                      if (items.isEmpty) {
                        final noMatch = all
                            .isNotEmpty; // il y a des factures, mais pas pour cette recherche
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const FaktGlyphBadge(
                                  size: 96,
                                  icon: Icons.receipt_long_rounded,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  noMatch
                                      ? 'Aucun résultat'
                                      : 'Aucune facture pour l\'instant',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  noMatch
                                      ? 'Essaie un autre mot-clé.'
                                      : 'Scanne ta première facture et je te dis où tu paies trop cher 👀',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      final premium = PremiumService.instance;
                      return RefreshIndicator(
                        onRefresh: () async {
                          await premium.isPremium(refresh: true);
                          setState(() => _future = _repo.list());
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final b = items[i];
                            final date = DateTime.tryParse(
                              b['created_at'] ?? '',
                            );
                            final amount = b['total_amount_incl_tax'];
                            final style = BillCategoryStyle.fromKey(
                              b['category'],
                            );
                            return Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 760,
                                ),
                                child: _HistoryBillCard(
                                  provider:
                                      b['provider_raw_name'] ??
                                      'Fournisseur inconnu',
                                  category: style.label,
                                  date: date,
                                  amount: amount == null
                                      ? '—'
                                      : euro.format(amount),
                                  avatar: style.avatar(),
                                  onTap: () => _onTapBill(b),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                  if (_opening)
                    Container(
                      color: theme.canvas.withValues(alpha: .72),
                      child: const Center(child: CircularProgressIndicator()),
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

class _HistoryBillCard extends StatelessWidget {
  const _HistoryBillCard({
    required this.provider,
    required this.category,
    required this.date,
    required this.amount,
    required this.avatar,
    required this.onTap,
  });

  final String provider;
  final String category;
  final DateTime? date;
  final String amount;
  final Widget avatar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: FaktCard(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 330 || textScale > 1.25;
            final details = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FaktPill(
                      label: category,
                      color: AppColors.accent2,
                      compact: true,
                    ),
                    if (date != null)
                      Text(
                        DateFormat('dd/MM/yyyy').format(date!),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ],
            );

            final price = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  amount,
                  style: TextStyle(
                    color: theme.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(width: 5),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.accent,
                  size: 18,
                ),
              ],
            );

            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    avatar,
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.surface,
                            width: 2,
                          ),
                          boxShadow: const [],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            details,
                            const SizedBox(height: 10),
                            price,
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: details),
                            const SizedBox(width: 12),
                            price,
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
