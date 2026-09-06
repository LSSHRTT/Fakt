import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'package:fakt/features/referral/core/referral/referral_code.dart';
import 'package:fakt/features/referral/core/theme/app_theme.dart';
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
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _repo.myCode(),
        _repo.friendsReferred(),
        _repo.alreadyReferred(),
      ]);
      if (!mounted) return;
      setState(() {
        _myCode = results[0] as String?;
        _friends = results[1] as int;
        _alreadyReferred = results[2] as bool;
        _loading = false;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _share() async {
    final code = _myCode;
    if (code == null) return;
    await HapticFeedback.selectionClick();
    if (!mounted) return;
    await Share.share(referralShareMessage(code));
  }

  void _copy() {
    final code = _myCode;
    if (code == null || !mounted) return;
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Code copié !')),
    );
  }

  Future<void> _redeem() async {
    final code = normalizeReferralCode(_codeCtrl.text);
    if (!isValidReferralCode(code)) {
      _showSnack('Entre un code à 6 caractères.');
      return;
    }
    if (_myCode != null && code == normalizeReferralCode(_myCode!)) {
      _showSnack('Tu ne peux pas utiliser ton propre code 😉');
      return;
    }

    setState(() => _redeeming = true);
    try {
      await _repo.redeem(code);
      if (!mounted) return;
      _showSnack('Bravo ! $kReferralRewardDays jours de Premium ajoutés 🎉');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _redeeming = false);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parrainage')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadFailed) {
      return _ErrorView(onRetry: () => _load());
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        const _HeroBanner(),
        const SizedBox(height: 20),
        _MyCodeCard(
          code: _myCode,
          friends: _friends,
          onCopy: _copy,
          onShare: _share,
        ),
        const SizedBox(height: 20),
        if (!_alreadyReferred)
          _RedeemCard(
            controller: _codeCtrl,
            redeeming: _redeeming,
            onRedeem: _redeem,
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Sous-widgets extraits pour lisibilité et testabilité
// ---------------------------------------------------------------------------

class _HeroBanner extends StatelessWidget {
  const _HeroBanner();

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          theme.premium.withValues(alpha: .18),
          theme.primary.withValues(alpha: .06),
        ]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.premium.withValues(alpha: .4)),
      ),
      child: Column(children: [
        const Text('🎁', style: TextStyle(fontSize: 40)),
        const SizedBox(height: 8),
        Text(
          'Invite un ami, gagne $kReferralRewardDays jours de Premium chacun',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          "Ton ami entre ton code à l'inscription : vous recevez tous les deux "
          '$kReferralRewardDays jours de Premium offerts.',
          textAlign: TextAlign.center,
          style: TextStyle(color: theme.muted, fontSize: 13),
        ),
      ]),
    );
  }
}

class _MyCodeCard extends StatelessWidget {
  const _MyCodeCard({
    required this.code,
    required this.friends,
    required this.onCopy,
    required this.onShare,
  });

  final String? code;
  final int friends;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
        Row(children: [
          Expanded(
            child: Text(
              code ?? '—',
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              ),
            ),
          ),
          IconButton(
            onPressed: code == null ? null : onCopy,
            icon: const Icon(Icons.copy_rounded),
            tooltip: 'Copier',
          ),
        ]),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: code == null ? null : onShare,
          icon: const Icon(Icons.ios_share),
          label: const Text('Partager mon code'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            backgroundColor: theme.primary,
            foregroundColor: theme.onPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Icon(Icons.groups_outlined, color: theme.success, size: 18),
          const SizedBox(width: 8),
          Text(
            friends == 0
                ? "Aucun filleul pour l'instant"
                : '$friends ami${friends > 1 ? 's' : ''} parrainé${friends > 1 ? 's' : ''} 🎉',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ]),
      ]),
    );
  }
}

class _RedeemCard extends StatelessWidget {
  const _RedeemCard({
    required this.controller,
    required this.redeeming,
    required this.onRedeem,
  });

  final TextEditingController controller;
  final bool redeeming;
  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'Tu as un code parrainage ?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 4),
        Text(
          "Entre le code d'un ami pour recevoir $kReferralRewardDays jours de Premium.",
          style: TextStyle(color: theme.muted, fontSize: 12.5),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          decoration: const InputDecoration(
            hintText: 'Ex. A1B2C3',
            counterText: '',
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: redeeming ? null : onRedeem,
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          child: redeeming
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Valider le code'),
        ),
      ]),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.link_off_rounded, size: 48, color: theme.warning),
          const SizedBox(height: 16),
          Text(
            'Parrainage indisponible',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Impossible de récupérer ton code pour le moment. Réessaie dans quelques instants.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.muted),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 180,
            child: FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
            ),
          ),
        ]),
      ),
    );
  }
}