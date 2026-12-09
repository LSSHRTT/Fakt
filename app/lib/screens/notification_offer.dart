import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/mascot.dart';
import '../ui/motion.dart';

/// Proposée après un scan réussi, tant qu'iOS n'a jamais posé la question.
/// 1. Explique ce que les notifications apportent, puis demande à iOS.
/// 2. Gratuit uniquement : demande séparément l'accord pour les conseils et
///    offres Premium (désactivé tant que l'utilisateur ne dit pas oui).
Future<void> showNotificationOffer(BuildContext context, {required bool isPremium}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .55),
    isScrollControlled: true,
    builder: (_) => NotificationOfferSheet(isPremium: isPremium),
  );
}

class NotificationOfferSheet extends StatefulWidget {
  const NotificationOfferSheet({super.key, required this.isPremium});

  final bool isPremium;

  @override
  State<NotificationOfferSheet> createState() => _NotificationOfferSheetState();
}

class _NotificationOfferSheetState extends State<NotificationOfferSheet> {
  bool _askMarketing = false;
  bool _busy = false;

  Future<void> _enable() async {
    setState(() => _busy = true);
    final granted = await NotificationService.instance.requestPermission().catchError((_) => false);
    if (!mounted) return;
    if (granted && !widget.isPremium) {
      setState(() {
        _busy = false;
        _askMarketing = true;
      });
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _marketing(bool accepted) async {
    setState(() => _busy = true);
    await NotificationService.instance.savePrefs(marketing: accepted).catchError((_) {});
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final title = _askMarketing ? 'Et nos bons plans ?' : 'Ne rate plus une hausse de prix';
    final body = _askMarketing
        ? 'Des conseils pour payer moins cher et les offres MyFakt Premium, '
            'jusqu’à une fois par jour en semaine. Tu peux arrêter quand tu veux dans Compte.'
        : 'MyFakt te prévient quand un tarif augmente, quand un contrat arrive '
            'à échéance et quand il est temps de vérifier une facture.';
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, MediaQuery.paddingOf(context).bottom + 12),
      child: LiquidGlass(
        radius: 34,
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Mascot(mood: _askMarketing ? MascotMood.celebrate : MascotMood.happy, size: 72)),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, letterSpacing: -.8, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 22),
            GradientButton(
              label: _askMarketing ? 'Oui, je veux économiser plus' : 'Activer les notifications',
              busy: _busy,
              onTap: _busy ? null : (_askMarketing ? () => _marketing(true) : _enable),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _busy ? null : (_askMarketing ? () => _marketing(false) : () => Navigator.pop(context)),
              child: Text(
                _askMarketing ? 'Non merci' : 'Plus tard',
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
