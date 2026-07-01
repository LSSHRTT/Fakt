// Logique PURE des notifications (contenu + décisions), sans dépendance
// plateforme → testable (voir test/notification_planner_test.dart).
// L'I/O (planification, permissions) est dans notification_service.dart.

import '../price_watch/price_increase.dart';

/// Contenu d'une notification : titre + corps.
class NotifContent {
  final String title;
  final String body;
  const NotifContent(this.title, this.body);
}

/// Délai (jours) avant le rappel « re-scanne tes contrats » (surveillance passive).
const int kRescanReminderDays = 30;

/// Écart minimal (jours) entre deux notifications de hausse pour une même
/// catégorie (anti-spam).
const int kMinGapBetweenIncreaseNotifsDays = 7;

String _euros(double v) {
  final r = (v * 10).round() / 10;
  final s = r == r.roundToDouble()
      ? r.round().toString()
      : r.toStringAsFixed(1).replaceAll('.', ',');
  return '$s €';
}

/// Notification d'une hausse de prix détectée.
NotifContent priceIncreaseNotif(PriceIncrease inc, {String? categoryLabel}) {
  final pct = (inc.deltaPct * 100).round();
  final cat = (categoryLabel != null && categoryLabel.isNotEmpty)
      ? categoryLabel
      : inc.category;
  return NotifContent(
    'Hausse de prix détectée · $cat',
    '+${_euros(inc.deltaMonthly)}/mois (+$pct %), soit ~${_euros(inc.deltaAnnual)}/an. '
    'Ouvre MyFakt pour comparer et économiser.',
  );
}

/// Rappel de surveillance passive (« re-scanne pour vérifier tes prix »).
NotifContent rescanReminderNotif() => const NotifContent(
      'Tes contrats sont-ils toujours au bon prix ?',
      'Les tarifs changent souvent. Scanne ta dernière facture — MyFakt repère '
          'les hausses et les économies.',
    );

/// Doit-on notifier une hausse pour cette catégorie, compte tenu de la dernière
/// notification envoyée (anti-spam) ?
bool shouldNotifyIncrease({
  required DateTime? lastNotified,
  required DateTime now,
  int minGapDays = kMinGapBetweenIncreaseNotifsDays,
}) {
  if (lastNotified == null) return true;
  return now.difference(lastNotified).inDays >= minGapDays;
}
