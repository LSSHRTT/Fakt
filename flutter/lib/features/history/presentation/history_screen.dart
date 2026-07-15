import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/premium/premium_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/skeleton.dart';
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
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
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
                color: AppColors.muted,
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
                foregroundColor: const Color(0xFF1A1303),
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
    final euro = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: '€',
      decimalDigits: 0,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes factures'),
        actions: [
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
      body: FaktBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
                          itemBuilder: (_, __) => Skeleton(
                            height: 72,
                            borderRadius: BorderRadius.circular(14),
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
                                const BobbingMascot(size: 96),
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
                            return Material(
                              color: AppColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                side: const BorderSide(color: AppColors.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                onTap: () => _onTapBill(b),
                                leading: style.avatar(),
                                title: Text(
                                  b['provider_raw_name'] ??
                                      'Fournisseur inconnu',
                                ),
                                subtitle: Text(
                                  [
                                    style.label,
                                    if (date != null)
                                      DateFormat('dd/MM/yyyy').format(date),
                                  ].join(' · '),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      amount == null
                                          ? '—'
                                          : euro.format(amount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.chevron_right,
                                      color: AppColors.muted,
                                      size: 20,
                                    ),
                                  ],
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
                      color: AppColors.canvas.withValues(alpha: .72),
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
