import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../services/bill_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'account_screen.dart';
import 'analysis_screen.dart';
import 'result_screen.dart';

/// Structure principale : Accueil · Historique · Compte.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  // Incrémenté après chaque analyse : force le rechargement des listes.
  int _refresh = 0;

  Future<void> _scan(ImageSource source) async {
    final XFile? photo;
    try {
      // image_picker convertit en JPEG redimensionné (HEIC compris).
      photo = await ImagePicker().pickImage(source: source, maxWidth: 2000, maxHeight: 2000, imageQuality: 85);
    } catch (e) {
      if (mounted) {
        showError(
          context,
          source == ImageSource.camera
              ? 'Accès à l’appareil photo refusé. Autorise-le dans Réglages › MyFakt.'
              : 'Accès aux photos refusé. Autorise-le dans Réglages › MyFakt.',
        );
      }
      return;
    }
    if (photo == null || !mounted) return;
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AnalysisScreen(bytes: bytes)));
    if (mounted) setState(() => _refresh++);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(key: ValueKey('home$_refresh'), onScan: _scan, onSeeAll: () => setState(() => _tab = 1)),
      _HistoryTab(key: ValueKey('history$_refresh')),
      const AccountScreen(),
    ];
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: Aurora(
        child: IndexedStack(index: _tab, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Compte',
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Accueil ───────────────────────────

class _HomeTab extends StatefulWidget {
  const _HomeTab({super.key, required this.onScan, required this.onSeeAll});

  final Future<void> Function(ImageSource) onScan;
  final VoidCallback onSeeAll;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  late Future<List<Bill>> _bills = BillService.instance.list(limit: 3);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() => _bills = BillService.instance.list(limit: 3));
          await _bills.catchError((_) => <Bill>[]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          children: [
            Row(
              children: [
                const AppLogo(size: 34),
                const SizedBox(width: 10),
                Text('myfakt', style: AppType.display(24, weight: 520)),
                Text('.', style: AppType.display(24, weight: 520, color: AppColors.green)),
              ],
            ),
            const SizedBox(height: 34),
            const Reveal(child: Kicker('Analyse de factures')),
            const SizedBox(height: 14),
            Reveal(
              delay: 80,
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Ta facture\ncache peut-être '),
                    TextSpan(
                      text: 'quelque chose.',
                      style: AppType.display(44, italic: true, weight: 380, color: AppColors.green, height: 1.0),
                    ),
                  ],
                ),
                style: AppType.display(44, weight: 330, height: 1.0),
              ),
            ),
            const SizedBox(height: 26),
            Reveal(delay: 180, child: _ScanCard(onScan: widget.onScan)),
            const SizedBox(height: 18),
            const Reveal(delay: 280, child: _StepsCard()),
            const SizedBox(height: 30),
            Row(
              children: [
                const Expanded(child: SectionTitle('Dernières factures')),
                TextButton(onPressed: widget.onSeeAll, child: const Text('Tout voir')),
              ],
            ),
            FutureBuilder<List<Bill>>(
              future: _bills,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return Text(friendlyError(snap.error!), style: const TextStyle(color: AppColors.muted));
                }
                final bills = snap.data ?? const <Bill>[];
                if (bills.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Aucune facture pour l’instant. Scanne ta première facture d’électricité, de box ou d’assurance.',
                        style: TextStyle(color: AppColors.muted, height: 1.4),
                      ),
                    ),
                  );
                }
                return Column(children: [for (final b in bills) BillTile(bill: b)]);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanCard extends StatelessWidget {
  const _ScanCard({required this.onScan});

  final Future<void> Function(ImageSource) onScan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [const Color(0xFF0F2A20).withValues(alpha: .9), const Color(0xFF07110D).withValues(alpha: .9)],
        ),
        border: Border.all(color: AppColors.green.withValues(alpha: .35)),
        boxShadow: [BoxShadow(color: AppColors.green.withValues(alpha: .12), blurRadius: 60, spreadRadius: -10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ScanFrame(radius: 18, child: _MiniBill()),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => onScan(ImageSource.camera),
            icon: const Icon(Icons.document_scanner_rounded),
            label: const Text('Scanner une facture'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => onScan(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Choisir une photo'),
          ),
        ],
      ),
    );
  }
}

/// Facture papier stylisée (illustration du scan).
class _MiniBill extends StatelessWidget {
  const _MiniBill();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Illustration : une facture prête à être scannée',
      excludeSemantics: true,
      child: Container(
        color: const Color(0xFF0A1511),
        padding: const EdgeInsets.fromLTRB(34, 26, 34, 0),
        height: 214,
        // La facture « sort » du cadre : elle est coupée en bas, quelle que soit la taille du texte.
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: double.infinity,
            child: Transform.rotate(
              angle: -.03,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: .6), blurRadius: 30, offset: const Offset(0, 14)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Électricité',
                          style: TextStyle(
                            color: AppColors.paperInk,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: -.4,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'N° 88412',
                          style: AppType.label(size: 8, color: AppColors.paperInk.withValues(alpha: .6)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(height: 1.5, color: AppColors.paperInk),
                    const LeaderRow(label: 'Abonnement', value: '17,70 €', dark: false),
                    const LeaderRow(label: 'Conso 412 kWh', value: '68,40 €', dark: false),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('À PAYER', style: AppType.label(size: 9, color: AppColors.paperInk)),
                        const Spacer(),
                        Text('94,30 €', style: AppType.display(26, color: AppColors.paperInk, weight: 420)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepsCard extends StatelessWidget {
  const _StepsCard();

  @override
  Widget build(BuildContext context) {
    Widget step(String n, String title, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 54,
            child: Text(n, style: AppType.display(34, weight: 300, color: AppColors.green.withValues(alpha: .85))),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppType.display(19, weight: 450)),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Column(
          children: [
            step('01', 'Une photo', 'Ta facture, bien à plat, montant visible'),
            const Divider(),
            step('02', 'Lue ligne à ligne', 'Fournisseur, montant, période, consommation'),
            const Divider(),
            step('03', 'Comparée, chiffrée', 'Face aux prix publics de ta région'),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── Historique ───────────────────────────

class _HistoryTab extends StatefulWidget {
  const _HistoryTab({super.key});

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  late Future<List<Bill>> _bills = BillService.instance.list();

  void _reload() => setState(() => _bills = BillService.instance.list());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Historique')),
      body: FutureBuilder<List<Bill>>(
        future: _bills,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return MessageView(
              icon: Icons.wifi_off_rounded,
              title: 'Chargement impossible',
              body: friendlyError(snap.error!),
              actionLabel: 'Réessayer',
              onAction: _reload,
            );
          }
          final bills = snap.data ?? const <Bill>[];
          if (bills.isEmpty) {
            return const MessageView(
              icon: Icons.receipt_long_outlined,
              title: 'Aucune facture',
              body: 'Tes factures scannées apparaîtront ici.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _bills.catchError((_) => <Bill>[]);
            },
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              itemCount: bills.length,
              itemBuilder: (_, i) => BillTile(bill: bills[i]),
            ),
          );
        },
      ),
    );
  }
}

/// Ligne de facture (accueil + historique) → écran résultat.
class BillTile extends StatelessWidget {
  const BillTile({super.key, required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(12)),
            child: Icon(categoryIcon(bill.category), color: AppColors.green),
          ),
          title: Text(
            bill.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(categoryLabel(bill.category), style: const TextStyle(color: AppColors.muted)),
          trailing: Text(bill.total != null ? euros(bill.total!) : '—', style: AppType.data(size: 15)),
          onTap: () =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ResultScreen(billId: bill.id))),
        ),
      ),
    );
  }
}

IconData categoryIcon(String category) {
  switch (category) {
    case 'electricite':
    case 'energie_duale':
      return Icons.bolt_rounded;
    case 'gaz':
      return Icons.local_fire_department_outlined;
    case 'telecom_mobile':
      return Icons.smartphone_rounded;
    case 'telecom_internet':
      return Icons.wifi_rounded;
    case 'assurance_auto':
      return Icons.directions_car_outlined;
    case 'assurance_habitation':
      return Icons.home_outlined;
    case 'assurance_sante':
      return Icons.health_and_safety_outlined;
    case 'banque':
      return Icons.account_balance_outlined;
    case 'eau':
      return Icons.water_drop_outlined;
    default:
      return Icons.receipt_long_outlined;
  }
}
