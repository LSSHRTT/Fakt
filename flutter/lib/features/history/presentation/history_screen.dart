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
import '../../actions/presentation/letter_screen.dart';
import '../../result/presentation/result_screen.dart';
import '../data/history_repository.dart';
import '../domain/history_logic.dart';

/// Onglet Historique (v3) : un header compact (titre + compte + tri), une
/// recherche à hauteur de pouce, puis la liste des factures. Le nudge Premium
/// arrive à l'ouverture d'une facture — la liste reste toujours lisible.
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
                builder: (_) => LetterScreen(bill: outcome.bill, billId: outcome.billId),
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
                color: theme.premium.withValues(alpha: .16),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.workspace_premium,
                color: theme.premium,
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
                backgroundColor: theme.premium,
                foregroundColor: theme.onPremium,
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
                style: TextStyle(color: theme.muted),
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
    final euro = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: '€',
      decimalDigits: 0,
    );
    return Scaffold(
      backgroundColor: theme.canvas,
      body: FaktBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 16, 0),
                child: FaktBrandHeader(
                  status: 'FACTURES',
                  onAction: () => context.push('/notifications'),
                  actionIcon: Icons.notifications_none_rounded,
                  actionTooltip: 'Notifications',
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: _HeaderBlock(
                  sort: _sort,
                  onSortChanged: (s) => setState(() => _sort = s),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: _SearchField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  onCleared: () {
                    _search.clear();
                    setState(() => _query = '');
                  },
                ),
              ),
              Expanded(child: _buildList(context, euro)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, NumberFormat euro) {
    final theme = context.faktTheme;
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
            itemCount: 6,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, __) => Skeleton(
              height: 72,
              borderRadius: BorderRadius.circular(14),
            ),
          );
        }
        if (snap.hasError) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
            children: [
              const SizedBox(height: 40),
              FaktEmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Impossible de charger tes factures',
                message: 'Vérifie ta connexion puis relance le chargement.',
                color: theme.warning,
                action: SizedBox(
                  width: 180,
                  child: FaktButton(
                    label: 'Réessayer',
                    icon: Icons.refresh_rounded,
                    onPressed: () => setState(() => _future = _repo.list()),
                  ),
                ),
              ),
            ],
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
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
            children: [
              const SizedBox(height: 40),
              FaktEmptyState(
                icon: noMatch
                    ? Icons.search_off_rounded
                    : Icons.receipt_long_rounded,
                title: noMatch
                    ? 'Aucun résultat'
                    : 'Aucune facture pour l\'instant',
                message: noMatch
                    ? 'Essaie un autre mot-clé.'
                    : 'Scanne ta première facture et je te dis où tu paies trop cher 👀',
              ),
            ],
          );
        }
        final premium = PremiumService.instance;
        return RefreshIndicator(
          onRefresh: () async {
            await premium.isPremium(refresh: true);
            setState(() => _future = _repo.list());
          },
          color: theme.primary,
          backgroundColor: theme.surfaceHigh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final b = items[i];
              final date = DateTime.tryParse(
                b['created_at'] ?? '',
              );
              final amount = b['total_amount_incl_tax'];
              final style = BillCategoryStyle.fromKey(
                b['category'],
              );
              return _HistoryBillCard(
                provider:
                    b['provider_raw_name'] ?? 'Fournisseur inconnu',
                category: style.label,
                date: date,
                amount: amount == null ? '—' : euro.format(amount),
                avatar: style.avatar(),
                onTap: () => _onTapBill(b),
              );
            },
          ),
        );
      },
    );
  }
}

/// Titre + compte + tri, en un seul bloc responsive (plus de double variante
/// grand/petit écran : le texte s'adapte, la structure reste la même).
class _HeaderBlock extends StatelessWidget {
  const _HeaderBlock({required this.sort, required this.onSortChanged});

  final BillSort sort;
  final ValueChanged<BillSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Semantics(
            container: true,
            header: true,
            label: 'Mes factures. Ton historique en un coup d’œil.',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MES FACTURES',
                    style: TextStyle(
                      color: theme.success,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ton historique, en un coup d’œil',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<BillSort>(
          icon: Icon(Icons.sort_rounded, color: theme.textSoft),
          tooltip: 'Trier',
          onSelected: onSortChanged,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(theme.radii.md),
          ),
          itemBuilder: (_) => BillSort.values
              .map(
                (s) => CheckedPopupMenuItem<BillSort>(
                  value: s,
                  checked: s == sort,
                  child: Text(s.label),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onCleared,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Rechercher (fournisseur, catégorie)…',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Effacer',
                onPressed: onCleared,
              ),
        filled: true,
        fillColor: theme.surfaceLow.withValues(alpha: .6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(theme.radii.lg),
          borderSide: BorderSide(color: theme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(theme.radii.lg),
          borderSide: BorderSide(color: theme.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(theme.radii.lg),
          borderSide: BorderSide(color: theme.primary.withValues(alpha: .6)),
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
      borderRadius: BorderRadius.circular(theme.radii.lg),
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
                      color: theme.success,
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
                Icon(
                  Icons.arrow_forward_rounded,
                  color: theme.primary,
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
                          color: theme.primary,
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
