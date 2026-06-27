import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';

/// Écran Premium (paywall). Piloté par callback `onSubscribe` -> testable
/// sans store ni achat intégré (à brancher plus tard sur in_app_purchase).
class PaywallScreen extends StatefulWidget {
  final Future<void> Function(String plan)? onSubscribe;
  const PaywallScreen({super.key, this.onSubscribe});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String _plan = 'year';
  bool _busy = false;

  Future<void> _subscribe() async {
    if (widget.onSubscribe == null) return;
    setState(() => _busy = true);
    try {
      await widget.onSubscribe!(_plan);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fakt Premium')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                AppColors.accent.withValues(alpha:.20),
                AppColors.accent2.withValues(alpha:.10),
              ]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.accent.withValues(alpha:.4)),
            ),
            child: Column(children: [
              const FaktMascot(size: 56),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('★ PREMIUM',
                    style: TextStyle(
                        color: AppColors.onAccent, fontWeight: FontWeight.w800, fontSize: 12)),
              ),
              const SizedBox(height: 12),
              Text('Économise sur toutes tes factures',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Débloque tout le potentiel de Fakt.',
                  style: TextStyle(color: AppColors.muted)),
            ]),
          ),
          const SizedBox(height: 18),
          _feat(Icons.all_inclusive, 'Scans illimités'),
          _feat(Icons.notifications_active_outlined, 'Alertes quand tes prix augmentent'),
          _feat(Icons.description_outlined, 'Lettres de résiliation illimitées'),
          _feat(Icons.insights_outlined, 'Suivi de toutes tes dépenses'),
          _feat(Icons.support_agent_outlined, 'Support prioritaire'),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _planCard('month', '2,99 €', '/ mois', null)),
            const SizedBox(width: 10),
            Expanded(child: _planCard('year', '19,99 €', '/ an', '−44%')),
          ]),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy ? null : _subscribe,
            child: _busy
                ? const SizedBox(
                    height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Essai gratuit de 7 jours'),
          ),
          const SizedBox(height: 10),
          Text('Puis 19,99 €/an. Sans engagement, annulable à tout moment.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _feat(IconData icon, String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Icon(icon, color: AppColors.accent, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
        ]),
      );

  Widget _planCard(String id, String price, String per, String? save) {
    final active = _plan == id;
    return GestureDetector(
      onTap: () => setState(() => _plan = id),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.accent.withValues(alpha:.10) : Colors.transparent,
          border: Border.all(color: active ? AppColors.accent : AppColors.border, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Stack(clipBehavior: Clip.none, children: [
          Column(children: [
            Text(price, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            Text(per, style: TextStyle(color: AppColors.muted, fontSize: 11)),
          ]),
          if (save != null)
            Positioned(
              top: -22,
              right: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                    color: AppColors.accent, borderRadius: BorderRadius.circular(10)),
                child: Text(save,
                    style: const TextStyle(
                        color: AppColors.onAccent, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ),
        ]),
      ),
    );
  }
}
