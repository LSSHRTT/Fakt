import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../services/bill_service.dart';
import '../services/scan_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'account_screen.dart';
import 'analysis_screen.dart';
import 'history_tab.dart';
import 'home_tab.dart';
import 'result_screen.dart';
import 'savings_tab.dart';

/// Données partagées par les onglets : factures + économies détectées.
class Dashboard {
  const Dashboard({required this.bills, required this.savings});

  final List<Bill> bills;
  final Map<String, double> savings;

  double get totalSavings => savings.values.fold(0, (a, b) => a + b);

  static Future<Dashboard> load() async {
    final service = BillService.instance;
    final results = await Future.wait([
      service.list(),
      service.savingsByBill().catchError((_) => <String, double>{}),
    ]);
    return Dashboard(
      bills: results[0] as List<Bill>,
      savings: results[1] as Map<String, double>,
    );
  }
}

/// Structure principale : 4 onglets + bouton scanner central, dans une barre
/// de verre flottante. Les onglets se croisent en fondu.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  late Future<Dashboard> _data = Dashboard.load();

  Future<void> _reload() async {
    final next = Dashboard.load();
    setState(() => _data = next);
    await next.catchError((_) => const Dashboard(bills: [], savings: {}));
  }

  Future<void> _openScanner() async {
    final choice = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .55),
      isScrollControlled: true,
      builder: (_) => const ScanSheet(),
    );
    if (choice == null || !mounted) return;
    Uint8List? bytes;
    try {
      bytes = await ScanService.capture(fromGallery: choice);
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (bytes == null || !mounted) return;
    await Navigator.of(context).push(smoothRoute<void>(AnalysisScreen(bytes: bytes)));
    if (mounted) _reload();
  }

  Future<void> _openBill(Bill bill) async {
    await Navigator.of(context).push(smoothRoute<void>(ResultScreen(billId: bill.id)));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeTab(
        data: _data,
        onRefresh: _reload,
        onScan: _openScanner,
        onOpenBill: _openBill,
        onSeeAll: () => setState(() => _tab = 1),
        onOpenAccount: () => setState(() => _tab = 3),
      ),
      HistoryTab(data: _data, onRefresh: _reload, onOpenBill: _openBill, onScan: _openScanner),
      SavingsTab(data: _data, onRefresh: _reload, onOpenBill: _openBill, onScan: _openScanner),
      const AccountScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: AuroraBackground(
        intensity: .55,
        child: Stack(
          children: [
            for (var i = 0; i < pages.length; i++)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: i != _tab,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOut,
                    opacity: i == _tab ? 1 : 0,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutCubic,
                      offset: Offset(0, i == _tab ? 0 : .015),
                      child: TickerMode(enabled: i == _tab, child: pages[i]),
                    ),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.bottomCenter,
              child: GlassTabBar(
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
                tabs: const [
                  GlassTab(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Accueil'),
                  GlassTab(
                      icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Factures'),
                  GlassTab(icon: Icons.savings_outlined, activeIcon: Icons.savings_rounded, label: 'Économies'),
                  GlassTab(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Compte'),
                ],
                center: _ScanFab(onTap: _openScanner),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bouton scanner central : disque vert qui dépasse de la barre, avec ondes.
class _ScanFab extends StatelessWidget {
  const _ScanFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -14),
      child: PulseRings(
        size: 96,
        child: Pressable(
          onTap: onTap,
          scale: .9,
          child: Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.primary,
              border: Border.all(color: Colors.white.withValues(alpha: .35), width: 1.5),
              boxShadow: [
                BoxShadow(color: AppColors.green.withValues(alpha: .55), blurRadius: 26, offset: const Offset(0, 8)),
              ],
            ),
            child: const Icon(Icons.document_scanner_rounded, color: AppColors.background, size: 28),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────── Feuille « Scanner » ───────────────────────────

/// Feuille de choix avant le scan : renvoie false (caméra) ou true (photos).
class ScanSheet extends StatelessWidget {
  const ScanSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, MediaQuery.paddingOf(context).bottom + 12),
      child: LiquidGlass(
        radius: 34,
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .25),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Reveal(child: Center(child: ScanIllustration(size: 150))),
            const SizedBox(height: 18),
            const Reveal(
              index: 1,
              child: Text(
                'Scanne ta facture',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.6),
              ),
            ),
            const SizedBox(height: 6),
            const Reveal(
              index: 2,
              child: Text(
                'Le scanner détecte la page tout seul, la redresse et déclenche quand c’est net.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, height: 1.4),
              ),
            ),
            const SizedBox(height: 16),
            const Reveal(
              index: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Tip(icon: Icons.light_mode_outlined, label: 'Bonne lumière'),
                  SizedBox(width: 8),
                  _Tip(icon: Icons.crop_free_rounded, label: 'Page entière'),
                  SizedBox(width: 8),
                  _Tip(icon: Icons.euro_rounded, label: 'Montant visible'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Reveal(
              index: 4,
              child: GradientButton(
                label: 'Ouvrir le scanner',
                icon: Icons.document_scanner_rounded,
                onTap: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(height: 10),
            Reveal(
              index: 5,
              child: GlassButton(
                label: 'Importer depuis Photos',
                icon: Icons.photo_library_outlined,
                onTap: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: AppColors.green),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

/// Facture stylisée avec un faisceau laser qui la balaie et des coins de
/// cadrage qui « respirent ».
class ScanIllustration extends StatefulWidget {
  const ScanIllustration({super.key, this.size = 160});

  final double size;

  @override
  State<ScanIllustration> createState() => _ScanIllustrationState();
}

class _ScanIllustrationState extends State<ScanIllustration> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.size * .72, h = widget.size;
    return SizedBox(
      width: widget.size,
      height: h,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_controller.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              // La facture.
              Container(
                width: w,
                height: h * .9,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF7F3),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .4), blurRadius: 20)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _line(.45, AppColors.greenDark),
                    const SizedBox(height: 8),
                    for (final f in const [.9, .7, .8, .55]) ...[_line(f, const Color(0xFFB9C9C1)), const SizedBox(height: 6)],
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _line(.3, const Color(0xFFB9C9C1), width: w),
                        Text('84,90 €',
                            style: TextStyle(
                                fontSize: w * .11, fontWeight: FontWeight.w900, color: const Color(0xFF0B1C16))),
                      ],
                    ),
                  ],
                ),
              ),
              // Coins de cadrage.
              SizedBox(
                width: w + 18 + 6 * t,
                height: h * .9 + 18 + 6 * t,
                child: CustomPaint(painter: _CornersPainter()),
              ),
              // Faisceau.
              Positioned(
                top: h * .05 + (h * .85) * t,
                child: Container(
                  width: w + 10,
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: AppColors.greenLight,
                    boxShadow: [
                      BoxShadow(color: AppColors.green.withValues(alpha: .9), blurRadius: 14, spreadRadius: 2),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _line(double fraction, Color color, {double? width}) => FractionallySizedBox(
        widthFactor: width == null ? fraction : null,
        child: Container(
          width: width == null ? null : width * fraction,
          height: 6,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
      );
}

class _CornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.green
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const l = 22.0;
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, l)
      ..lineTo(0, 0)
      ..lineTo(l, 0)
      ..moveTo(w - l, 0)
      ..lineTo(w, 0)
      ..lineTo(w, l)
      ..moveTo(w, h - l)
      ..lineTo(w, h)
      ..lineTo(w - l, h)
      ..moveTo(l, h)
      ..lineTo(0, h)
      ..lineTo(0, h - l);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────── Ligne de facture ───────────────────────────

/// Ligne de facture (accueil, historique, économies).
class BillTile extends StatelessWidget {
  const BillTile({super.key, required this.bill, required this.onTap, this.savings});

  final Bill bill;
  final double? savings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final saving = savings ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        onTap: onTap,
        scale: .97,
        child: LiquidGlass(
          radius: 22,
          shadow: false,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              CategoryBadge(category: bill.category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(bill.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    const SizedBox(height: 2),
                    Text(
                      [categoryLabel(bill.category), if (bill.createdAt != null) _shortDate(bill.createdAt!)]
                          .join(' · '),
                      style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(bill.total != null ? euros(bill.total!) : '—',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  if (saving >= 1) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.green.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('−${euros(saving, decimals: 0)}/an',
                          style: const TextStyle(color: AppColors.greenLight, fontSize: 11, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _shortDate(DateTime d) {
  const months = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
  final local = d.toLocal();
  return '${local.day} ${months[local.month - 1]}';
}

/// Pastille colorée de la catégorie.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = 44});

  final String category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(category);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: .35), color.withValues(alpha: .12)],
        ),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Icon(categoryIcon(category), color: color, size: size * .5),
    );
  }
}

Color categoryColor(String category) {
  switch (category) {
    case 'electricite':
    case 'energie_duale':
      return const Color(0xFFFACC15);
    case 'gaz':
      return const Color(0xFFFB923C);
    case 'telecom_mobile':
      return const Color(0xFFA78BFA);
    case 'telecom_internet':
      return const Color(0xFF38BDF8);
    case 'assurance_auto':
    case 'assurance_habitation':
    case 'assurance_sante':
      return const Color(0xFFF472B6);
    case 'eau':
      return const Color(0xFF22D3EE);
    case 'banque':
      return const Color(0xFF94A3B8);
    default:
      return AppColors.green;
  }
}

IconData categoryIcon(String category) {
  switch (category) {
    case 'electricite':
    case 'energie_duale':
      return Icons.bolt_rounded;
    case 'gaz':
      return Icons.local_fire_department_rounded;
    case 'telecom_mobile':
      return Icons.smartphone_rounded;
    case 'telecom_internet':
      return Icons.wifi_rounded;
    case 'assurance_auto':
      return Icons.directions_car_rounded;
    case 'assurance_habitation':
      return Icons.home_rounded;
    case 'assurance_sante':
      return Icons.health_and_safety_rounded;
    case 'banque':
      return Icons.account_balance_rounded;
    case 'eau':
      return Icons.water_drop_rounded;
    default:
      return Icons.receipt_long_rounded;
  }
}

/// Titre de page (grand, façon iOS).
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subtitle != null)
                  Text(subtitle!, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                Text(title, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Espace à laisser sous les listes pour la barre d'onglets flottante.
const double tabBarClearance = 130;

void lightTap() => HapticFeedback.selectionClick();
