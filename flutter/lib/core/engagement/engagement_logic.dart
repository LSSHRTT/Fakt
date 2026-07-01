/// Logique PURE de rétention/engagement (aucune dépendance Flutter/plugin) →
/// testable en isolation (voir test/engagement_logic_test.dart).
///
/// Objectif : maintenir l'utilisateur actif sans le harceler. Chaque pop-up
/// n'apparaît qu'au bon moment et une seule fois (flags persistés côté service).

/// Pop-up proposé APRÈS un scan (sur l'écran d'accueil au retour du résultat).
/// Un seul à la fois, par ordre de priorité.
enum PostScanNudge {
  none,
  celebrateSaving, // 1re économie trouvée : on célèbre (dopamine + partage)
  goPremium, // économie trouvée + pas premium : upsell contextualisé
  rateApp, // utilisateur engagé (3 scans ou 1 lettre) : demande de note
}

/// État minimal nécessaire à la décision post-scan.
class EngagementSnapshot {
  final int scanCount; // nombre total de scans réalisés
  final int letterCount; // nombre de lettres générées
  final int lastSavings; // économie du dernier scan (€/an), 0 si bien placé
  final bool isPremium;
  final bool ratingRequested; // la note a-t-elle déjà été demandée ?
  final bool firstSavingCelebrated; // a-t-on déjà célébré une 1re économie ?

  const EngagementSnapshot({
    required this.scanCount,
    required this.letterCount,
    required this.lastSavings,
    required this.isPremium,
    required this.ratingRequested,
    required this.firstSavingCelebrated,
  });
}

/// Choisit le pop-up à montrer après un scan (priorité décroissante).
PostScanNudge postScanNudge(EngagementSnapshot s) {
  if (s.lastSavings > 0 && !s.firstSavingCelebrated) return PostScanNudge.celebrateSaving;
  if (!s.isPremium && s.lastSavings > 0) return PostScanNudge.goPremium;
  if (!s.ratingRequested && (s.scanCount >= 3 || s.letterCount >= 1)) {
    return PostScanNudge.rateApp;
  }
  return PostScanNudge.none;
}

/// Faut-il relancer l'utilisateur à scanner (bannière d'accueil) ?
/// - jamais scanné -> non (l'accueil vide s'en charge déjà) ;
/// - actif récemment (< 14 j) -> non ;
/// - au plus une relance par semaine.
bool shouldRemindToScan({
  required int scanCount,
  required int daysSinceLastScan,
  required int daysSinceLastReminder,
}) {
  if (scanCount <= 0) return false;
  if (daysSinceLastScan < 14) return false;
  return daysSinceLastReminder >= 7;
}
