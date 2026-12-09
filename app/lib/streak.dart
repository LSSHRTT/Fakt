/// Série mensuelle de vérification, sans dépendance Flutter (testable en pur Dart).
///
/// Règles (voir plan.md, « Série mensuelle ») :
/// * un seul scan dans le mois suffit à valider le mois ;
/// * le mois en cours n'est jamais un échec : on a jusqu'à sa fin ;
/// * un mois sauté consomme un joker au lieu de casser la série ;
/// * on démarre avec 1 joker, on en regagne 1 tous les 3 mois validés
///   d'affilée, 2 au maximum en réserve ;
/// * casser la série ne fait rien perdre d'autre : les économies restent.
library;

enum MonthStatus {
  /// Avant le premier scan : rien à montrer.
  none,

  /// Au moins un scan ce mois-là.
  scanned,

  /// Mois sauté, couvert par un joker : la série continue.
  joker,

  /// Mois sauté sans joker : la série est repartie de zéro.
  missed,

  /// Mois en cours, pas encore validé (il reste du temps).
  pending,
}

class MonthCell {
  const MonthCell(this.year, this.month, this.status);

  final int year;
  final int month;
  final MonthStatus status;
}

class Streak {
  const Streak({
    required this.current,
    required this.best,
    required this.jokers,
    required this.thisMonthDone,
    required this.months,
  });

  static const startJokers = 1;
  static const maxJokers = 2;
  static const monthsPerJoker = 3;

  /// Mois validés d'affilée (les mois couverts par un joker ne comptent pas
  /// mais ne cassent rien).
  final int current;
  final int best;
  final int jokers;
  final bool thisMonthDone;

  /// Les 12 derniers mois, du plus ancien au mois en cours.
  final List<MonthCell> months;

  bool get started => best > 0;

  /// Série repartie de zéro après une interruption.
  bool get broken => started && current == 0;

  /// Série en cours, mois pas encore validé et plus de joker pour l'absorber.
  bool get atRisk => current > 0 && !thisMonthDone && jokers == 0;

  static int _index(int year, int month) => year * 12 + month - 1;

  /// Calcule la série à partir des dates de scan (heure locale).
  factory Streak.fromDates(Iterable<DateTime> scans, {DateTime? now}) {
    final today = (now ?? DateTime.now()).toLocal();
    final current = _index(today.year, today.month);
    final scanned = {
      for (final d in scans)
        if (_index(d.toLocal().year, d.toLocal().month) <= current)
          _index(d.toLocal().year, d.toLocal().month),
    };

    final statuses = <int, MonthStatus>{};
    var run = 0, best = 0, jokers = startJokers, progress = 0;
    if (scanned.isNotEmpty) {
      final first = scanned.reduce((a, b) => a < b ? a : b);
      for (var m = first; m <= current; m++) {
        if (scanned.contains(m)) {
          statuses[m] = MonthStatus.scanned;
          run++;
          progress++;
          if (progress == monthsPerJoker) {
            progress = 0;
            if (jokers < maxJokers) jokers++;
          }
        } else if (m == current) {
          statuses[m] = MonthStatus.pending;
        } else if (run > 0 && jokers > 0) {
          statuses[m] = MonthStatus.joker;
          jokers--;
          progress = 0;
        } else {
          statuses[m] = MonthStatus.missed;
          run = 0;
          progress = 0;
        }
        if (run > best) best = run;
      }
    }

    final months = [
      for (var m = current - 11; m <= current; m++)
        MonthCell(
          m ~/ 12,
          m % 12 + 1,
          statuses[m] ?? (m == current ? MonthStatus.pending : MonthStatus.none),
        ),
    ];
    return Streak(
      current: run,
      best: best,
      jokers: jokers,
      thisMonthDone: scanned.contains(current),
      months: months,
    );
  }
}

/// Paliers d'économies détectées, à collectionner.
const savingsMilestones = <double>[50, 100, 250, 500, 1000, 2000, 5000];

/// Prochain palier à atteindre (null : tous atteints).
double? nextMilestone(double total) {
  for (final m in savingsMilestones) {
    if (total < m) return m;
  }
  return null;
}

/// Nombre de paliers déjà atteints.
int milestonesReached(double total) => savingsMilestones.where((m) => total >= m).length;
