import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'package:fakt/features/referral/core/referral/referral_code.dart';
import 'package:fakt/features/referral/core/theme/app_theme.dart';
import 'package:fakt/features/referral/core/widgets/fakt_ui.dart';
import 'package:fakt/features/referral/data/referral_repository.dart';

/// Écran Parrainage : partage mon code (+30 j Premium pour mon ami et moi),
/// et permet à un nouvel utilisateur de saisir le code de son parrain.
class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});
  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  final _repo = ReferralRepository();
  final _codeCtrl = TextEditingController();

  String? _myCode;
  int _friends = 0;
  bool _alreadyReferred = false;
  bool _loading = true;
  bool _loadFailed = false;
  bool _redeeming = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final code = await _repo.myCode();
      final friends = await _repo.friendsReferred();
      final referred = await _repo.alreadyReferred();
      if (mounted) {
        setState(() {
          _myCode = code;
          _friends = friends;
          _alreadyReferred = referred;
          _loading = false;
          _loadFailed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  Future<void> _share() async {
    final code = _myCode;
    if (code == null) return;
    HapticFeedback.selectionClick();
    await Share.share(referralShareMessage(code));
  }

  void _copy() {
    final code = _myCode;
    if (code == null) return;
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Code copié !')));
  }

  Future<void> _redeem() async {
    final code = normalizeReferralCode(_codeCtrl.text);
    if (!isValidReferralCode(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entre un code à 6 caractères.')),
      );
      return;
    }
    // Garde-fou immédiat : on ne peut pas utiliser son propre code (le serveur
    // le refuse aussi, mais autant éviter l'aller-retour).
    if (_myCode != null && code == normalizeReferralCode(_myCode!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tu ne peux pas utiliser ton propre code 😉'),
        ),
      );
      return;
    }
    setState(() => _redeeming = true);
    try {
      await _repo.redeem(code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bravo ! $kReferralRewardDays jours de Premium ajoutés 🎉',
          ),
        ),
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _redeeming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Parrainage')),
      body: Container(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadFailed
            ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.inbox_outlined), SizedBox(height: 16), Text(
                icon: Icons.link_off_rounded,
                title: 'Parrainage indisponible',
                message:
                    'Impossible de récupérer ton code pour le moment. Réessaie dans quelques instants.',
                color: theme.warning,
                action: SizedBox(
                  width: 180,
                  child: FilledButton(
                    label: 'Réessayer',
                    icon: Icons.refresh_rounded,
                    onPressed: () {
                      setState(() => _loading = true);
                      _load();
                    },
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  _hero(),
                  const SizedBox(height: 20),
                  _myCodeCard(),
                  const SizedBox(height: 20),
                  if (!_alreadyReferred) _redeemCard(),
                ],
              ),
      ),
    );
  }

  Widget _hero() {
    final theme = context.faktTheme;
    return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          theme.premium.withValues(alpha: .18),
          theme.primary.withValues(alpha: .06),
        ],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: theme.premium.withValues(alpha: .4)),
    ),
    child: Column(
      children: [
        const Text('🎁', style: TextStyle(fontSize: 40)),
        const SizedBox(height: 8),
        Text(
          'Invite un ami, gagne $kReferralRewardDays jours de Premium chacun',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Ton ami entre ton code à l\'inscription : vous recevez tous les deux '
          '$kReferralRewardDays jours de Premium offerts.',
          textAlign: TextAlign.center,
          style: TextStyle(color: theme.muted, fontSize: 13),
        ),
      ],
    ),
    );
  }

  Widget _myCodeCard() {
    final theme = context.faktTheme;
    return Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: theme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: theme.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TON CODE',
          style: TextStyle(
            color: theme.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: .4,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                _myCode ?? '—',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
            ),
            IconButton(
              onPressed: _myCode == null ? null : _copy,
              icon: const Icon(Icons.copy_rounded),
              tooltip: 'Copier',
            ),
          ],
        ),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: _myCode == null ? null : _share,
          icon: const Icon(Icons.ios_share),
          label: const Text('Partager mon code'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            backgroundColor: theme.primary,
            foregroundColor: theme.onPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              Icons.groups_outlined,
              color: theme.success,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              _friends == 0
                  ? 'Aucun filleul pour l\'instant'
                  : '$_friends ami${_friends > 1 ? 's' : ''} parrainé${_friends > 1 ? 's' : ''} 🎉',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ],
    ),
    );
  }

  Widget _redeemCard() {
    final theme = context.faktTheme;
    return Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: theme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: theme.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tu as un code parrainage ?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 4),
        Text(
          'Entre le code d\'un ami pour recevoir $kReferralRewardDays jours de Premium.',
          style: TextStyle(color: theme.muted, fontSize: 12.5),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _codeCtrl,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          decoration: const InputDecoration(
            hintText: 'Ex. A1B2C3',
            counterText: '',
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _redeeming ? null : _redeem,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
          child: _redeeming
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Valider le code'),
        ),
      ],
    ),
    );
  }
}
