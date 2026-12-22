import 'package:flutter/material.dart';

import '../confirmed_savings.dart';
import '../models.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart';
import 'radar_screen.dart';
import 'search_screen.dart';
import '../ui/app_icons.dart';
import '../savings_goal.dart';
import '../ui/mascot.dart';
import '../services/bill_service.dart' show ScanUsage;
import '../streak.dart';
import '../ui/premium.dart';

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
    this.onOpenSavings,
  });

  final Future<Dashboard> data;
  final Future<void> Function() onRefresh;
  final VoidCallback onScan;
  final ValueChanged<Bill> onOpenBill;
  final VoidCallback onSeeAll;

  /// Ouvre l'onglet Économies depuis la carte du haut.
  final VoidCallback? onOpenSavings;
  final VoidCallback onOpenAccount;
  final VoidCallback onGoPremium;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final Future<Map<String, dynamic>?> _profile = AuthService.instance.profile();
  bool _hidden = false;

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
            Reveal(
              child: _Greeting(profile: _profile, onOpenAccount: widget.onOpenAccount),
            ),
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
                          : SavingsHero(
                              data: data,
                              error: snap.hasError,
                              onOpen: widget.onOpenSavings,
                              onScan: widget.onScan,
                              hidden: _hidden,
                              onToggle: () => setState(() => _hidden = !_hidden),
                            ),
                    ),
                    const SizedBox(height: 14),
                    Reveal(
                      index: 2,
                      child: _QuickActions(
                        onScan: widget.onScan,
                        onGoPremium: widget.onGoPremium,
                        usage: data?.usage,
                      ),
                    ),
                    if (data != null) ...[
                      const SizedBox(height: 12),
                      RadarEntry(data: data, hidden: _hidden, onOpenBill: widget.onOpenBill, onScan: widget.onScan),
                    ],
                    if (data != null && data.bills.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Reveal(
                        index: 3,
                        child: _StreakStrip(streak: data.streak, onScan: widget.onScan),
                      ),
                    ],
                    const SizedBox(height: 26),
                    const Reveal(index: 3, child: SectionTitle('Trouver une offre')),
                    const Reveal(index: 4, child: _CategoryStrip()),
                    if (loading || snap.hasError || data!.bills.isNotEmpty) ...[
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
                      else
                        for (var i = 0; i < data!.bills.length && i < 3; i++)
                          Reveal(
                            index: 6 + i,
                            child: BillTile(
                              hideAmounts: _hidden,
                              bill: data.bills[i],
                              savings: data.potentialSavings[data.bills[i].id],
                              onTap: () => widget.onOpenBill(data.bills[i]),
                            ),
                          ),
                    ],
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
                    name != null && name.isNotEmpty ? '$_hello $name' : _hello,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.8),
                  ),
                  Text(
                    goal == null
                        ? 'Prêt à faire baisser tes factures ?'
                        : 'Objectif : ${goal.reminder} ${goal.emoji}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 14.5),
                  ),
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

/// Le potentiel du tableau de bord ne s'ajoute jamais aux écarts constatés.
class SavingsHero extends StatefulWidget {
  const SavingsHero({
    super.key,
    required this.data,
    required this.error,
    this.onOpen,
    required this.onScan,
    required this.hidden,
    required this.onToggle,
  });
  final Dashboard? data;
  final bool error, hidden;
  final VoidCallback? onOpen;
  final VoidCallback onScan, onToggle;
  @override
  State<SavingsHero> createState() => _SavingsHeroState();
}

class _SavingsHeroState extends State<SavingsHero> {
  bool annual = true;
  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final count = data?.bills.length ?? 0;
    final first = count == 0 && !widget.error;
    final available = !first && !widget.error;
    final total = data?.totalSavings ?? 0;
    final verified = confirmedSavings(data?.bills ?? const []);
    final compact = MediaQuery.textScalerOf(context).scale(14) > 18;
    final mood = widget.error
        ? MascotMood.sad
        : first || total > 0
        ? MascotMood.happy
        : MascotMood.ok;
    final display = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!available)
          Text(
            first ? 'Ta première facture' : 'Chiffres indisponibles',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 26,
              height: 1.08,
              letterSpacing: -.9,
            ),
          )
        else ...[
          const Text(
            'Économies possibles',
            style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: widget.hidden
                ? const Text('••••', semanticsLabel: 'Montant masqué', style: TextStyle(fontSize: 40))
                : CountUp(
                    value: annual ? total : total / 12,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 540),
                    format: (v) => euros(v, decimals: annual ? 0 : 2),
                    style: const TextStyle(
                      color: AppColors.greenLight,
                      fontSize: 46,
                      letterSpacing: -2,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            children: [
              for (final year in [false, true])
                Semantics(
                  selected: annual == year,
                  button: true,
                  child: Pressable(
                    onTap: () => setState(() => annual = year),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      constraints: const BoxConstraints(minHeight: 44),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: annual == year ? AppColors.green.withValues(alpha: .14) : Colors.transparent,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                      child: Text(
                        year ? 'Par an' : 'Par mois',
                        style: TextStyle(
                          color: annual == year ? AppColors.greenLight : AppColors.muted,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFF235345)),
        gradient: const RadialGradient(
          center: Alignment(.83, -.5),
          radius: 1.2,
          colors: [Color(0xFF115946), Color(0xFF09241F), Color(0xFF071713)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    first ? 'BIENVENUE' : 'MON BILAN',
                    style: const TextStyle(
                      fontSize: 11.5,
                      letterSpacing: 1.65,
                      fontWeight: FontWeight.w800,
                      color: AppColors.greenLight,
                    ),
                  ),
                ),
                if (available)
                  IconButton(
                    tooltip: widget.hidden
                        ? 'Afficher les montants de l’accueil'
                        : 'Masquer les montants de l’accueil',
                    onPressed: widget.onToggle,
                    icon: Icon(
                      widget.hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: 21,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
            LayoutBuilder(
              builder: (context, box) {
                final small = compact || box.maxWidth < 270;
                final mascot = SizedBox(
                  width: small ? 112 : box.maxWidth * .405,
                  height: small ? 94 : 120,
                  child: FittedBox(child: Mascot(size: 150, mood: mood)),
                );
                return small
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(child: mascot),
                          display,
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: display),
                          mascot,
                        ],
                      );
              },
            ),
            const SizedBox(height: 10),
            Text(
              first
                  ? 'Prends une photo ou importe un PDF pour comparer ton tarif.'
                  : widget.error
                  ? 'Tire vers le bas pour réessayer.'
                  : total > 0
                  ? 'Estimation sur $count facture${count == 1 ? '' : 's'} analysée${count == 1 ? '' : 's'}.'
                  : 'Aucune économie détectée sur tes dernières factures.',
              style: const TextStyle(color: AppColors.muted, height: 1.4, fontSize: 13),
            ),
            if (available && verified.isNotEmpty) ...[
              const Divider(height: 24, color: AppColors.border),
              Text(
                widget.hidden
                    ? 'Écart constaté · ••••'
                    : 'Baisse constatée · ${euros(verified.fold<double>(0, (sum, item) => sum + item.perYear) / 12)} par mois',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.greenLight,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Text(
                'Après changement de fournisseur. Ta consommation peut aussi avoir changé.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
            if (first || (available && widget.onOpen != null))
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: first ? widget.onScan : widget.onOpen,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: AppColors.greenLight,
                  ),
                  child: Text(
                    first ? 'Scanner ma première facture  ›' : 'Voir le détail  ›',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onScan, required this.onGoPremium, this.usage});

  final VoidCallback onScan;
  final VoidCallback onGoPremium;
  final ScanUsage? usage;

  @override
  Widget build(BuildContext context) {
    final u = usage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                icon: AppIcons.scan,
                label: 'Scanner',
                caption: 'une facture',
                primary: true,
                onTap: onScan,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionButton(
                icon: AppIcons.search,
                cycle: const [
                  AppIcons.search,
                  AppIcons.mobile,
                  AppIcons.internet,
                  AppIcons.energy,
                  AppIcons.car,
                  AppIcons.house,
                ],
                label: 'Chercher',
                caption: 'une offre',
                onTap: () => Navigator.of(context).push(smoothRoute(const SearchScreen())),
              ),
            ),
          ],
        ),
        if (u != null)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: u.isPremium ? null : onGoPremium,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Center(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: u.exhausted
                            ? 'Analyses du mois épuisées · retour ${firstOfMonthLabel(u.resetsOn)}'
                            : u.isPremium
                            ? 'Premium · Analyses restantes · ${u.left} / ${u.limit}'
                            : '${u.left} analyse${u.left > 1 ? 's' : ''} gratuite${u.left > 1 ? 's' : ''} ce mois-ci',
                      ),
                      if (!u.isPremium)
                        const TextSpan(
                          text: '  ·  Premium',
                          style: TextStyle(color: AppColors.greenLight, fontWeight: FontWeight.w800),
                        ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: u.exhausted ? AppColors.gold : AppColors.muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.caption,
    required this.onTap,
    this.primary = false,
    this.cycle,
  });

  final AppIconData icon;
  final List<AppIconData>? cycle;
  final String label;
  final String caption;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? AppColors.background : AppColors.text;
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: primary ? Colors.black.withValues(alpha: .12) : AppColors.green.withValues(alpha: .14),
            ),
            alignment: Alignment.center,
            child: cycle != null
                ? CyclingIcon(icons: cycle!)
                : AppIcon(icon, size: 21, color: primary ? AppColors.background : AppColors.greenLight),
          ),
          const SizedBox(height: 18),
          Text(
            label,
            style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: -.3),
          ),
          Text(
            caption,
            style: TextStyle(
              color: primary ? AppColors.background.withValues(alpha: .7) : AppColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      label: '$label $caption',
      child: Pressable(
        onTap: onTap,
        scale: .95,
        child: primary
            ? ScanBeam(
                radius: 24,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.green.withValues(alpha: .28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: content,
                ),
              )
            : LiquidGlass(radius: 24, shadow: false, padding: EdgeInsets.zero, child: content),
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
      height: 70 + 22 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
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
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _items[i].$2,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Série mensuelle, en une seule ligne : titre, 12 points (un par mois), jokers.
/// Ton encourageant : jamais de menace, une série cassée ne fait rien perdre.
class _StreakStrip extends StatelessWidget {
  const _StreakStrip({required this.streak, required this.onScan});

  final Streak streak;
  final VoidCallback onScan;

  String get _title {
    final n = streak.current;
    if (n == 0) return streak.broken ? 'On repart ?' : 'Ta série commence';
    return 'Série de $n mois';
  }

  String get _hint => streak.thisMonthDone ? 'Mois validé' : 'Un scan valide ce mois';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$_title. $_hint. ${streak.jokers} joker${streak.jokers > 1 ? 's' : ''}.',
      child: Pressable(
        onTap: streak.thisMonthDone ? null : onScan,
        scale: .98,
        child: LiquidGlass(
          radius: 22,
          shadow: false,
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _hint,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: streak.thisMonthDone ? AppColors.muted : AppColors.greenLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _JokerPill(count: streak.jokers),
                ],
              ),
              const SizedBox(height: 12),
              ExcludeSemantics(child: _MonthDots(months: streak.months)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 12 points, un par mois : plein (scan), cyan (joker), anneau (mois en cours).
class _MonthDots extends StatelessWidget {
  const _MonthDots({required this.months});

  final List<MonthCell> months;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < months.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 350 + 45 * i),
              curve: Curves.easeOutBack,
              builder: (context, v, child) => Transform.scale(scale: v.clamp(0.0, 1.2), child: child),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: switch (months[i].status) {
                    MonthStatus.scanned => AppColors.green,
                    MonthStatus.joker => AppColors.cyan.withValues(alpha: .7),
                    _ => Colors.white.withValues(alpha: .08),
                  },
                  border: months[i].status == MonthStatus.pending
                      ? Border.all(color: AppColors.greenLight.withValues(alpha: .8), width: 1.2)
                      : null,
                ),
              ),
            ),
          ),
        ],
      ],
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
