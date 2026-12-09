// Logique pure des notifications (testée sans iPhone) : où mène une
// notification touchée, et quel fuseau envoyer au serveur.

/// Écran ouvert quand on touche une notification. Mêmes chemins que ceux
/// autorisés côté serveur (alerts.deep_link).
enum NotificationTarget { home, scan, premium, savings, account }

NotificationTarget targetFor(Object? deepLink) {
  final path = deepLink is String ? deepLink.split('?').first : '/';
  switch (path) {
    case '/scan':
      return NotificationTarget.scan;
    case '/premium':
      return NotificationTarget.premium;
    case '/alertes':
      return NotificationTarget.savings;
    case '/notifications':
      return NotificationTarget.account;
    default:
      return NotificationTarget.home;
  }
}

/// Fuseau IANA à enregistrer pour que les rappels partent vers 18 h locale.
/// L'app est française : un décalage d'heure de Paris (hiver +1, été +2)
/// donne Europe/Paris ; sinon on ne touche pas au réglage du serveur.
String? timezoneFor(Duration offset) {
  if (offset == const Duration(hours: 1) || offset == const Duration(hours: 2)) {
    return 'Europe/Paris';
  }
  return null;
}
