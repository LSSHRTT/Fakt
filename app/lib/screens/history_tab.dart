import 'package:flutter/material.dart';

import '../confirmed_savings.dart';
import '../models.dart';
import '../radar.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/liquid_glass.dart';
import '../ui/mascot.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart';
import 'home_tab.dart' show ActionRow, BlockTitle;

/// Toutes les factures : celles qui peuvent baisser d'abord, puis les autres.
class HistoryTab extends StatefulWidget {
  const HistoryTab({
    super.key,
    required this.data,
    required this.onRefresh,
    required this.onOpenBill,
    required this.onScan,
    required this.onDeleteBill,
    required this.onOpenPlans,
    required this.hidden,
  });

  /// À partir de ce nombre, on retrouve les filtres et les mois.
  static const many = 8;

  final ValueNotifier<bool> hidden;
  final VoidCallback onOpenPlans;
  final Future<Dashboard> data;
  final Future<void> Function() onRefresh;
  final ValueChanged<Bill> onOpenBill;
  final VoidCallback onScan;
  final ValueChanged<Bill> onDeleteBill;

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  String? _filter;

  static const _months = [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<Dashboard>(
        future: widget.data,
        builder: (context, snap) {
          final data = snap.data;
          final all = data?.bills ?? const <Bill>[];
          final many = all.length >= HistoryTab.many;
          final categories = <String>{for (final b in all) b.category}.toList();
          // La dernière facture d'un type a pu être supprimée pendant qu'il était filtré.
          final filter = many && categories.contains(_filter) ? _filter : null;
          final bills = all.where((b) => filter == null || b.category == filter).toList();

          return RefreshIndicator(
            color: AppColors.green,
            backgroundColor: AppColors.surface,
            onRefresh: widget.onRefresh,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Reveal(
                      child: PageHeader(
                        title: 'Factures',
                        subtitle: data == null
                            ? ' '
                            : '${data.bills.length} facture${data.bills.length > 1 ? 's' : ''} analysée${data.bills.length > 1 ? 's' : ''}',
                      ),
                    ),
                  ),
                ),
                if (many && categories.length > 1)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          _FilterChip(
                            label: 'Toutes',
                            selected: filter == null,
                            onTap: () => setState(() => _filter = null),
                          ),
                          for (final c in categories)
                            _FilterChip(
                              label: categoryLabel(c),
                              icon: categoryIcon(c),
                              color: categoryColor(c),
                              selected: filter == c,
                              onTap: () => setState(() => _filter = filter == c ? null : c),
                            ),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, tabBarClearance),
                  sliver: SliverToBoxAdapter(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(begin: const Offset(0, .03), end: Offset.zero).animate(animation),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey('${snap.hasData}-${snap.hasError}-$filter-${bills.isEmpty}'),
                        child: ValueListenableBuilder<bool>(
                          valueListenable: widget.hidden,
                          builder: (context, masked, _) => _content(snap, data, bills, filter, masked),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _content(AsyncSnapshot<Dashboard> snap, Dashboard? data, List<Bill> bills, String? filter, bool masked) {
    if (!snap.hasData && !snap.hasError) {
      return Column(
        children: [
          for (var i = 0; i < 5; i++) const Padding(padding: EdgeInsets.only(bottom: 10), child: Skeleton(height: 70)),
        ],
      );
    }
    if (snap.hasError) {
      return ProblemView.fromError(snap.error!, onRetry: widget.onRefresh, compact: true);
    }
    if (data!.bills.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 40),
        child: EmptyState(
          mood: MascotMood.sleepy,
          title: 'Rien à ranger ici… pour l’instant',
          body: 'Je m’ennuie un peu. Donne-moi une facture, je te dis en 20 secondes si tu paies trop.',
          actionLabel: 'Scanner ma première facture',
          actionIcon: AppIcons.scan,
          onAction: widget.onScan,
        ),
      );
    }
    final gains = data.potentialSavings;
    final cheaper = bills.where((b) => (gains[b.id] ?? 0) >= 1).toList()
      ..sort((a, b) => gains[b.id]!.compareTo(gains[a.id]!));
    final others = bills.where((b) => (gains[b.id] ?? 0) < 1).toList();
    final total = cheaper.fold<double>(0, (sum, b) => sum + gains[b.id]!);
    final confirmed = confirmedSavings(data.bills);

    // Regroupement par mois de scan, utile seulement dans une longue liste.
    final groups = <String, List<Bill>>{};
    for (final b in others) {
      final d = (b.createdAt ?? DateTime.now()).toLocal();
      final month = data.bills.length >= HistoryTab.many ? '${_months[d.month - 1]} ${d.year}' : '';
      groups.putIfAbsent(month, () => []).add(b);
    }
    var index = 0;
    Widget tile(Bill b, {double? savings}) => Reveal(
      key: ValueKey('row-${b.id}'),
      index: index++,
      child: Dismissible(
        key: ValueKey('bill-${b.id}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => widget.onDeleteBill(b),
        background: const _DeleteBackground(),
        child: BillTile(bill: b, savings: savings, hideAmounts: masked, onTap: () => widget.onOpenBill(b)),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (filter == null) ...[
          ActionRow(
            icon: AppIcons.calendar,
            title: 'Abonnements et échéances',
            subtitle: _plansHint(data),
            onTap: widget.onOpenPlans,
          ),
          const SizedBox(height: 10),
          if (confirmed.isNotEmpty) ...[
            ActionRow(
              icon: AppIcons.checkCircle,
              title: 'Déjà récupéré',
              subtitle: masked
                  ? 'Vérifié sur tes factures'
                  : '${euros(confirmed.fold<double>(0, (sum, c) => sum + c.perYear), decimals: 0)} par an, vérifié sur tes factures',
              onTap: () => _showConfirmed(context, confirmed, masked),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
        ],
        if (cheaper.isNotEmpty) ...[
          BlockTitle('Peuvent baisser', trailing: masked ? null : '${euros(total, decimals: 0)} par an'),
          const SizedBox(height: 10),
          for (final b in cheaper) tile(b, savings: gains[b.id]),
          const SizedBox(height: 14),
        ],
        if (others.isNotEmpty) ...[
          if (cheaper.isNotEmpty) ...[const BlockTitle('Autres factures'), const SizedBox(height: 10)],
          for (final entry in groups.entries) ...[
            if (entry.key.isNotEmpty) SectionTitle(entry.key),
            for (final b in entry.value) tile(b),
          ],
        ],
      ],
    );
  }

  static String _plansHint(Dashboard data) {
    final radar = Radar(data.bills).excluding(data.archive?.value ?? const <String>{});
    if (radar.contracts.isEmpty) return 'Voir les abonnements archivés';
    if (radar.increases > 0) return '${radar.increases} hausse${radar.increases > 1 ? 's' : ''} à vérifier';
    if (radar.events.isNotEmpty) return '${radar.events.first.label} · ${radar.events.first.date}';
    return 'Ce que tu paies par mois, fins d’engagement';
  }
}

/// Avant / après un vrai changement de fournisseur.
Future<void> _showConfirmed(
  BuildContext context,
  List<ConfirmedSaving> items,
  bool masked,
) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Colors.transparent,
  barrierColor: Colors.black.withValues(alpha: .55),
  isScrollControlled: true,
  builder: (context) => Padding(
    padding: EdgeInsets.fromLTRB(12, 0, 12, MediaQuery.paddingOf(context).bottom + 12),
    child: LiquidGlass(
      radius: 34,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ce que tu as déjà récupéré',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.6),
            ),
            const SizedBox(height: 8),
            const Text(
              'Constaté sur tes factures, avant et après ton changement de fournisseur. Ta consommation peut aussi avoir changé.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 18),
            for (final c in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    CategoryBadge(category: c.category, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${c.from} → ${c.to}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(categoryLabel(c.category), style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      masked ? '••••' : '${euros(c.perYear, decimals: 0)}/an',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.greenLight),
                    ),
                  ],
                ),
              ),
            GlassButton(label: 'Fermer', icon: AppIcons.close, onTap: () => Navigator.of(context).pop()),
          ],
        ),
      ),
    ),
  ),
);

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color = AppColors.green,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final AppIconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: selected ? color.withValues(alpha: .22) : Colors.white.withValues(alpha: .05),
            border: Border.all(color: selected ? color.withValues(alpha: .7) : Colors.white.withValues(alpha: .08)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                AppIcon(icon!, size: 16, color: selected ? color : AppColors.muted),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: selected ? AppColors.text : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fond rouge révélé quand on fait glisser une facture vers la gauche.
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.only(right: 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [AppColors.danger.withValues(alpha: 0), AppColors.danger.withValues(alpha: .55)],
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Supprimer',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text),
          ),
          SizedBox(width: 8),
          AppIcon(AppIcons.delete, size: 22, color: AppColors.text),
        ],
      ),
    );
  }
}
