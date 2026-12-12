import 'package:flutter/material.dart';

import '../models.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart';
import 'search_screen.dart';
import '../ui/app_icons.dart';
import '../savings_goal.dart';
import '../ui/mascot.dart';
import '../services/bill_service.dart' show ScanUsage;
import '../streak.dart';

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
                    const SizedBox(height: 12),
                    const Reveal(index: 2, child: _SearchCard()),
                    if (data != null && data.bills.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Reveal(
                        index: 3,
                        child: StreakCard(streak: data.streak, totalSavings: data.totalSavings, onScan: widget.onScan),
                      ),
                    ],
                    const SizedBox(height: 26),
                    const Reveal(index: 3, child: SectionTitle('Trouver une offre')),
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
        final goal = SavingsGoal.of(snap.data?['savings_goal'] as String?);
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
                  Text(
                      goal == null
                          ? 'Prêt à faire baisser tes factures ?'
                          : 'Objectif : ${goal.reminder} ${goal.emoji}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 14.5)),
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
                  const Text('Combien tu paies en trop ?',
                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.5)),
                  const SizedBox(height: 6),
                  const Text('Une photo de ta facture, la réponse en 20 secondes. Électricité, box, mobile, assurance…',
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

/// « Tu cherches un nouveau contrat ? » : recherche d'offre sans facture.
class _SearchCard extends StatelessWidget {
  const _SearchCard();

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => Navigator.of(context).push(smoothRoute(const SearchScreen())),
      scale: .97,
      child: LiquidGlass(
        radius: 24,
        shadow: false,
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        child: const Row(
          children: [
            AppIcon(AppIcons.search, color: AppColors.green, size: 26),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tu cherches un nouveau contrat ?',
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, letterSpacing: -.3)),
                  SizedBox(height: 3),
                  Text('Pas de facture ? Dis-nous ce qu’il te faut, on te montre les meilleures offres.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.3)),
                ],
              ),
            ),
            AppIcon(AppIcons.chevron, color: AppColors.muted, size: 20),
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
          child: Pressable(
            onTap: () => Navigator.of(context).push(smoothRoute(SearchScreen(initialCategory: _items[i].$1))),
            scale: .94,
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

/// Série mensuelle : 12 cases (une par mois), jokers et prochain palier
/// d'économies. Ton encourageant : jamais de menace, une série cassée ne fait
/// rien perdre.
class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.streak, required this.totalSavings, required this.onScan});

  final Streak streak;
  final double totalSavings;
  final VoidCallback onScan;

  String get _title {
    final n = streak.current;
    if (n == 0) return streak.broken ? 'On repart ?' : 'Ta série commence';
    return 'Série de $n mois';
  }

  String get _message {
    final n = streak.current;
    if (streak.broken) {
      return totalSavings >= 1
          ? 'Ta série s’est arrêtée, pas tes économies : ${euros(totalSavings, decimals: 0)} détectés restent acquis. Un scan la relance.'
          : 'Ta série s’est arrêtée, rien n’est perdu. Un scan ce mois-ci la relance.';
    }
    if (streak.thisMonthDone) return 'Mois validé. Prochain rendez-vous le mois prochain, un scan suffit.';
    if (n == 0) return 'Un seul scan par mois suffit pour garder un œil sur tes factures.';
    if (streak.atRisk) return 'Un scan ce mois-ci et ta série continue.';
    return 'Un scan ce mois-ci pour l’allonger. Sinon, un joker la protège.';
  }

  @override
  Widget build(BuildContext context) {
    final next = nextMilestone(totalSavings);
    final reached = milestonesReached(totalSavings);
    return Semantics(
      label: '$_title. $_message',
      child: LiquidGlass(
        radius: 24,
        shadow: false,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AppIcon(AppIcons.calendar, size: 18, color: AppColors.greenLight),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_title,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: -.4)),
                ),
                _JokerPill(count: streak.jokers),
              ],
            ),
            const SizedBox(height: 14),
            ExcludeSemantics(child: _MonthGrid(months: streak.months)),
            const SizedBox(height: 12),
            Text(_message, style: const TextStyle(color: AppColors.muted, height: 1.4, fontSize: 13.5)),
            if (!streak.thisMonthDone) ...[
              const SizedBox(height: 4),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onScan,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Valider ce mois',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.greenLight)),
                      AppIcon(AppIcons.chevron, size: 15, color: AppColors.greenLight),
                    ],
                  ),
                ),
              ),
            ],
            if (next != null || reached > 0) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < savingsMilestones.length; i++)
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(right: 5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < reached ? AppColors.gold : Colors.white.withValues(alpha: .10),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      next == null
                          ? 'Tous les paliers atteints'
                          : 'Prochain palier : ${euros(next, decimals: 0)} détectés',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _JokerPill extends StatelessWidget {
  const _JokerPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: .07),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(AppIcons.shield, size: 14, color: count > 0 ? AppColors.cyan : AppColors.muted),
          const SizedBox(width: 5),
          Text(
            '$count joker${count > 1 ? 's' : ''}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: count > 0 ? AppColors.cyan : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Une case par mois : pleine (scan), bouclier (joker), creuse (raté ou en cours).
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.months});

  final List<MonthCell> months;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < months.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(child: _MonthCellView(cell: months[i], index: i)),
        ],
      ],
    );
  }
}

class _MonthCellView extends StatelessWidget {
  const _MonthCellView({required this.cell, required this.index});

  final MonthCell cell;
  final int index;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color? stroke, Widget? inner) = switch (cell.status) {
      MonthStatus.scanned => (AppColors.green, null, null),
      MonthStatus.joker => (
          AppColors.cyan.withValues(alpha: .18),
          AppColors.cyan.withValues(alpha: .6),
          const AppIcon(AppIcons.shield, size: 11, color: AppColors.cyan),
        ),
      MonthStatus.pending => (Colors.transparent, AppColors.greenLight.withValues(alpha: .7), null),
      MonthStatus.missed => (Colors.white.withValues(alpha: .05), null, null),
      MonthStatus.none => (Colors.white.withValues(alpha: .05), null, null),
    };
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 300 + 40 * index),
          curve: Curves.easeOutBack,
          builder: (context, v, child) => Transform.scale(scale: v.clamp(0.0, 1.2), child: child),
          child: AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(6),
                border: stroke == null ? null : Border.all(color: stroke, width: 1.4),
              ),
              alignment: Alignment.center,
              child: inner,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          frenchMonths[cell.month - 1].substring(0, 1).toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: cell.status == MonthStatus.pending ? AppColors.greenLight : AppColors.muted,
          ),
        ),
      ],
    );
  }
}
