import 'package:flutter/material.dart';

import '../confirmed_savings.dart';
import '../models.dart';
import '../radar.dart';
import '../savings_goal.dart';
import '../services/auth_service.dart';
import '../services/bill_service.dart' show ScanUsage;
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/fete.dart';
import '../ui/liquid_glass.dart';
import '../ui/mascot.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart';

/// Accueil : ce que tu peux récupérer, la facture par laquelle commencer,
/// et une alerte seulement quand il y a quelque chose à signaler.
class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.data,
    required this.profile,
    required this.hidden,
    required this.onRefresh,
    required this.onScan,
    required this.onSearch,
    required this.onOpenBill,
    required this.onOpenPlans,
    required this.onOpenAccount,
    required this.onGoPremium,
  });

  final Future<Dashboard> data;
  final Future<Map<String, dynamic>?> profile;

  /// Montants masqués, partagé avec l'onglet Factures.
  final ValueNotifier<bool> hidden;
  final Future<void> Function() onRefresh;
  final VoidCallback onScan, onSearch, onOpenPlans, onOpenAccount, onGoPremium;
  final ValueChanged<Bill> onOpenBill;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.green,
        backgroundColor: AppColors.surface,
        onRefresh: onRefresh,
        child: ListView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, tabBarClearance),
          children: [
            Reveal(
              child: _Greeting(profile: profile, onOpenAccount: onOpenAccount),
            ),
            const SizedBox(height: 20),
            ValueListenableBuilder<bool>(
              valueListenable: hidden,
              builder: (context, masked, _) => FutureBuilder<Dashboard>(
                future: data,
                builder: (context, snap) =>
                    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _blocks(snap, masked)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _blocks(AsyncSnapshot<Dashboard> snap, bool masked) {
    if (snap.hasError) {
      return [ProblemView.fromError(snap.error!, onRetry: onRefresh, compact: true)];
    }
    final d = snap.data;
    if (d == null) {
      return const [Skeleton(height: 196, radius: 30), SizedBox(height: 22), Skeleton(height: 170, radius: 26)];
    }
    if (d.bills.isEmpty) {
      return [
        Reveal(
          index: 1,
          child: FirstBillCard(usage: d.usage, onScan: onScan, onSearch: onSearch),
        ),
      ];
    }
    final best = d.bestSaving;
    final notice = Notice.of(d);
    final usage = d.usage;
    return [
      Reveal(
        index: 1,
        child: SavingsHero(data: d, hidden: masked, onToggle: () => hidden.value = !masked),
      ),
      const SizedBox(height: 22),
      Reveal(index: 2, child: BlockTitle(best == null ? 'Ta dernière facture' : 'Commence par celle-ci')),
      const SizedBox(height: 10),
      Reveal(
        index: 2,
        child: best == null
            ? BillTile(bill: d.bills.first, hideAmounts: masked, onTap: () => onOpenBill(d.bills.first))
            : _BestBill(
                bill: best,
                saving: d.potentialSavings[best.id]!,
                hidden: masked,
                onOpen: () => onOpenBill(best),
              ),
      ),
      const SizedBox(height: 14),
      if (notice != null) ...[
        Reveal(
          index: 3,
          child: ActionRow(
            icon: AppIcons.bell,
            color: AppColors.gold,
            title: notice.title,
            subtitle: masked && notice.amount ? 'Montant masqué' : notice.text,
            onTap: onOpenPlans,
          ),
        ),
        const SizedBox(height: 10),
      ],
      Reveal(
        index: 3,
        child: ActionRow(icon: AppIcons.search, title: 'Chercher une offre sans facture', onTap: onSearch),
      ),
      if (usage != null && (usage.exhausted || (!usage.isPremium && usage.left == 1)))
        _QuotaLine(usage: usage, onGoPremium: onGoPremium),
    ];
  }
}

/// Ce qui mérite une ligne sur l'accueil : une hausse récente, sinon une fin d'engagement proche.
class Notice {
  const Notice(this.title, this.text, {this.amount = false});

  final String title;
  final String text;

  /// La ligne contient un montant : à cacher avec les autres.
  final bool amount;

  static const _recent = Duration(days: 60), _soon = Duration(days: 60);

  static Notice? of(Dashboard d) {
    final now = DateTime.now();
    final radar = Radar(d.bills).excluding(d.archive?.value ?? const <String>{});
    // Moins d'un euro par mois : du bruit, pas une alerte.
    final rises =
        radar.contracts
            .where(
              (c) => (c.change ?? 0) >= 100 && c.bill.createdAt != null && now.difference(c.bill.createdAt!) < _recent,
            )
            .toList()
          ..sort((a, b) => b.change!.compareTo(a.change!));
    if (rises.isNotEmpty) {
      final c = rises.first;
      final rise = euros(c.change! / 100, decimals: c.change! % 100 == 0 ? 0 : 2);
      return Notice('${c.bill.title} a augmenté', '+$rise par mois depuis la dernière facture', amount: true);
    }
    for (final e in radar.events) {
      if (e.commitment && e.day.difference(now) < _soon) {
        return Notice('Fin d’engagement ${e.bill.title}', 'Le ${e.date}');
      }
    }
    return null;
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.profile, required this.onOpenAccount});

  final Future<Map<String, dynamic>?> profile;
  final VoidCallback onOpenAccount;

  String get _hello {
    final fete = Fete.bonjour;
    if (fete != null) return fete;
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
                  Text.rich(
                    TextSpan(
                      text: name != null && name.isNotEmpty ? '$_hello $name' : _hello,
                      children: [
                        if (Fete.actuelle == Fete.noel)
                          const WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(padding: EdgeInsets.only(left: 8), child: Sapin()),
                          ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.8),
                  ),
                  Text(
                    goal == null ? Fete.phrase ?? 'Prêt à faire baisser tes factures ?' : 'Objectif : ${goal.reminder} ${goal.emoji}',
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

/// Titre d'un bloc, en clair.
class BlockTitle extends StatelessWidget {
  const BlockTitle(this.text, {super.key, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    children: [
      Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.4)),
      if (trailing != null)
        Text(
          trailing!,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.greenLight),
        ),
    ],
  );
}

/// Une ligne qui mène ailleurs : icône, titre, précision facultative.
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.color = AppColors.greenLight,
  });

  final AppIconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: Pressable(
        onTap: onTap,
        scale: .98,
        child: LiquidGlass(
          radius: 22,
          shadow: false,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              AppIcon(icon, size: 21, color: color),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    if (subtitle != null)
                      Text(subtitle!, style: const TextStyle(fontSize: 13, height: 1.35, color: AppColors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const AppIcon(AppIcons.chevron, size: 18, color: AppColors.muted),
            ],
          ),
        ),
      ),
    ),
  );
}

const _title = TextStyle(fontSize: 26, height: 1.12, fontWeight: FontWeight.w800, letterSpacing: -.9);
const _hint = TextStyle(fontSize: 13, height: 1.4, color: AppColors.muted);

/// Carte verte du haut, avec Fakto à droite, ou au-dessus sur un petit écran.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.mood, required this.child, this.action, this.below});

  final MascotMood mood;
  final Widget child;
  final Widget? action, below;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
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
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (Fete.actuelle != null) const Positioned(top: 0, left: 0, right: 0, height: 40, child: NeigePosee()),
          Padding(
            padding: const EdgeInsets.all(20),
            child: LayoutBuilder(
              builder: (context, box) {
                final small = large || box.maxWidth < 270;
                final mascot = SizedBox(
                  width: small ? 100 : box.maxWidth * .34,
                  height: small ? 88 : 112,
                  child: FittedBox(child: Mascot(size: 150, mood: mood)),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (small) ...[
                      Align(alignment: Alignment.centerLeft, child: mascot),
                      child,
                    ] else
                      Row(
                        children: [
                          Expanded(child: child),
                          mascot,
                        ],
                      ),
                    if (below != null) ...[const SizedBox(height: 16), below!],
                  ],
                );
              },
            ),
          ),
          if (action != null) Positioned(top: 6, right: 6, child: action!),
        ],
      ),
    );
  }
}

/// Première ouverture : une question, un bouton.
class FirstBillCard extends StatelessWidget {
  const FirstBillCard({super.key, required this.usage, required this.onScan, required this.onSearch});

  final ScanUsage? usage;
  final VoidCallback onScan, onSearch;

  @override
  Widget build(BuildContext context) {
    final u = usage;
    return _HeroCard(
      mood: MascotMood.happy,
      below: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GradientButton(label: 'Scanner ma première facture', onTap: onScan),
          if (u != null && (!u.isPremium || u.exhausted)) ...[
            const SizedBox(height: 14),
            Text(quotaLabel(u), textAlign: TextAlign.center, style: _hint),
          ],
          TextButton(
            onPressed: onSearch,
            style: TextButton.styleFrom(foregroundColor: AppColors.greenLight, minimumSize: const Size(44, 44)),
            child: const Text(
              'Je n’ai pas de facture sous la main',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Combien tu paies en trop ?', style: _title),
          SizedBox(height: 8),
          Text(
            'Une photo de ta facture, et je cherche moins cher.',
            style: TextStyle(fontSize: 14.5, height: 1.4, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Le potentiel du tableau de bord ne s'ajoute jamais aux écarts constatés.
class SavingsHero extends StatelessWidget {
  const SavingsHero({super.key, required this.data, required this.hidden, required this.onToggle});

  final Dashboard data;
  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final count = data.bills.length;
    final bills = '$count facture${count == 1 ? '' : 's'}';
    final total = data.totalSavings;
    final verified = confirmedSavings(data.bills).fold<double>(0, (sum, item) => sum + item.perYear);
    return _HeroCard(
      mood: total >= 1 ? MascotMood.happy : MascotMood.ok,
      action: IconButton(
        tooltip: hidden ? 'Afficher les montants' : 'Masquer les montants',
        onPressed: onToggle,
        icon: Icon(
          hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 21,
          color: AppColors.muted,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (total < 1) ...[
            const Padding(
              padding: EdgeInsets.only(right: 28),
              child: Text('Rien de moins cher trouvé', style: _title),
            ),
            const SizedBox(height: 8),
            Text('Sur $bills. Scanne une autre facture pour continuer.', style: _hint),
          ] else ...[
            const Padding(
              padding: EdgeInsets.only(right: 28),
              child: Text('Tu peux récupérer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: hidden
                  ? const Text('••••', semanticsLabel: 'Montant masqué', style: TextStyle(fontSize: 48, height: 1.2))
                  : CountUp(
                      value: total,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 540),
                      format: (v) => euros(v, decimals: 0),
                      style: const TextStyle(
                        color: AppColors.greenLight,
                        fontSize: 50,
                        height: 1.14,
                        letterSpacing: -2.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
            if (!hidden)
              Text(
                'par an, soit ${euros(total / 12, decimals: 0)} par mois',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            const SizedBox(height: 2),
            Text('Estimation sur $bills', style: _hint),
          ],
          if (verified >= 1 && !hidden) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const AppIcon(AppIcons.checkCircle, size: 16, color: AppColors.greenLight),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Déjà récupéré : ${euros(verified, decimals: 0)}/an',
                    style: const TextStyle(color: AppColors.greenLight, fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// La facture qui rapporte le plus, avec un seul bouton.
class _BestBill extends StatelessWidget {
  const _BestBill({required this.bill, required this.saving, required this.hidden, required this.onOpen});

  final Bill bill;
  final double saving;
  final bool hidden;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CategoryBadge(category: bill.category, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Text(categoryLabel(bill.category), style: const TextStyle(color: AppColors.muted, fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        hidden ? '••••' : '−${euros(saving, decimals: 0)}',
                        style: const TextStyle(color: AppColors.greenLight, fontSize: 21, fontWeight: FontWeight.w900),
                      ),
                      const Text('par an', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GradientButton(label: 'Voir l’offre moins chère', onTap: onOpen),
        ],
      ),
    );
  }
}

/// Analyses restantes, avec les mêmes mots partout.
String quotaLabel(ScanUsage u) {
  if (u.exhausted) return 'Analyses du mois épuisées · retour ${firstOfMonthLabel(u.resetsOn)}';
  final s = u.left > 1 ? 's' : '';
  final left = u.isPremium ? '${u.left} analyse$s ce mois-ci' : '${u.left} analyse$s gratuite$s ce mois-ci';
  return u.used == 0 ? left : 'Il te reste $left';
}

class _QuotaLine extends StatelessWidget {
  const _QuotaLine({required this.usage, required this.onGoPremium});

  final ScanUsage usage;
  final VoidCallback onGoPremium;

  @override
  Widget build(BuildContext context) {
    final color = usage.exhausted ? AppColors.gold : AppColors.muted;
    return TextButton(
      onPressed: usage.isPremium ? null : onGoPremium,
      style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
      child: Text.rich(
        TextSpan(
          text: quotaLabel(usage),
          children: [
            if (!usage.isPremium)
              const TextSpan(
                text: '\nVoir Premium',
                style: TextStyle(color: AppColors.greenLight, fontWeight: FontWeight.w800),
              ),
          ],
        ),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
