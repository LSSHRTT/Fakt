import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../confirmed_savings.dart';
import '../models.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart';
import '../ui/app_icons.dart';
import '../ui/mascot.dart';

/// Économies : total détecté, anneau animé, répartition par catégorie et
/// meilleures pistes.
class SavingsTab extends StatelessWidget {
  const SavingsTab({
    super.key,
    required this.data,
    required this.onRefresh,
    required this.onOpenBill,
    required this.onScan,
  });

  final Future<Dashboard> data;
  final Future<void> Function() onRefresh;
  final ValueChanged<Bill> onOpenBill;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.green,
        backgroundColor: AppColors.surface,
        onRefresh: onRefresh,
        child: FutureBuilder<Dashboard>(
          future: data,
          builder: (context, snap) {
            final d = snap.data;
            final loading = !snap.hasData && !snap.hasError;
            final potential = d?.potentialSavings ?? const <String, double>{};
            final byBill = d == null
                ? <Bill>[]
                : (d.bills.where((b) => (potential[b.id] ?? 0) >= 1).toList()
                  ..sort((a, b) => (potential[b.id] ?? 0).compareTo(potential[a.id] ?? 0)));
            final byCategory = <String, double>{};
            for (final b in byBill) {
              byCategory[b.category] = (byCategory[b.category] ?? 0) + (potential[b.id] ?? 0);
            }
            final total = potential.values.fold<double>(0, (sum, amount) => sum + amount);

            return ListView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, tabBarClearance),
              children: [
                const Reveal(child: PageHeader(title: 'Économies', subtitle: 'Estimation sur 12 mois')),
                if (loading)
                  const Skeleton(height: 260, radius: 30)
                else if (snap.hasError)
                  ProblemView.fromError(snap.error!, onRetry: onRefresh, compact: true)
                else ...[
                  Reveal(index: 1, child: _RingCard(total: total, found: byBill.length, scanned: d!.bills.length)),
                  const SizedBox(height: 22),
                  if (confirmedSavings(d.bills).isNotEmpty) ...[
                    Reveal(index: 2, child: _ConfirmedCard(items: confirmedSavings(d.bills))),
                    const SizedBox(height: 22),
                  ],
                  if (byBill.isEmpty)
                    Reveal(
                      index: 2,
                      child: LiquidGlass(
                        radius: 24,
                        shadow: false,
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        child: d.bills.isEmpty
                            ? EmptyState(
                                mood: MascotMood.searching,
                                mascotSize: 80,
                                title: 'Ta tirelire t’attend',
                                body: 'Scanne une facture pour chercher un tarif plus bas.',
                                actionLabel: 'Scanner une facture',
                                actionIcon: AppIcons.scan,
                                onAction: onScan,
                              )
                            : EmptyState(
                                mood: MascotMood.searching,
                                mascotSize: 80,
                                title: 'Aucune offre moins chère vérifiée',
                                body: 'Ouvre ta dernière facture pour vérifier les informations lues et voir la prochaine étape.',
                                actionLabel: 'Voir ma dernière facture',
                                actionIcon: AppIcons.receipt,
                                onAction: () => onOpenBill(d.bills.first),
                              ),
                      ),
                    )
                  else ...[
                    const Reveal(index: 2, child: SectionTitle('À vérifier en priorité')),
                    Reveal(
                      index: 3,
                      child: BillTile(
                        bill: byBill.first,
                        savings: potential[byBill.first.id],
                        onTap: () => onOpenBill(byBill.first),
                      ),
                    ),
                    if (byBill.length > 1)
                      ExpansionTile(
                        title: const Text('Autres contrats', style: TextStyle(fontWeight: FontWeight.w700)),
                        children: [
                          for (final bill in byBill.skip(1))
                            BillTile(bill: bill, savings: potential[bill.id], onTap: () => onOpenBill(bill)),
                        ],
                      ),
                    // « Par catégorie » n'apporte rien quand chaque catégorie n'a qu'une facture :
                    // elle répéterait la liste juste en dessous.
                    if (byCategory.length < byBill.length) ...[
                    const Reveal(index: 2, child: SectionTitle('Par catégorie')),
                    Reveal(
                      index: 3,
                      child: LiquidGlass(
                        radius: 24,
                        shadow: false,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                        child: Column(
                          children: [
                            for (final e in (byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
                              _CategoryBar(category: e.key, value: e.value, max: byCategory.values.reduce(math.max)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    ],
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RingCard extends StatelessWidget {
  const _RingCard({required this.total, required this.found, required this.scanned});

  final double total;
  final int found;
  final int scanned;

  @override
  Widget build(BuildContext context) {
    final ratio = scanned == 0 ? 0.0 : found / scanned;
    return SpinningBorder(
      radius: 30,
      child: Container(
        decoration: const BoxDecoration(gradient: AppGradients.hero),
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
        child: Column(
          children: [
            SizedBox(
              width: 190,
              height: 190,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: ratio == 0 && total == 0 ? .02 : math.max(ratio, .08)),
                duration: const Duration(milliseconds: 1600),
                curve: Curves.easeOutCubic,
                builder: (context, v, child) => CustomPaint(painter: _RingPainter(v), child: child),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CountUp(
                        value: total,
                        format: (v) => euros(v, decimals: 0),
                        style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -1.5),
                      ),
                      const Text('par an', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              scanned == 0
                  ? 'Le cercle se remplit à chaque facture qui peut baisser.'
                  : '$found facture${found > 1 ? 's' : ''} sur $scanned peu${found > 1 ? 'vent' : 't'} baisser',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _Stat(value: '$scanned', label: 'factures analysées')),
                Container(width: 1, height: 34, color: Colors.white.withValues(alpha: .1)),
                Expanded(child: _Stat(value: '$found', label: 'pistes d’économie')),
                Container(width: 1, height: 34, color: Colors.white.withValues(alpha: .1)),
                Expanded(child: _Stat(value: euros(total / 12, decimals: 0), label: 'par mois')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.width / 2 - 10;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..color = Colors.white.withValues(alpha: .07),
    );
    final arc = Rect.fromCircle(center: center, radius: radius);
    final sweep = 2 * math.pi * value;
    canvas.drawArc(
      arc,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          colors: [Color(0xFF10B981), Color(0xFF4ADE80), Color(0xFF22D3EE)],
        ).createShader(arc),
    );
    // Point lumineux au bout de l'arc.
    final end = center + Offset(math.cos(-math.pi / 2 + sweep), math.sin(-math.pi / 2 + sweep)) * radius;
    canvas.drawCircle(end, 9, Paint()..color = AppColors.greenLight.withValues(alpha: .35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawCircle(end, 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => oldDelegate.value != value;
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({required this.category, required this.value, required this.max});

  final String category;
  final double value;
  final double max;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(category);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          CategoryBadge(category: category, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(categoryLabel(category), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Text('${euros(value, decimals: 0)}/an',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.greenLight)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    height: 7,
                    color: Colors.white.withValues(alpha: .07),
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: max <= 0 ? 0 : value / max),
                      duration: const Duration(milliseconds: 1200),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => FractionallySizedBox(
                        widthFactor: v,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [color.withValues(alpha: .6), color]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Économies vérifiées : avant / après un vrai changement de fournisseur.
class _ConfirmedCard extends StatelessWidget {
  const _ConfirmedCard({required this.items});

  final List<ConfirmedSaving> items;

  @override
  Widget build(BuildContext context) {
    final total = items.fold<double>(0, (a, b) => a + b.perYear);
    return LiquidGlass(
      radius: 24,
      shadow: false,
      tint: AppColors.green.withValues(alpha: .12),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            AppIcon(AppIcons.checkCircle, size: 18, color: AppColors.green),
            SizedBox(width: 8),
            Text('ÉCONOMIES VÉRIFIÉES',
                style: TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w800, color: AppColors.muted)),
          ]),
          const SizedBox(height: 8),
          Text('${euros(total, decimals: 0)}/an',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.green)),
          const Text('Constatées sur tes factures, avant et après ton changement.',
              style: TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 10),
          for (final c in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                Expanded(
                  child: Text('${categoryLabel(c.category)} : ${c.from} → ${c.to}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ),
                Text('${euros(c.perYear, decimals: 0)}/an', style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
        ],
      ),
    );
  }
}
