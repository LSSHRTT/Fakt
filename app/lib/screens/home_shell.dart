
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../radar.dart';
import '../radar_archive.dart';
import '../services/auth_service.dart';
import '../services/bill_service.dart';
import '../services/billing_service.dart';
import '../services/notification_service.dart';
import '../services/scan_service.dart';
import '../streak.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'account_screen.dart';
import 'analysis_screen.dart';
import 'history_tab.dart';
import 'import_screen.dart';
import 'paywall_screen.dart';
import 'home_tab.dart';
import 'result_screen.dart';
import 'radar_screen.dart';
import 'search_screen.dart';
import '../ui/app_icons.dart';
import '../ui/privacy_promise.dart';

/// Les montants lus gardent leur devise. Seules les comparaisons sont en euros.
String billMoney(Bill bill, double value) {
  final currency = bill.currency.trim().toUpperCase();
  final amount = euros(value);
  if (currency == 'EUR') return amount;
  return amount.replaceFirst('€', currency.isEmpty ? 'devise inconnue' : currency);
}

/// Données partagées par les onglets : factures + économies détectées +
/// compteur d'analyses. Les factures en cours de suppression (« Annuler »
/// encore possible) sont masquées via [hidden].
class Dashboard {
  const Dashboard({
    required List<Bill> bills,
    required Map<String, double> savings,
    this.usage,
    this.archive,
    this.hidden = const {},
  })  : _bills = bills,
        _savings = savings;

  final List<Bill> _bills;
  final Map<String, double> _savings;
  final RadarArchive? archive;
  final ScanUsage? usage;
  final Set<String> hidden;

  List<Bill> get bills => [for (final b in _bills) if (!hidden.contains(b.id)) b];
  Map<String, double> get savings => {
        for (final e in _savings.entries)
          if (!hidden.contains(e.key)) e.key: e.value,
      };

  // L’historique, les gains déjà réalisés et les justificatifs de Fakto
  // gardent les factures originales. Seul le potentiel écarte les archives.
  Map<String, double> get potentialSavings {
    // Trois mois du même contrat ne permettent de changer qu’une fois.
    final active = Radar(bills).excluding(archive?.value ?? const <String>{});
    final excluded = archive?.archivedBills ?? const <String>{};
    return {
      for (final c in active.contracts)
        if (c.bill.currency == 'EUR' && !excluded.contains(c.bill.id) && _savings.containsKey(c.bill.id))
          c.bill.id: _savings[c.bill.id]!,
    };
  }

  double get totalSavings => potentialSavings.values.fold(0, (a, b) => a + b);

  /// La facture par laquelle commencer : la plus grosse économie possible.
  Bill? get bestSaving {
    final gains = potentialSavings;
    Bill? best;
    for (final b in bills) {
      final gain = gains[b.id] ?? 0;
      if (gain >= 1 && (best == null || gain > gains[best.id]!)) best = b;
    }
    return best;
  }

  /// Série mensuelle, calculée à partir des dates de scan des factures.
  Streak get streak => Streak.fromDates([
        for (final b in bills)
          if (b.createdAt != null) b.createdAt!,
      ]);

  static Future<Dashboard> load([Set<String> hidden = const {}]) async {
    final user = AuthService.instance.user;
    final service = BillService.instance;
    final bills = service.list();
    final savings = service.savingsByBill().catchError((_) => <String, double>{});
    // Compteur indisponible (migration pas encore passée…) : on le masque.
    final usage = service.usage().then<ScanUsage?>((u) => u).catchError((_) => null);
    final rows = await bills;
    final archive = user == null
        ? null
        : await RadarArchive.load(
            user.id,
            contracts: Radar(rows).contracts,
            remote: SupabaseArchiveStore(user.id),
          );
    final estimates = await savings;
    final currentUsage = await usage;
    if (user?.id != AuthService.instance.user?.id) throw StateError('Session expirée');
    return Dashboard(
      bills: rows,
      savings: estimates,
      usage: currentUsage,
      hidden: hidden,
      archive: archive,
    );
  }
}

/// Structure principale : Accueil et Factures, avec le bouton Scanner au milieu,
/// dans une barre de verre flottante. Le compte s'ouvre depuis l'accueil.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  int _tab = 0;

  /// Montée du nouvel onglet (un seul contrôleur pour toute la coque).
  late final AnimationController _tabIn =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 320), value: 1);

  void _selectTab(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) _tabIn.forward(from: 0);
  }
  final Set<String> _hidden = {};
  final _masked = ValueNotifier(false);
  late Future<Dashboard> _data;
  late Future<Map<String, dynamic>?> _profile = AuthService.instance.profile();
  RadarArchive? _archive;
  int _loadId = 0;

  void _refreshEstimates() {
    if (mounted) setState(() {});
  }

  Future<Dashboard> _loadDashboard() async {
    final id = ++_loadId;
    final dashboard = await Dashboard.load(_hidden);
    if (mounted && id == _loadId) {
      _archive?.removeListener(_refreshEstimates);
      _archive = dashboard.archive;
      _archive?.addListener(_refreshEstimates);
    }
    return dashboard;
  }

  Future<void> _reload() async {
    final next = _loadDashboard();
    setState(() {
      _data = next;
    });
    await next.catchError((_) => const Dashboard(bills: [], savings: {}));
  }

  @override
  void initState() {
    super.initState();
    _data = _loadDashboard();
    // Écoute les achats dès la connexion (dont ceux restés à valider).
    BillingService.instance.start().catchError((_) {});
    BillingService.instance.premiumGranted.addListener(_onPremium);
    NotificationService.refresh();
  }

  void _onPremium() {
    if (mounted && BillingService.instance.premiumGranted.value) _reload();
  }

  /// Ouvre le paywall ; recharge le compteur si l'abonnement est validé.
  Future<bool> _goPremium({PaywallReason reason = PaywallReason.browse, ScanUsage? checkedUsage}) async {
    final d = await _data.then<Dashboard?>((d) => d).catchError((_) => null);
    if (!mounted) return false;
    final ok = await showPaywall(
      context,
      reason: reason,
      savingsFound: d?.totalSavings ?? 0,
      freeLimit: (checkedUsage ?? d?.usage)?.limit,
      resetsOn: (checkedUsage ?? d?.usage)?.resetsOn,
    );
    if (ok && mounted) await _reload();
    return ok;
  }

  Future<void> _openScanner() async {
    // Un compteur épuisé peut dater du mois précédent ou précéder un
    // changement de formule. Ne jamais revendre Premium pour débloquer Premium.
    final dashboard = await _data.then<Dashboard?>((d) => d).catchError((_) => null);
    var usage = dashboard?.usage;
    if (!mounted) return;
    if (usage != null && usage.exhausted) {
      final ScanUsage current;
      try {
        current = await BillService.instance.usage();
      } catch (_) {
        if (mounted) showError(context, 'Impossible de vérifier tes analyses. Réessaie dans un instant.');
        return;
      }
      if (!mounted) return;
      if (current.exhausted && current.isPremium) {
        showError(context, 'Tes ${current.limit} analyses Premium sont utilisées. '
            'Elles reviennent ${firstOfMonthLabel(current.resetsOn)}.');
        return;
      }
      if (current.exhausted) {
        final ok = await _goPremium(reason: PaywallReason.quota, checkedUsage: current);
        if (!ok || !mounted) return;
      } else {
        _reload();
      }
      // Compteur à jour dans la feuille, abonnement tout juste pris compris.
      usage = (await _data.then<Dashboard?>((d) => d).catchError((_) => null))?.usage;
    }
    if (!mounted) return;
    final choice = await showModalBottomSheet<ScanSource>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .55),
      isScrollControlled: true,
      builder: (_) => ScanSheet(first: dashboard?.bills.isEmpty ?? false, usage: usage),
    );
    if (choice == null || !mounted) return;
    final ownerId = AuthService.instance.user?.id;
    if (ownerId == null) {
      showError(context, const UserFacingError('Reconnecte-toi pour importer tes factures.'));
      return;
    }
    SingleImport? single;
    try {
      if (choice == ScanSource.files) {
        final files = await ScanService.pickFiles();
        if (files.isEmpty || !mounted || AuthService.instance.user?.id != ownerId) return;
        single = await Navigator.of(context).push(smoothRoute<SingleImport>(
          ImportScreen(files: files, ownerId: ownerId),
        ));
      } else {
        final pages = await ScanService.capture(fromGallery: choice == ScanSource.photos);
        if (pages.isEmpty || !mounted || AuthService.instance.user?.id != ownerId) return;
        single = await Navigator.of(context).push(smoothRoute<SingleImport>(
          AnalysisScreen(pages: pages, returnResult: true),
        ));
      }
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (!mounted || AuthService.instance.user?.id != ownerId) return;
    if (single != null) {
      await Navigator.of(context).push(smoothRoute<void>(ResultScreen(
        billId: single.billId,
        bill: single.bill,
        comparison: single.comparison,
        onDelete: _deleteBill,
        onScanAnother: _openScanner,
      )));
    }
    if (mounted && AuthService.instance.user?.id == ownerId) _reload();
  }

  Future<void> _openAccount() async {
    await Navigator.of(context).push(smoothRoute<void>(
      AccountScreen(data: _data, onGoPremium: _goPremium, onScan: _openScanner),
    ));
    // Prénom ou objectif changés : l'accueil les reprend.
    if (!mounted) return;
    final profile = AuthService.instance.profile();
    setState(() {
      _profile = profile;
    });
  }

  Future<void> _openPlans() async {
    final d = await _data.then<Dashboard?>((d) => d).catchError((_) => null);
    if (d == null || !mounted) return;
    await Navigator.of(context).push(smoothRoute<void>(RadarScreen(
      radar: Radar(d.bills),
      archive: d.archive,
      savings: d.savings,
      hidden: _masked.value,
      onOpenBill: _openBill,
    )));
  }

  void _search() => Navigator.of(context).push(smoothRoute<void>(const SearchScreen()));

  Future<void> _openBill(Bill bill) async {
    await Navigator.of(context).push(smoothRoute<void>(
      ResultScreen(billId: bill.id, onDelete: _deleteBill, onScanAnother: _openScanner),
    ));
    if (mounted) _reload();
  }

  /// Supprime avec un filet de sécurité : la facture disparaît tout de suite,
  /// mais on ne la supprime vraiment qu'après 4 s sans « Annuler ».
  void _deleteBill(Bill bill) {
    HapticFeedback.mediumImpact();
    setState(() => _hidden.add(bill.id));
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final name = (bill.provider ?? '').trim();
    messenger
        .showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, tabBarClearance - 18),
            duration: const Duration(seconds: 4),
            backgroundColor: AppColors.surfaceHigh,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            content: Row(
              children: [
                const AppIcon(AppIcons.delete, size: 20, color: AppColors.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name.isEmpty ? 'Facture supprimée' : 'Facture $name supprimée',
                    style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            action: SnackBarAction(label: 'Annuler', textColor: AppColors.greenLight, onPressed: () {}),
          ),
        )
        .closed
        .then((reason) async {
      if (reason == SnackBarClosedReason.action) {
        HapticFeedback.selectionClick();
        if (mounted) setState(() => _hidden.remove(bill.id));
        return;
      }
      try {
        await BillService.instance.deleteBill(bill.id);
        if (mounted) _reload();
      } catch (e) {
        if (!mounted) return;
        setState(() => _hidden.remove(bill.id));
        showError(context, e);
      }
    });
  }

  @override
  void dispose() {
    _archive?.removeListener(_refreshEstimates);
    BillingService.instance.premiumGranted.removeListener(_onPremium);
    _tabIn.dispose();
    _masked.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeTab(
        data: _data,
        profile: _profile,
        hidden: _masked,
        onRefresh: _reload,
        onScan: _openScanner,
        onSearch: _search,
        onOpenBill: _openBill,
        onOpenPlans: _openPlans,
        onOpenAccount: _openAccount,
        onGoPremium: _goPremium,
      ),
      HistoryTab(
        data: _data,
        hidden: _masked,
        onRefresh: _reload,
        onOpenBill: _openBill,
        onOpenPlans: _openPlans,
        onScan: _openScanner,
        onDeleteBill: _deleteBill,
      ),
    ];
    return Scaffold(
      extendBody: true,
      body: AuroraBackground(
        intensity: .4,
        child: Stack(
          children: [
            // Onglets gardés en mémoire (défilement conservé), mais seul
            // l'onglet visible est mis en page et dessiné. Le nouvel onglet
            // monte de quelques pixels : pas de fondu, qui obligerait à
            // recomposer tous les verres de la page.
            for (var i = 0; i < pages.length; i++)
              Positioned.fill(
                child: Offstage(
                  offstage: i != _tab,
                  child: AnimatedBuilder(
                    animation: _tabIn,
                    child: TickerMode(enabled: i == _tab, child: pages[i]),
                    builder: (context, child) => Transform.translate(
                      offset: Offset(0, i == _tab ? 14 * (1 - Curves.easeOutCubic.transform(_tabIn.value)) : 0),
                      child: child,
                    ),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.bottomCenter,
              child: GlassTabBar(
                index: _tab,
                onChanged: _selectTab,
                tabs: const [
                  GlassTab(icon: AppIcons.home, label: 'Accueil'),
                  GlassTab(icon: AppIcons.bills, label: 'Factures'),
                ],
                onScan: _openScanner,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── Feuille « Scanner » ───────────────────────────

/// D'où vient la facture.
enum ScanSource { camera, photos, files }

/// Feuille de choix avant le scan : scanner, Photos ou Fichiers.
class ScanSheet extends StatelessWidget {
  const ScanSheet({super.key, this.addPage = false, this.first = false, this.usage});

  /// Premier scan : conseils photo, import de plusieurs factures, accord des proches.
  final bool first;

  /// Analyses restantes, affichées au moment où elles comptent.
  final ScanUsage? usage;

  /// La page qui manque à une facture déjà lue : photo seulement.
  final bool addPage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, MediaQuery.paddingOf(context).bottom + 12),
      child: LiquidGlass(
        radius: 34,
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        child: SingleChildScrollView(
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
              Reveal(
                index: 1,
                child: Text(
                  addPage ? 'Ajoute la page qui manque' : 'Scanne ta facture',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.6),
                ),
              ),
              if (!addPage) ...[
                const SizedBox(height: 8),
                const Reveal(
                  index: 1,
                  child: Text(
                    'Plusieurs pages ? Prends-les à la suite, c’est un seul scan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700, height: 1.4),
                  ),
                ),
              ],
              if (addPage || first) ...[
                const SizedBox(height: 6),
                Reveal(
                  index: 2,
                  child: Text(
                    addPage
                        ? 'C’est le même scan : il ne compte pas en plus.'
                        : 'Avec Fichiers, importe plusieurs factures à la fois. Pour une facture au nom d’un autre membre de ton foyer, demande-lui son accord.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ),
                const SizedBox(height: 16),
                const Reveal(
                  index: 3,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Tip(icon: AppIcons.sun, label: 'Bonne lumière'),
                      SizedBox(width: 8),
                      _Tip(icon: AppIcons.crop, label: 'Page entière'),
                      SizedBox(width: 8),
                      _Tip(icon: AppIcons.euro, label: 'Montant visible'),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Reveal(
                index: 4,
                child: GradientButton(
                  label: 'Prendre en photo',
                  icon: AppIcons.camera,
                  onTap: () => Navigator.of(context).pop(ScanSource.camera),
                ),
              ),
              const SizedBox(height: 10),
              Reveal(
                index: 5,
                child: Row(
                  children: [
                    Expanded(
                      child: GlassButton(
                        label: 'Photos',
                        icon: AppIcons.gallery,
                        onTap: () => Navigator.of(context).pop(ScanSource.photos),
                      ),
                    ),
                    if (!addPage) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: GlassButton(
                          label: 'Fichiers',
                          icon: AppIcons.document,
                          onTap: () => Navigator.of(context).pop(ScanSource.files),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!addPage && usage != null && (!usage!.isPremium || usage!.left <= 10))
                Text(
                  quotaLabel(usage!),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              const PrivacyPromiseLink(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.label});

  final AppIconData icon;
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
            AppIcon(icon, size: 18, color: AppColors.text),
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
    return RepaintBoundary(
      child: SizedBox(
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
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('84,90 €',
                                style: TextStyle(
                                    fontSize: w * .11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -w * .004,
                                    color: const Color(0xFF0B1C16))),
                          ),
                        ),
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
  const BillTile({super.key, required this.bill, required this.onTap, this.savings, this.hideAmounts=false});
  final bool hideAmounts;

  final Bill bill;
  final double? savings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final saving = bill.currency == 'EUR' ? savings ?? 0.0 : 0.0;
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
              // Grand texte sur petit écran : le montant rétrécit au lieu de déborder.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .32),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(hideAmounts ? '••••' : bill.total != null ? billMoney(bill, bill.total!) : '—',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      if (!hideAmounts && saving >= 1) ...[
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
                ),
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

/// Pastille de catégorie : un carré de verre neutre, une icône blanche fine et
/// une lueur douce de la couleur de la catégorie, qui la distingue sans
/// transformer la liste en arc-en-ciel.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = 44});

  final String category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(category);
    final radius = BorderRadius.circular(size * .3);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: Colors.white.withValues(alpha: .06),
        border: Border.all(color: Colors.white.withValues(alpha: .10)),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, .9),
                    radius: .9,
                    colors: [color.withValues(alpha: .38), color.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
            AppIcon(categoryIcon(category), color: Colors.white, size: size * .46, strokeWidth: 1.6),
          ],
        ),
      ),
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

AppIconData categoryIcon(String category) {
  switch (category) {
    case 'electricite':
    case 'energie_duale':
      return AppIcons.energy;
    case 'gaz':
      return AppIcons.gas;
    case 'telecom_mobile':
      return AppIcons.mobile;
    case 'telecom_internet':
      return AppIcons.internet;
    case 'assurance_auto':
      return AppIcons.car;
    case 'assurance_habitation':
      return AppIcons.home;
    case 'assurance_sante':
      return AppIcons.health;
    case 'banque':
      return AppIcons.bank;
    case 'eau':
      return AppIcons.water;
    default:
      return AppIcons.bills;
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
