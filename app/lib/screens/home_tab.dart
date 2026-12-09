import 'package:flutter/material.dart';

import '../models.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart';
import '../ui/app_icons.dart';
import '../ui/mascot.dart';
import '../services/bill_service.dart' show ScanUsage;

/// Accueil : bonjour, compteur d'économies, grand bouton scanner, catégories,
/// dernières factures.
class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.data,
    required this.onRefresh,
    required this.onScan,
    required this.onOpenBill,
    required this.onSeeAll,
    required this.onOpenAccount,
    required this.onGoPremium,
  });

  final Future<Dashboard> data;
  final Future<void> Function() onRefresh;
  final VoidCallback onScan;
  final ValueChanged<Bill> onOpenBill;
  final VoidCallback onSeeAll;
  final VoidCallback onOpenAccount;
  final VoidCallback onGoPremium;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final Future<Map<String, dynamic>?> _profile = AuthService.instance.profile();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.green,
        backgroundColor: AppColors.surface,
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, tabBarClearance),
          children: [
            Reveal(child: _Greeting(profile: _profile, onOpenAccount: widget.onOpenAccount)),
            const SizedBox(height: 20),
            FutureBuilder<Dashboard>(
              future: widget.data,
              builder: (context, snap) {
                final loading = !snap.hasData && !snap.hasError;
                final data = snap.data;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Reveal(
                      index: 1,
                      child: loading
                          ? const Skeleton(height: 168, radius: 28)
                          : _SavingsHero(data: data, error: snap.hasError),
                    ),
                    const SizedBox(height: 16),
                    Reveal(index: 2, child: _ScanCard(onScan: widget.onScan, onGoPremium: widget.onGoPremium, usage: data?.usage)),
                    const SizedBox(height: 26),
                    const Reveal(index: 3, child: SectionTitle('On compare')),
                    const Reveal(index: 4, child: _CategoryStrip()),
                    const SizedBox(height: 22),
                    Reveal(
                      index: 5,
                      child: Row(
                        children: [
                          const Expanded(child: SectionTitle('Dernières factures')),
                          if ((data?.bills.length ?? 0) > 3)
                            TextButton(onPressed: widget.onSeeAll, child: const Text('Tout voir')),
                        ],
                      ),
                    ),
                    if (loading)
                      for (var i = 0; i < 3; i++)
                        const Padding(padding: EdgeInsets.only(bottom: 10), child: Skeleton(height: 70))
                    else if (snap.hasError)
                      ProblemView.fromError(snap.error!, onRetry: widget.onRefresh, compact: true)
                    else if (data!.bills.isEmpty)
                      Reveal(index: 6, child: _EmptyBills(onScan: widget.onScan))
                    else
                      for (var i = 0; i < data.bills.length && i < 3; i++)
                        Reveal(
                          index: 6 + i,
                          child: BillTile(
                            bill: data.bills[i],
                            savings: data.savings[data.bills[i].id],
                            onTap: () => widget.onOpenBill(data.bills[i]),
                          ),
                        ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.profile, required this.onOpenAccount});

  final Future<Map<String, dynamic>?> profile;
  final VoidCallback onOpenAccount;

  String get _hello {
    final h = DateTime.now().hour;
    if (h < 5 || h >= 18) return 'Bonsoir';
    return 'Bonjour';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: profile,
      builder: (context, snap) {
        final name = (snap.data?['full_name'] as String?)?.trim();
        final email = AuthService.instance.user?.email ?? '';
        final initial = (name != null && name.isNotEmpty ? name : email);
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name != null && name.isNotEmpty ? '$_hello $name 👋' : '$_hello 👋',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -.8),
                  ),
                  const Text('Prêt à faire baisser tes factures ?',
                      style: TextStyle(color: AppColors.muted, fontSize: 14.5)),
                ],
              ),
            ),
            Pressable(
              onTap: onOpenAccount,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .10),
                  border: Border.all(color: Colors.white.withValues(alpha: .18)),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial.isEmpty ? '?' : initial.characters.first.toUpperCase(),
                  style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w900, fontSize: 19),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Grande carte « Économies détectées », bord tournant + compteur.
class _SavingsHero extends StatelessWidget {
  const _SavingsHero({required this.data, required this.error});

  final Dashboard? data;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final total = data?.totalSavings ?? 0;
    final count = data?.bills.length ?? 0;
    return SpinningBorder(
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        decoration: const BoxDecoration(gradient: AppGradients.hero),
        child: Stack(
          children: [
            // Entièrement dans la carte : rien n'est rogné par le bord.
            Positioned(
              right: 0,
              top: 0,
              child: Opacity(
                opacity: .95,
                child: Floating(amplitude: 4, child: const AppLogo(size: 56)),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ÉCONOMIES DÉTECTÉES',
                  style: TextStyle(
                      color: AppColors.muted, fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    CountUp(
                      value: total,
                      format: (v) => euros(v, decimals: 0),
                      style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900, letterSpacing: -2, height: 1),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 6, bottom: 6),
                      child: Text('/ an', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  error
                      ? 'Impossible de charger tes chiffres pour l’instant.'
                      : count == 0
                          ? 'Scanne ta première facture pour découvrir combien tu peux économiser.'
                          : total < 1
                              ? 'Tes $count facture${count > 1 ? 's sont' : ' est'} déjà bien placée${count > 1 ? 's' : ''}. Bravo !'
                              : 'Sur $count facture${count > 1 ? 's' : ''} analysée${count > 1 ? 's' : ''}.',
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
                if (count > 0) ...[
                  const SizedBox(height: 14),
                  _ProgressBar(value: count == 0 ? 0 : (data!.savings.length / count).clamp(0, 1)),
                  const SizedBox(height: 6),
                  Text(
                    '${data!.savings.length} piste${data!.savings.length > 1 ? 's' : ''} d’économie sur $count',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 8,
        color: Colors.white.withValues(alpha: .08),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v,
            child: Container(decoration: const BoxDecoration(gradient: AppGradients.primary)),
          ),
        ),
      ),
    );
  }
}

/// Grande carte d'appel au scan, avec l'illustration animée.
class _ScanCard extends StatelessWidget {
  const _ScanCard({required this.onScan, required this.onGoPremium, this.usage});

  final VoidCallback onScan;
  final VoidCallback onGoPremium;
  final ScanUsage? usage;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onScan,
      scale: .97,
      child: LiquidGlass(
        radius: 28,
        padding: const EdgeInsets.fromLTRB(20, 18, 14, 18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Scanner une facture',
                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                  const SizedBox(height: 6),
                  const Text('Électricité, box, mobile, assurance… Résultat en 20 secondes.',
                      style: TextStyle(color: AppColors.muted, height: 1.35, fontSize: 13.5)),
                  if (usage != null) ...[
                    const SizedBox(height: 12),
                    _QuotaMeter(usage: usage!, onGoPremium: onGoPremium),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      gradient: AppGradients.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(AppIcons.scan, size: 18, color: AppColors.background),
                        SizedBox(width: 8),
                        Text('Scanner',
                            style: TextStyle(color: AppColors.background, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const ScanIllustration(size: 118),
          ],
        ),
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip();

  static const _items = [
    ('electricite', 'Électricité'),
    ('gaz', 'Gaz'),
    ('telecom_internet', 'Box'),
    ('telecom_mobile', 'Mobile'),
    ('assurance_habitation', 'Habitation'),
    ('assurance_auto', 'Auto'),
    ('assurance_sante', 'Mutuelle'),
    ('eau', 'Eau'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) => Reveal(
          index: i,
          delay: const Duration(milliseconds: 300),
          child: SizedBox(
            width: 78,
            child: Column(
              children: [
                CategoryBadge(category: _items[i].$1, size: 56),
                const SizedBox(height: 8),
                Text(_items[i].$2,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyBills extends StatelessWidget {
  const _EmptyBills({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: 24,
      shadow: false,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const Mascot(mood: MascotMood.sleepy, size: 40),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              'Je m’ennuie un peu… Ta première facture prend 20 secondes.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
          ),
          GlassIconButton(icon: AppIcons.add, onTap: onScan, tooltip: 'Scanner'),
        ],
      ),
    );
  }
}

/// Compteur d'analyses du mois : « 2/3 restantes · retour le 1er janvier ».
class _QuotaMeter extends StatelessWidget {
  const _QuotaMeter({required this.usage, required this.onGoPremium});

  final ScanUsage usage;
  final VoidCallback onGoPremium;

  @override
  Widget build(BuildContext context) {
    if (usage.unlimited) {
      return const Row(
        children: [
          AppIcon(AppIcons.magic, size: 15, color: AppColors.gold),
          SizedBox(width: 6),
          Text('Analyses illimitées', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gold)),
        ],
      );
    }
    final limit = usage.limit!;
    final label = usage.exhausted
        ? 'Analyses épuisées · retour ${firstOfMonthLabel(usage.resetsOn)}'
        : '${usage.left}/$limit restante${usage.left > 1 ? 's' : ''} ce mois-ci';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < limit; i++)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: i < usage.left ? 1 : 0),
                duration: Duration(milliseconds: 500 + 120 * i),
                curve: Curves.easeOutBack,
                builder: (context, v, _) => Container(
                  width: 22,
                  height: 6,
                  margin: const EdgeInsets.only(right: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Color.lerp(Colors.white.withValues(alpha: .12), AppColors.greenLight, v.clamp(0.0, 1.0)),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: usage.exhausted ? AppColors.gold : AppColors.muted,
          ),
        ),
        // Lien discret vers Premium (sa propre zone de toucher, 44 pt).
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onGoPremium,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(AppIcons.magic, size: 15, color: AppColors.greenLight),
                SizedBox(width: 6),
                Flexible(
                  child: Text('Illimité avec Premium',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.greenLight)),
                ),
                AppIcon(AppIcons.chevron, size: 15, color: AppColors.greenLight),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
