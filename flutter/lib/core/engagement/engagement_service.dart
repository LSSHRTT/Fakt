import 'package:shared_preferences/shared_preferences.dart';

import 'package:fakt/core/premium/premium_service.dart';
import 'engagement_logic.dart' as logic;
import 'retention_counter.dart' as retention;

/// Persiste les compteurs d'engagement (scans, lettres, économies, note) via
/// shared_preferences, et expose des snapshots pour la logique PURE
/// (engagement_logic.dart, importée préfixée `logic` pour éviter toute
/// collision de noms). Aucune UI ici.
class EngagementService {
  EngagementService._();
  static final EngagementService instance = EngagementService._();

  static const _kScanCount = 'eng_scan_count';
  static const _kLetterCount = 'eng_letter_count';
  static const _kLastSavings = 'eng_last_savings';
  static const _kRatingRequested = 'eng_rating_requested';
  static const _kFirstSavingCelebrated = 'eng_first_saving_celebrated';
  static const _kLastScanMs = 'eng_last_scan_ms';
  static const _kLastReminderMs = 'eng_last_reminder_ms';
  static const _kFirstUseMs = 'eng_first_use_ms';
  static const _kStreak = 'eng_streak'; // série de scans en cours
  static const _kMilestone = 'eng_savings_milestone'; // dernier palier célébré

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Jours écoulés depuis la 1ʳᵉ ouverture (compteur de fidélité). La date est
  /// posée une seule fois, au premier appel — donc le compteur démarre à
  /// l'installation et croît ensuite. Rétention : ancre la relation dans la durée.
  Future<int> daysSinceFirstUse() async {
    final p = await _prefs;
    final now = DateTime.now();
    var ms = p.getInt(_kFirstUseMs);
    if (ms == null) {
      ms = now.millisecondsSinceEpoch;
      await p.setInt(_kFirstUseMs, ms);
    }
    return retention.daysSince(DateTime.fromMillisecondsSinceEpoch(ms), now);
  }

  /// À appeler après un scan réussi (résultat affiché). Met à jour la série de
  /// scans (streak) et renvoie sa nouvelle valeur.
  Future<int> recordScan({required int savings}) async {
    final p = await _prefs;
    final now = DateTime.now();
    final prevScanMs = p.getInt(_kLastScanMs);
    final prevStreak = p.getInt(_kStreak) ?? 0;
    final daysSince = prevScanMs == null
        ? (1 << 30)
        : retention.daysSince(
            DateTime.fromMillisecondsSinceEpoch(prevScanMs),
            now,
          );
    final streak = logic.computeScanStreak(
      previousStreak: prevStreak,
      daysSinceLastScan: daysSince,
    );
    await p.setInt(_kScanCount, (p.getInt(_kScanCount) ?? 0) + 1);
    await p.setInt(_kLastSavings, savings);
    await p.setInt(_kLastScanMs, now.millisecondsSinceEpoch);
    await p.setInt(_kStreak, streak);
    return streak;
  }

  /// Série de scans en cours (0 si aucun scan encore).
  Future<int> currentStreak() async => (await _prefs).getInt(_kStreak) ?? 0;

  /// Vérifie si `totalSavings` (économies cumulées réelles) franchit un NOUVEAU
  /// palier. Retourne le palier atteint (à célébrer) ou null. Idempotent :
  /// marque le palier pour ne pas le re-célébrer.
  Future<int?> checkSavingsMilestone(int totalSavings) async {
    final p = await _prefs;
    final last = p.getInt(_kMilestone) ?? 0;
    final reached = logic.newSavingsMilestone(totalSavings, last);
    if (reached != null) await p.setInt(_kMilestone, reached);
    return reached;
  }

  /// À appeler après la génération d'une lettre.
  Future<void> recordLetter() async {
    final p = await _prefs;
    await p.setInt(_kLetterCount, (p.getInt(_kLetterCount) ?? 0) + 1);
  }

  Future<void> markRatingRequested() async =>
      (await _prefs).setBool(_kRatingRequested, true);

  Future<void> markFirstSavingCelebrated() async =>
      (await _prefs).setBool(_kFirstSavingCelebrated, true);

  Future<void> markReminderShown() async => (await _prefs).setInt(
    _kLastReminderMs,
    DateTime.now().millisecondsSinceEpoch,
  );

  /// Snapshot pour la décision post-scan (inclut le statut premium).
  Future<logic.EngagementSnapshot> snapshot() async {
    final p = await _prefs;
    final premium = await PremiumService.instance.isPremium();
    return logic.EngagementSnapshot(
      scanCount: p.getInt(_kScanCount) ?? 0,
      letterCount: p.getInt(_kLetterCount) ?? 0,
      lastSavings: p.getInt(_kLastSavings) ?? 0,
      isPremium: premium,
      ratingRequested: p.getBool(_kRatingRequested) ?? false,
      firstSavingCelebrated: p.getBool(_kFirstSavingCelebrated) ?? false,
    );
  }

  int _daysSince(int? ms) {
    if (ms == null) return 1 << 30; // « il y a très longtemps »
    final d = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(ms))
        .inDays;
    return d < 0 ? 0 : d;
  }

  /// Faut-il afficher la bannière « reviens scanner » sur l'accueil ?
  Future<bool> shouldRemindToScan() async {
    final p = await _prefs;
    return logic.shouldRemindToScan(
      scanCount: p.getInt(_kScanCount) ?? 0,
      daysSinceLastScan: _daysSince(p.getInt(_kLastScanMs)),
      daysSinceLastReminder: _daysSince(p.getInt(_kLastReminderMs)),
    );
  }
}
