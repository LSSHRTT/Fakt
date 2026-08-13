// Tests de la logique pure de lisibilité du scan.
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/scan/domain/scan_quality.dart';

void main() {
  test('image minuscule -> retake (recadrer)', () {
    final q = assessScanQuality(imageBytes: 5 * 1024);
    expect(q.verdict, ScanVerdict.retake);
    expect(q.isLegible, isFalse);
  });

  test('confiance globale très basse -> retake', () {
    final q = assessScanQuality(imageBytes: 500 * 1024, overallConfidence: 0.2);
    expect(q.verdict, ScanVerdict.retake);
  });

  test('montant peu sûr -> review (à vérifier)', () {
    final q = assessScanQuality(
      imageBytes: 500 * 1024,
      overallConfidence: 0.9,
      amountConfidence: 0.4,
    );
    expect(q.verdict, ScanVerdict.review);
    expect(q.isLegible, isTrue);
  });

  test('tout bon -> ok (lisible)', () {
    final q = assessScanQuality(
      imageBytes: 800 * 1024,
      overallConfidence: 0.95,
      amountConfidence: 0.97,
    );
    expect(q.verdict, ScanVerdict.ok);
    expect(q.message, contains('lisible'));
  });

  test('priorité : la taille prime sur la confiance', () {
    final q = assessScanQuality(
      imageBytes: 1024,
      overallConfidence: 0.99,
      amountConfidence: 0.99,
    );
    expect(q.verdict, ScanVerdict.retake);
  });
}
