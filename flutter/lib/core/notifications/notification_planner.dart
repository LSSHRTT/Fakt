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

// ---------------------------------------------------------------------------
// Rappels QUOTIDIENS d'engagement (rétention). Notifications LOCALES → aucun
// serveur/push requis, fonctionne aussi pour les comptes GRATUITS. On planifie
// une fenêtre glissante de plusieurs jours, re-remplie à chaque ouverture.
// ---------------------------------------------------------------------------

/// Heure d'envoi (UTC) du rappel quotidien. 18:00 UTC ≈ 19–20 h en France
/// (créneau du soir, sans dépendre d'un plugin de fuseau natif).
const int kDailyEngagementHourUtc = 18;

/// Nombre de jours planifiés à l'avance (fenêtre glissante). Reste bien sous la
/// limite iOS de 64 notifications locales en attente.
const int kDailyEngagementHorizonDays = 14;

/// Identifiant de base des rappels quotidiens (plage réservée 2000..2063).
const int kDailyEngagementBaseId = 2000;

/// Messages tournants du rappel quotidien (variété = moins d'usure/désabo).
/// Axés sur la valeur : économies, hausses, contrôle de ses contrats.
const List<NotifContent> _dailyEngagementMessages = [
  NotifContent('30 secondes pour payer moins cher',
      'Scanne une facture aujourd\'hui — MyFakt te dit direct si tu peux économiser.'),
  NotifContent('Une facture sous la main ?',
      'Prends-la en photo : on la compare au marché et on repère les économies.'),
  NotifContent('Tes contrats te coûtent-ils trop cher ?',
      'Un scan suffit pour le savoir. Ça prend moins d\'une minute.'),
  NotifContent('Ne laisse pas filer ton argent',
      'Élec, mobile, assurance… un scan par jour garde tes prix sous contrôle.'),
  NotifContent('Le bon réflexe du soir',
      'Scanne ta dernière facture — MyFakt fait la chasse aux économies pour toi.'),
  NotifContent('Combien peux-tu économiser ?',
      'Découvre-le en un scan. C\'est gratuit et immédiat.'),
  NotifContent('Tes prix ont peut-être augmenté',
      'Vérifie en 30 s : scanne ta facture, MyFakt détecte les hausses.'),
];

/// Contenu du rappel quotidien numéro [dayIndex] (rotation sur les messages).
NotifContent dailyEngagementNotif(int dayIndex) {
  final i = dayIndex.abs() % _dailyEngagementMessages.length;
  return _dailyEngagementMessages[i];
}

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

/// Écart minimal (jours) avant de re-proposer l'activation des notifications
/// (priming) quand l'utilisateur a répondu « plus tard ».
const int kMinGapBetweenPrimingDays = 5;

/// Faut-il afficher l'écran de « priming » (explication AVANT le prompt système
/// iOS) ? On ne le montre pas si l'utilisateur a déjà accepté ; sinon on le
/// (re)montre au 1er passage puis au plus une fois tous les [minGapDays] jours.
/// Augmenter le taux d'opt-in = plus de rappels quotidiens réellement reçus.
bool shouldPrimeNotifications({
  required bool alreadyAccepted,
  required DateTime? lastPrompt,
  required DateTime now,
  int minGapDays = kMinGapBetweenPrimingDays,
}) {
  if (alreadyAccepted) return false;
  if (lastPrompt == null) return true;
  return now.difference(lastPrompt).inDays >= minGapDays;
}

/// Écart minimal (jours) entre deux relances « ouvre les Réglages iOS ».
const int kMinGapBetweenSettingsNudgeDays = 7;

/// Faut-il relancer doucement l'utilisateur vers les Réglages système ?
/// Cas visé : il a ACCEPTÉ dans notre priming, mais la permission est en fait
/// coupée au niveau de l'OS (refus au prompt système, ou désactivée ensuite).
/// On ne relance qu'espacé (anti-harcèlement) et jamais si les notifs marchent.
bool shouldNudgeToSettings({
  required bool primedAccepted,
  required bool systemEnabled,
  required DateTime? lastNudge,
  required DateTime now,
  int minGapDays = kMinGapBetweenSettingsNudgeDays,
}) {
  if (!primedAccepted) return false; // il n'a jamais voulu -> on ne harcèle pas
  if (systemEnabled) return false; // tout va bien
  if (lastNudge == null) return true;
  return now.difference(lastNudge).inDays >= minGapDays;
}
