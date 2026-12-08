import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart';
import '../ui/app_icons.dart';
import '../ui/mascot.dart';

/// Toutes les factures, groupées par mois, filtrables par catégorie.
class HistoryTab extends StatefulWidget {
  const HistoryTab({
    super.key,
    required this.data,
    required this.onRefresh,
    required this.onOpenBill,
    required this.onScan,
    required this.onDeleteBill,
  });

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
    'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
    'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<Dashboard>(
        future: widget.data,
        builder: (context, snap) {
          final data = snap.data;
          final categories = <String>{for (final b in data?.bills ?? const <Bill>[]) b.category}.toList();
          final bills = (data?.bills ?? const <Bill>[])
              .where((b) => _filter == null || b.category == _filter)
              .toList();

          // Regroupement par mois de scan.
          final groups = <String, List<Bill>>{};
          for (final b in bills) {
            final d = (b.createdAt ?? DateTime.now()).toLocal();
            groups.putIfAbsent('${_months[d.month - 1]} ${d.year}', () => []).add(b);
          }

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
                if (categories.length > 1)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          _FilterChip(label: 'Toutes', selected: _filter == null, onTap: () => setState(() => _filter = null)),
                          for (final c in categories)
                            _FilterChip(
                              label: categoryLabel(c),
                              icon: categoryIcon(c),
                              color: categoryColor(c),
                              selected: _filter == c,
                              onTap: () => setState(() => _filter = _filter == c ? null : c),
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
                        key: ValueKey('${snap.hasData}-${snap.hasError}-$_filter-${bills.isEmpty}'),
                        child: _content(snap, data, groups),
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

  Widget _content(AsyncSnapshot<Dashboard> snap, Dashboard? data, Map<String, List<Bill>> groups) {
    if (!snap.hasData && !snap.hasError) {
      return Column(
        children: [
          for (var i = 0; i < 5; i++)
            const Padding(padding: EdgeInsets.only(bottom: 10), child: Skeleton(height: 70)),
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
    var index = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in groups.entries) ...[
          Reveal(index: index++, child: SectionTitle(entry.key)),
          for (final b in entry.value)
            Reveal(
              index: index++,
              child: Dismissible(
                key: ValueKey('bill-${b.id}'),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => widget.onDeleteBill(b),
                background: const _DeleteBackground(),
                child: BillTile(bill: b, savings: data.savings[b.id], onTap: () => widget.onOpenBill(b)),
              ),
            ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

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
          Text('Supprimer', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
          SizedBox(width: 8),
          AppIcon(AppIcons.delete, size: 22, color: AppColors.text),
        ],
      ),
    );
  }
}
