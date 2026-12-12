/// Objectif d'épargne choisi à l'onboarding : ce que l'utilisateur fera de l'argent
/// récupéré. Affiché à l'accueil pour rappeler le « pourquoi » (le résultat, pas l'outil).
class SavingsGoal {
  const SavingsGoal(this.key, this.emoji, this.label, this.reminder);

  final String key;
  final String emoji;
  final String label;

  /// Phrase courte pour l'accueil, ex. « Objectif : des vacances 🏖️ ».
  final String reminder;

  static const all = <SavingsGoal>[
    SavingsGoal('vacances', '🏖️', 'Des vacances', 'des vacances'),
    SavingsGoal('epargne', '🐷', 'Mettre de côté', 'mettre de côté'),
    SavingsGoal('plaisir', '🍽️', 'Me faire plaisir', 'te faire plaisir'),
    SavingsGoal('fin_de_mois', '😮‍💨', 'Souffler en fin de mois', 'souffler en fin de mois'),
    SavingsGoal('projet', '🏠', 'Un projet', 'ton projet'),
  ];

  static SavingsGoal? of(String? key) {
    for (final g in all) {
      if (g.key == key) return g;
    }
    return null;
  }
}
