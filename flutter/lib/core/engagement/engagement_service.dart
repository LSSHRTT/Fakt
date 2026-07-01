import 'package:shared_preferences/shared_preferences.dart';

import '../premium/premium_service.dart';
import 'engagement_logic.dart';

/// Persiste les compteurs d'engagement (scans, lettres, économies, note) via
/// shared_preferences, et expose des snapshots pour la logique PURE
/// (engagement_logic.dart). Aucune UI ici.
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

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// À appeler après un scan réussi (résultat affiché).
  Future<void> recordScan({required int savings}) async {
    final p = await _prefs;
    await p.setInt(_kScanCount, (p.getInt(_kScanCount) ?? 0) + 1);
    await p.setInt(_kLastSavings, savings);
    await p.setInt(_kLastScanMs, DateTime.now().millisecondsSinceEpoch);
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

  Future<void> markReminderShown() async =>
      (await _prefs).setInt(_kLastReminderMs, DateTime.now().millisecondsSinceEpoch);

  /// Snapshot pour la décision post-scan (inclut le statut premium).
  Future<EngagementSnapshot> snapshot() async {
    final p = await _prefs;
    final premium = await PremiumService.instance.isPremium();
    return EngagementSnapshot(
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
    final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms)).inDays;
    return d < 0 ? 0 : d;
  }

  /// Faut-il afficher la bannière « reviens scanner » sur l'accueil ?
  Future<bool> shouldRemindToScan() async {
    final p = await _prefs;
    return _shouldRemind(
      scanCount: p.getInt(_kScanCount) ?? 0,
      daysSinceLastScan: _daysSince(p.getInt(_kLastScanMs)),
      daysSinceLastReminder: _daysSince(p.getInt(_kLastReminderMs)),
    );
  }

  // Indirection pour rester alignée avec la logique pure testée.
  bool _shouldRemind({
    required int scanCount,
    required int daysSinceLastScan,
    required int daysSinceLastReminder,
  }) =>
      shouldRemindToScan(
        scanCount: scanCount,
        daysSinceLastScan: daysSinceLastScan,
        daysSinceLastReminder: daysSinceLastReminder,
      );
}
