import 'package:flutter/material.dart';

import '../config.dart';
import '../savings_goal.dart';
import '../services/auth_service.dart';
import '../services/bill_service.dart' show ScanUsage;
import '../services/store_platform.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart' show Dashboard, PageHeader;
import '../ui/app_icons.dart';
import '../ui/streak_strip.dart';

/// Compte : profil, abonnement, série, liens utiles, déconnexion, suppression.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.data, required this.onGoPremium, required this.onScan});

  final Future<Dashboard> data;
  final VoidCallback onScan;

  /// Ouvre le paywall ; vrai si l'abonnement a été validé.
  final Future<bool> Function() onGoPremium;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late Future<Map<String, dynamic>?> _profile = AuthService.instance.profile();

  void _reloadProfile() {
    final next = AuthService.instance.profile();
    setState(() {
      _profile = next;
    });
  }

  Future<String?> _ask(String title, String? current, {bool digits = false}) async {
    final controller = TextEditingController(text: current ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: digits ? TextInputType.number : TextInputType.name,
          textCapitalization: digits ? TextCapitalization.none : TextCapitalization.words,
          maxLength: digits ? 5 : 40,
          decoration: const InputDecoration(counterText: ''),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _editPostalCode(String? current) async {
    final value = await _ask('Code postal', current, digits: true);
    if (value == null || !mounted) return;
    if (!RegExp(r'^\d{5}$').hasMatch(value)) {
      showError(context, 'Le code postal fait 5 chiffres.');
      return;
    }
    await _save(() => AuthService.instance.saveProfile(postalCode: value));
  }

  Future<void> _editName(String? current, String? postal) async {
    final value = await _ask('Prénom', current);
    if (value == null || value.isEmpty || !mounted) return;
    await _save(() => AuthService.instance.saveProfile(firstName: value, postalCode: postal));
  }

  Future<void> _editGoal(String? current) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text('Et avec l’argent récupéré ?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
            for (final g in SavingsGoal.all)
              ListTile(
                leading: Text(g.emoji, style: const TextStyle(fontSize: 22)),
                title: Text(g.label),
                trailing: g.key == current ? const AppIcon(AppIcons.check, size: 18, color: AppColors.green) : null,
                onTap: () => Navigator.pop(ctx, g.key),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked == null || picked == current || !mounted) return;
    await _save(() => AuthService.instance.saveProfile(savingsGoal: picked));
  }

  Future<void> _save(Future<void> Function() op) async {
    try {
      await op();
      if (mounted) _reloadProfile();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: const Text('Supprimer ton compte ?'),
        content: const Text(
          'Ton compte, tes factures et toutes tes données seront supprimés définitivement. '
          'Cette action est irréversible.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AuthService.instance.deleteAccount();
      if (mounted) _close();
    } catch (e) {
      if (mounted) showError(context, 'Suppression impossible : ${friendlyError(e)}');
    }
  }

  /// Sans compte, cet écran ne doit pas rester au-dessus de la connexion.
  void _close() => Navigator.of(context).popUntil((route) => route.isFirst);

  @override
  Widget build(BuildContext context) => Scaffold(body: AuroraBackground(intensity: .4, child: _body(context)));

  Widget _body(BuildContext context) {
    final email = AuthService.instance.user?.email ?? '';
    return SafeArea(
      bottom: false,
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _profile,
        builder: (context, snap) {
          final profile = snap.data;
          final name = (profile?['full_name'] as String?)?.trim();
          final postal = profile?['postal_code'] as String?;
          final display = name != null && name.isNotEmpty ? name : email;
          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.paddingOf(context).bottom + 28),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: GlassIconButton(
                  icon: AppIcons.back,
                  tooltip: 'Retour',
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ),
              const SizedBox(height: 14),
              const Reveal(child: PageHeader(title: 'Compte')),
              Reveal(
                index: 1,
                child: LiquidGlass(
                  radius: 28,
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: .10),
                          border: Border.all(color: Colors.white.withValues(alpha: .18)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          display.isEmpty ? '?' : display.characters.first.toUpperCase(),
                          style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w900, fontSize: 26, letterSpacing: -1.2),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name != null && name.isNotEmpty ? name : 'Ton compte',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 19),
                            ),
                            const SizedBox(height: 2),
                            Text(email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Reveal(
                index: 2,
                child: _PremiumCard(
                  premium: profile?['is_premium'] == true,
                  onUpgrade: () async {
                    final ok = await widget.onGoPremium();
                    if (ok && mounted) _reloadProfile();
                  },
                ),
              ),
              FutureBuilder<Dashboard>(
                future: widget.data,
                builder: (context, snap) => snap.data?.bills.isNotEmpty != true
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: StreakStrip(
                          streak: snap.data!.streak,
                          onScan: () {
                            Navigator.of(context).pop();
                            widget.onScan();
                          },
                        ),
                      ),
              ),
              const SizedBox(height: 24),
              const Reveal(index: 2, child: SectionTitle('Profil')),
              Reveal(
                index: 3,
                child: _Group(
                  children: [
                    _Tile(
                      icon: AppIcons.user,
                      title: 'Prénom',
                      value: name != null && name.isNotEmpty ? name : 'Ajouter',
                      onTap: () => _editName(name, postal),
                    ),
                    _Tile(
                      icon: AppIcons.location,
                      title: 'Code postal',
                      value: postal ?? '—',
                      onTap: () => _editPostalCode(postal),
                    ),
                    _Tile(
                      icon: AppIcons.savings,
                      title: 'Objectif',
                      value: SavingsGoal.of(profile?['savings_goal'] as String?)?.label ?? 'Choisir',
                      onTap: () => _editGoal(profile?['savings_goal'] as String?),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Reveal(index: 4, child: SectionTitle('Aide et informations')),
              Reveal(
                index: 5,
                child: _Group(
                  children: [
                    _Tile(
                      icon: AppIcons.support,
                      title: 'Support',
                      onTap: () => openLink(context, AppConfig.supportUrl),
                    ),
                    _Tile(
                      icon: AppIcons.document,
                      title: 'Conditions d’utilisation',
                      onTap: () => openLink(context, AppConfig.cguUrl),
                    ),
                    _Tile(
                      icon: AppIcons.shield,
                      title: 'Confidentialité',
                      onTap: () => openLink(context, AppConfig.privacyUrl),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              Reveal(
                index: 6,
                child: GlassButton(
                  label: 'Se déconnecter',
                  icon: AppIcons.logout,
                  onTap: () {
                    _close();
                    AuthService.instance.signOut();
                  },
                ),
              ),
              const SizedBox(height: 8),
              Reveal(
                index: 7,
                child: TextButton(
                  onPressed: _deleteAccount,
                  child: const Text('Supprimer mon compte', style: TextStyle(color: AppColors.danger)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: 24,
      shadow: false,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 56, color: Colors.white.withValues(alpha: .07)),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, this.value, required this.onTap});

  final AppIconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: .98,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(9),
              ),
              child: AppIcon(icon, size: 17, color: AppColors.text),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
            if (value != null) Text(value!, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(width: 4),
            const AppIcon(AppIcons.chevron, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Abonnement : invitation à passer à Premium, ou statut et gestion.
class _PremiumCard extends StatelessWidget {
  const _PremiumCard({required this.premium, required this.onUpgrade});

  final bool premium;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final card = LiquidGlass(
      radius: 26,
      tint: premium ? null : AppColors.green.withValues(alpha: .14),
      padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
      child: Row(
        children: [
          Image.asset(
            premium ? 'assets/mascot/fakto_ok.png' : 'assets/mascot/fakto_happy.png',
            width: 58,
            height: 58,
            filterQuality: FilterQuality.medium,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(premium ? 'MyFakt Premium' : 'Passe à Premium',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 2),
                Text(
                  premium
                      ? 'Actif · ${ScanUsage.premiumScansPerMonth} analyses par mois'
                      : 'Jusqu’à ${ScanUsage.premiumScansPerMonth} analyses par mois',
                  style: TextStyle(color: premium ? AppColors.greenLight : AppColors.muted, fontSize: 13.5),
                ),
              ],
            ),
          ),
          if (premium)
            TextButton(
              onPressed: () => openLink(context, StorePlatform.current.manageSubscriptionsUrl),
              style: TextButton.styleFrom(foregroundColor: AppColors.greenLight, minimumSize: const Size(44, 44)),
              child: const Text('Gérer', style: TextStyle(fontWeight: FontWeight.w800)),
            )
          else
            const AppIcon(AppIcons.chevron, size: 20, color: AppColors.greenLight),
        ],
      ),
    );
    return premium ? card : Pressable(onTap: onUpgrade, scale: .98, child: card);
  }
}
