import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'package:fakt/core/premium/premium_service.dart';
import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/core/widgets/fakt_brand.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/core/widgets/reveal.dart';
import 'package:fakt/core/widgets/skeleton.dart';
import 'package:fakt/features/actions/presentation/letter_screen.dart';
import 'package:fakt/features/result/presentation/result_screen.dart';
import 'package:fakt/features/history/data/history_repository.dart';
import 'package:fakt/features/history/domain/history_logic.dart';

/// Onglet Historique — liste dense fintech.
///
/// Header compact, recherche inline, tri en chip discrète, puis une liste
/// ultra-dense sans cartes individuelles. Chaque facture tient sur une ligne :
/// avatar de catégorie miniaturisé à gauche, fournisseur + date empilés au
/// centre, montant en Fraunces tabulaires aligné à droite. Les mois sont
/// séparés par un simple filet typographique majuscule. Premium verrouille la
/// ligne par un cadenas or discret ; le rejeu affiche un squelette inline pour
/// bloquer les double-taps.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repo = HistoryRepository();
  final _searchController = TextEditingController();

  late Future<List<Map<String, dynamic>>> _billsFuture;
  bool _isOpening = false;
  String? _openingBillKey;
  String _searchQuery = '';
  BillSort _sort = BillSort.dateDesc;
  bool? _isPremium;
  bool _entrancePlayed = false;

  @override
  void initState() {
    super.initState();
    _billsFuture = _loadBills();
    unawaited(_syncPremium());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadBills() async {
    await initializeDateFormatting('fr_FR');
    return _repo.list();
  }

  Future<void> _syncPremium({bool refresh = false}) async {
    final premium = await PremiumService.instance.isPremium(refresh: refresh);
    if (mounted && premium != _isPremium) {
      setState(() => _isPremium = premium);
    }
  }

  String _billKey(Map<String, dynamic> bill) =>
      '${bill['id'] ?? bill['created_at'] ?? ''}|${bill['provider_raw_name'] ?? ''}';

  Future<void> _onTapBill(Map<String, dynamic> billRow) async {
    if (_isOpening) return;

    final premium = await PremiumService.instance.isPremium();
    if (!mounted) return;

    if (!premium) {
      _showPremiumNudge();
      return;
    }

    setState(() {
      _isOpening = true;
      _openingBillKey = _billKey(billRow);
    });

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
      if (mounted) {
        setState(() {
          _isOpening = false;
          _openingBillKey = null;
        });
      }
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
            Text(
              'Re-consulte toutes tes factures',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: theme.type.titleSm,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Avec Premium, rouvre n\'importe quelle facture scannée : analyse, '
              'comparaison à jour et meilleures offres du moment — autant de fois que tu veux.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.muted,
                fontSize: theme.type.bodyMd,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              label: const Text('Découvrir Premium'),
              icon: const Icon(Icons.auto_awesome),
              onPressed: () {
                Navigator.of(sheetCtx).pop();
                context.push('/premium');
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(sheetCtx).pop(),
              child: Text('Plus tard', style: TextStyle(color: theme.muted)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final euroFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: '€',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(bottom: false, child: _buildList(euroFormat)),
    );
  }

  Widget _buildList(NumberFormat euroFormat) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                const Expanded(child: SizedBox.shrink()),
                IconButton(
                  tooltip: 'Notifications',
                  icon: const Icon(Icons.notifications_none_rounded),
                  onPressed: () => context.push('/notifications'),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverToBoxAdapter(
            child: _HeaderBlock(
              sort: _sort,
              onSortChanged: (s) => setState(() => _sort = s),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
          sliver: SliverToBoxAdapter(
            child: _SearchField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              onCleared: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
            ),
          ),
        ),
        SliverFillRemaining(hasScrollBody: true, child: _buildBody(euroFormat)),
      ],
    );
  }

  Widget _buildBody(NumberFormat euroFormat) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _billsFuture,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _SkeletonList();
        }
        if (snap.hasError) {
          return _ErrorView(
            onRetry: () => setState(() => _billsFuture = _repo.list()),
          );
        }

        final allBills = snap.data ?? [];
        final filteredBills = filterAndSortBills(
          allBills,
          query: _searchQuery,
          sort: _sort,
        );

        if (!_entrancePlayed) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _entrancePlayed = true;
          });
        }

        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;

        return RepaintBoundary(
          child: AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            switchInCurve: AppMotion.enter,
            switchOutCurve: AppMotion.exit,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.center,
              children: [
                for (final child in previousChildren)
                  IgnorePointer(child: child),
                if (currentChild != null) currentChild,
              ],
            ),
            child: KeyedSubtree(
              key: ValueKey('factures-list-$_searchQuery'),
              child: filteredBills.isEmpty
                  ? _EmptyState(hasBills: allBills.isNotEmpty)
                  : _GroupedBillList(
                      bills: filteredBills,
                      euroFormat: euroFormat,
                      isPremium: _isPremium,
                      isOpening: _isOpening,
                      openingBillKey: _openingBillKey,
                      entrancePlayed: _entrancePlayed,
                      onTapBill: _onTapBill,
                      onRefresh: () async {
                        await _syncPremium(refresh: true);
                        if (!mounted) return;
                        setState(() => _billsFuture = _repo.list());
                      },
                    ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Private data classes
// ---------------------------------------------------------------------------

class _HistoryRow {
  const _HistoryRow.header(this.label, this.count, this.entranceDelay)
    : bill = null;
  const _HistoryRow.bill(this.bill, this.entranceDelay)
    : label = null,
      count = 0;

  final String? label;
  final int count;
  final Map<String, dynamic>? bill;
  final Duration? entranceDelay;

  bool get isHeader => label != null;
}

class _MonthGroup {
  _MonthGroup(this.label);
  final String label;
  final List<Map<String, dynamic>> bills = [];
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    Widget monthLine() => const Skeleton(
      width: 96,
      height: 8,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
    );
    Widget rowLine() => const Skeleton(
      height: 44,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 132),
      children: [
        monthLine(),
        const SizedBox(height: 10),
        rowLine(),
        const SizedBox(height: 6),
        rowLine(),
        const SizedBox(height: 6),
        rowLine(),
        const SizedBox(height: 14),
        monthLine(),
        const SizedBox(height: 10),
        rowLine(),
        const SizedBox(height: 6),
        rowLine(),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
      children: [
        const SizedBox(height: 40),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off_rounded, color: theme.warning),
              const SizedBox(height: 16),
              Text(
                'Impossible de charger tes factures',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Vérifie ta connexion puis relance le chargement.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: theme.muted),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 180,
                child: FilledButton.icon(
                  label: const Text('Réessayer'),
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: onRetry,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasBills});

  final bool hasBills;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    if (hasBills) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
        children: [
          const SizedBox(height: 40),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off_rounded, color: theme.muted),
                const SizedBox(height: 16),
                Text(
                  'Aucun résultat',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Essaie un autre mot-clé.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.muted),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
      children: [
        const SizedBox(height: 28),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: .10),
              shape: BoxShape.circle,
              border: Border.all(color: theme.primary.withValues(alpha: .25)),
            ),
            child: const Center(child: FaktLogo(size: 56)),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Ta première facture atterrit ici.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontStyle: FontStyle.italic,
            fontSize: theme.type.titleSm,
            fontWeight: FontWeight.w500,
            height: 1.3,
            color: theme.text,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Scanne-la : je te dirai si tu paies trop cher.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: theme.muted),
        ),
        const SizedBox(height: 8),
        Text(
          'Analyse gratuite — résultat en moins d\'une minute.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: theme.muted),
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              label: const Text('Scanner ma facture'),
              icon: const Icon(Icons.document_scanner_rounded),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => context.push('/scan'),
            ),
          ),
        ),
      ],
    );
  }
}

class _GroupedBillList extends StatelessWidget {
  const _GroupedBillList({
    required this.bills,
    required this.euroFormat,
    required this.isPremium,
    required this.isOpening,
    required this.openingBillKey,
    required this.entrancePlayed,
    required this.onTapBill,
    required this.onRefresh,
  });

  final List<Map<String, dynamic>> bills;
  final NumberFormat euroFormat;
  final bool? isPremium;
  final bool isOpening;
  final String? openingBillKey;
  final bool entrancePlayed;
  final ValueChanged<Map<String, dynamic>> onTapBill;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final rows = _buildRows();

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: theme.primary,
      backgroundColor: theme.surfaceHigh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 132),
        itemCount: rows.length + (isPremium == false ? 1 : 0),
        itemBuilder: (context, i) {
          if (isPremium == false) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassPane(
                  radius: AppRadius.lg,
                  accent: theme.premium,
                  borderColor: theme.premium.withValues(alpha: .35),
                  padding: const EdgeInsets.all(16),
                  child: Pressable(
                    onTap: () => context.push('/premium'),
                    scale: .98,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.premium.withValues(alpha: .16),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.workspace_premium,
                            color: theme.premium,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Re-consulte chaque facture',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Analyse, comparaison à jour et meilleures offres — '
                                'autant de fois que tu veux.',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: theme.muted),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: theme.premium,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            i--;
          }

          final row = rows[i];
          final Widget content;

          if (row.isHeader) {
            content = _MonthHeader(
              label: row.label!,
              count: row.count,
              first: i == 0,
            );
          } else {
            final b = row.bill!;
            final date = DateTime.tryParse('${b['created_at'] ?? ''}');
            final amount = b['total_amount_incl_tax'];
            final style = BillCategoryStyle.fromKey(b['category']);
            final provider = b['provider_raw_name'] ?? 'Fournisseur inconnu';
            final amountStr = amount == null ? '—' : euroFormat.format(amount);
            final spokenDate = date == null
                ? ''
                : ', ${DateFormat('dd/MM/yyyy').format(date)}';
            final billKey =
                '${b['id'] ?? b['created_at'] ?? ''}|${b['provider_raw_name'] ?? ''}';

            content = _DenseBillRow(
              provider: provider,
              category: style.label,
              categoryColor: style.color,
              date: date,
              amount: amountStr,
              avatar: style.avatar(),
              locked: isPremium == false,
              opening: isOpening && openingBillKey == billKey,
              onTap: () => onTapBill(b),
              semanticLabel: isPremium == false
                  ? '$provider, ${style.label}$spokenDate, $amountStr. '
                        'Réservé à Premium : ouvrir pour en savoir plus.'
                  : '$provider, ${style.label}$spokenDate, $amountStr. Ouvrir la facture.',
            );
          }

          final delay = row.entranceDelay;
          return delay == null
              ? content
              : FadeSlideIn(
                  delay: delay,
                  duration: AppMotion.standard,
                  offset: 8,
                  child: content,
                );
        },
      ),
    );
  }

  List<_HistoryRow> _buildRows() {
    final monthFmt = DateFormat('MMMM yyyy', 'fr_FR');
    final groups = <_MonthGroup>[];
    String? currentKey;

    for (final b in bills) {
      final date = DateTime.tryParse('${b['created_at'] ?? ''}');
      final key = date == null ? 'unknown' : '${date.year}-${date.month}';
      if (key != currentKey) {
        groups.add(
          _MonthGroup(date == null ? 'Date inconnue' : monthFmt.format(date)),
        );
        currentKey = key;
      }
      groups.last.bills.add(b);
    }

    final rows = <_HistoryRow>[];
    var cardsSeen = 0;

    Duration? entrance() => !entrancePlayed && cardsSeen < 8
        ? Duration(milliseconds: (20 + 30 * cardsSeen).clamp(0, 300).toInt())
        : null;

    for (final g in groups) {
      rows.add(_HistoryRow.header(g.label, g.bills.length, entrance()));
      for (final b in g.bills) {
        rows.add(_HistoryRow.bill(b, entrance()));
        cardsSeen++;
      }
    }

    return rows;
  }
}

extension _BillSortChipLabel on BillSort {
  String get shortLabel => switch (this) {
    BillSort.dateDesc => 'récent',
    BillSort.dateAsc => 'ancien',
    BillSort.amountDesc => 'montant ↓',
    BillSort.amountAsc => 'montant ↑',
  };
}

class _HeaderBlock extends StatelessWidget {
  const _HeaderBlock({required this.sort, required this.onSortChanged});

  final BillSort sort;
  final ValueChanged<BillSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Semantics(
            container: true,
            header: true,
            label: 'Mes factures. Ton historique en un coup d\'œil.',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MES FACTURES',
                    style: textTheme.labelMedium?.copyWith(
                      color: theme.success,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ton historique, en un coup d\'œil',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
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
          tooltip: 'Trier',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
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
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: theme.surfaceLow.withValues(alpha: .5),
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.pill),
              ),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sort_rounded, size: 13, color: theme.muted),
                const SizedBox(width: 5),
                Text(
                  'Trier · ${sort.shortLabel}',
                  style: textTheme.labelSmall?.copyWith(
                    color: theme.textSoft,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .2,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.expand_more_rounded, size: 14, color: theme.muted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.label,
    required this.count,
    required this.first,
  });

  final String label;
  final int count;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final base = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: theme.muted2,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.2,
    );
    final spoken = label.isNotEmpty
        ? '${label[0].toUpperCase()}${label.substring(1)}'
        : label;

    return Padding(
      padding: EdgeInsets.only(top: first ? 4 : 18, bottom: 6, left: 2),
      child: Semantics(
        container: true,
        header: true,
        label: '$spoken, $count ${count > 1 ? 'factures' : 'facture'}',
        child: ExcludeSemantics(
          child: Row(
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: label.toUpperCase()),
                    TextSpan(
                      text: '  ·  $count',
                      style: base?.copyWith(
                        color: theme.muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .6,
                      ),
                    ),
                  ],
                ),
                style: base,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [theme.border, theme.border.withValues(alpha: 0)],
                    ),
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
        hintText: 'Rechercher…',
        hintStyle: TextStyle(color: theme.muted2, fontSize: 13),
        prefixIcon: Icon(Icons.search_rounded, color: theme.muted, size: 18),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 16),
                tooltip: 'Effacer',
                onPressed: onCleared,
              ),
        filled: true,
        fillColor: theme.surfaceLow.withValues(alpha: .5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: theme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: theme.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(
            color: theme.primary.withValues(alpha: .65),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

/// Ligne dense fintech : avatar 32 px, fournisseur en bodyMedium bold, date
/// en caption muted, montant en Fraunces tabulaires aligné à droite. Pas de
/// carte individuelle — juste un séparateur bas de 1 px entre les lignes.
/// Locked → cadenas or 14 px à la place de la flèche. Opening → squelette
/// inline sur le montant.
class _DenseBillRow extends StatelessWidget {
  const _DenseBillRow({
    required this.provider,
    required this.category,
    required this.categoryColor,
    required this.date,
    required this.amount,
    required this.avatar,
    required this.opening,
    required this.onTap,
    required this.semanticLabel,
    this.locked = false,
  });

  final String provider;
  final String category;
  final Color categoryColor;
  final DateTime? date;
  final String amount;
  final Widget avatar;
  final bool opening;
  final VoidCallback onTap;
  final String semanticLabel;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;

    final amountWidget = opening
        ? const Skeleton(
            width: 56,
            height: 16,
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
          )
        : Text(
            amount,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: theme.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          );

    return Pressable(
      onTap: opening ? null : onTap,
      borderRadius: BorderRadius.circular(theme.radii.sm),
      semanticLabel: semanticLabel,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: theme.border.withValues(alpha: .5),
              width: .5,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(width: 32, height: 32, child: avatar),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    provider,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: categoryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.muted,
                            height: 1.2,
                          ),
                        ),
                      ),
                      if (date != null) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Text(
                            '·',
                            style: textTheme.bodySmall?.copyWith(
                              color: theme.muted2,
                            ),
                          ),
                        ),
                        Text(
                          DateFormat('dd/MM').format(date!),
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            amountWidget,
            const SizedBox(width: 6),
            if (locked)
              Icon(Icons.lock_rounded, color: theme.premium, size: 14)
            else
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: theme.muted2,
                size: 12,
              ),
          ],
        ),
      ),
    );
  }
}
