/// Évaluation de la lisibilité d'un scan (logique pure, testable).
///
/// Deux niveaux :
/// - **pré-upload** (`imageBytes`) : une image minuscule = quasi vide / illisible.
/// - **post-analyse** (confiances du modèle) : le modèle « sait » s'il a pu lire.
///
/// On distingue 3 issues : `ok` (lisible), `review` (lu mais incertain → vérifier),
/// `retake` (illisible → recadrer et reprendre la photo).
enum ScanVerdict { ok, review, retake }

class ScanQuality {
  final ScanVerdict verdict;
  final String message;
  const ScanQuality(this.verdict, this.message);

  bool get isLegible => verdict != ScanVerdict.retake;
}

/// Seuils (ajustables après mesure sur le golden set).
const int kMinImageBytes =
    30 * 1024; // ~30 Ko : en dessous, image vide/trop compressée
const double kIllegibleConfidence =
    0.35; // confiance globale en dessous → illisible
const double kReviewAmountConfidence =
    0.6; // confiance montant en dessous → à vérifier

ScanQuality assessScanQuality({
  int? imageBytes,
  double? overallConfidence,
  double? amountConfidence,
}) {
  if (imageBytes != null && imageBytes < kMinImageBytes) {
    return const ScanQuality(
      ScanVerdict.retake,
      'Photo trop petite ou vide. Rapproche-toi et cadre la facture entière.',
    );
  }
  if (overallConfidence != null && overallConfidence < kIllegibleConfidence) {
    return const ScanQuality(
      ScanVerdict.retake,
      'Photo peu lisible. Pose la facture à plat, bien éclairée, sans reflet, puis reprends-la.',
    );
  }
  if (amountConfidence != null && amountConfidence < kReviewAmountConfidence) {
    return const ScanQuality(
      ScanVerdict.review,
      'Lecture incertaine du montant. Vérifie-le pour une analyse fiable.',
    );
  }
  return const ScanQuality(ScanVerdict.ok, 'Facture lisible ✓');
}
