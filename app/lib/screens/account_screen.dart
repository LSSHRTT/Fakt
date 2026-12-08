import 'package:flutter/material.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets.dart';

/// Compte : profil, liens légaux, déconnexion, suppression du compte.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late Future<Map<String, dynamic>?> _profile = AuthService.instance.profile();

  Future<void> _editPostalCode(String? current) async {
    final controller = TextEditingController(text: current ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Code postal'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 5,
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
    if (value == null || !mounted) return;
    if (!RegExp(r'^\d{5}$').hasMatch(value)) {
      showError(context, 'Le code postal fait 5 chiffres.');
      return;
    }
    try {
      await AuthService.instance.saveProfile(postalCode: value);
      if (mounted) setState(() => _profile = AuthService.instance.profile());
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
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
    } catch (e) {
      if (mounted) showError(context, 'Suppression impossible : ${friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.instance.user?.email ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Compte')),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _profile,
        builder: (context, snap) {
          final profile = snap.data;
          final name = (profile?['full_name'] as String?)?.trim();
          final postal = profile?['postal_code'] as String?;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.green.withValues(alpha: .15),
                        child: Text(
                          _initial(name != null && name.isNotEmpty ? name : email),
                          style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w800, fontSize: 20),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (name != null && name.isNotEmpty)
                              Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                            Text(email, style: const TextStyle(color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const SectionTitle('Profil'),
              _Tile(
                icon: Icons.location_on_outlined,
                title: 'Code postal',
                value: postal ?? '—',
                onTap: () => _editPostalCode(postal),
              ),
              const SizedBox(height: 22),
              const SectionTitle('Aide et informations'),
              _Tile(
                icon: Icons.help_outline_rounded,
                title: 'Support',
                onTap: () => openLink(context, AppConfig.supportUrl),
              ),
              _Tile(
                icon: Icons.description_outlined,
                title: 'Conditions d’utilisation',
                onTap: () => openLink(context, AppConfig.cguUrl),
              ),
              _Tile(
                icon: Icons.privacy_tip_outlined,
                title: 'Confidentialité',
                onTap: () => openLink(context, AppConfig.privacyUrl),
              ),
              const SizedBox(height: 22),
              OutlinedButton(
                onPressed: () => AuthService.instance.signOut(),
                child: const Text('Se déconnecter'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _deleteAccount,
                child: const Text('Supprimer mon compte', style: TextStyle(color: AppColors.danger)),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _initial(String text) =>
    text.isEmpty ? '?' : text.characters.first.toUpperCase();

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, this.value, required this.onTap});

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(icon, color: AppColors.green),
          title: Text(title),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value != null) Text(value!, style: const TextStyle(color: AppColors.muted)),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
