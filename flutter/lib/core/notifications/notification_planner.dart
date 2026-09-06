// Logique PURE des notifications (contenu + décisions), sans dépendance
// plateforme → testable (voir test/notification_planner_test.dart).
// L'I/O (planification, permissions) est dans notification_service.dart.

import 'package:fakt/core/format/money.dart';
import 'package:fakt/core/price_watch/price_increase.dart';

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

/// Notification d'une hausse de prix détectée.
NotifContent priceIncreaseNotif(PriceIncrease inc, {String? categoryLabel}) {
  final pct = (inc.deltaPct * 100).round();
  final cat = (categoryLabel != null && categoryLabel.isNotEmpty)
      ? categoryLabel
      : inc.category;
  return NotifContent(
    'Hausse de prix détectée · $cat',
    '+${eurosSmart(inc.deltaMonthly)}/mois (+$pct %), soit ~${eurosSmart(inc.deltaAnnual)}/an. '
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
// Digest local à faible pression : un rendez-vous hebdomadaire, et non plus
// une sollicitation générique chaque jour. Les messages rappellent une action
// concrète sans urgence artificielle.
// ---------------------------------------------------------------------------

/// Heure locale par défaut du digest (18 h 30), en minutes depuis minuit.
const int kDigestDefaultLocalMinutes = 18 * 60 + 30;

/// Huit digests hebdomadaires restent largement sous la limite iOS de 64.
const int kDigestHorizonWeeks = 8;

/// Identifiants réservés aux digests locaux (2000..2063).
const int kDigestBaseId = 2000;

const List<NotifContent> _digestMessages = [
  NotifContent(
    'Ton point contrats de la semaine',
    'Un coup d’œil suffit : vérifie les hausses détectées et les économies possibles quand tu as un moment.',
  ),
  NotifContent(
    'Une facture récente à vérifier ?',
    'Si tu en as reçu une cette semaine, MyFakt peut la comparer et mettre en évidence ce qui a changé.',
  ),
  NotifContent(
    'Tes alertes, en un seul point',
    'Consulte seulement ce qui mérite ton attention : prix, échéances et actions en cours.',
  ),
  NotifContent(
    'Petit bilan, sans urgence',
    'Retrouve les économies repérées et décide à ton rythme si une action vaut le coup.',
  ),
];

NotifContent weeklyDigestNotif(int weekIndex) {
  final index = weekIndex.abs() % _digestMessages.length;
  return _digestMessages[index];
}

// Alias conservés le temps de la migration des appelants/tests historiques.
const int kDailyEngagementHourUtc = 18;
const int kDailyEngagementHorizonDays = 14;
const int kDailyEngagementBaseId = kDigestBaseId;
NotifContent dailyEngagementNotif(int dayIndex) => weeklyDigestNotif(dayIndex);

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
