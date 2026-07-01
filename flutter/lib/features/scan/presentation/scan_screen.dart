import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/engagement/engagement_service.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/price_watch/price_increase.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../actions/presentation/letter_screen.dart';
import '../../extraction/presentation/correction_screen.dart';
import '../../price_watch/data/price_watch_repository.dart';
import '../../result/presentation/result_screen.dart';
import '../data/scan_repository.dart';
import '../domain/analysis_outcome.dart';
import '../domain/scan_quality.dart';

/// Parcours scan : capture OU import (PDF/photo déjà enregistrée) -> upload ->
/// analyse -> résultat. Vise les TAP 1/2 du parcours < 3 clics.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _repo = ScanRepository();
  final _priceWatch = PriceWatchRepository();
  String _status = '';
  bool _busy = false;
  // Affiche le choix Scanner/Importer au lieu de lancer la caméra direct.
  bool _choiceMade = false;

  Future<void> _startScan() async {
    setState(() => _choiceMade = true);
    try {
      final images = await CunningDocumentScanner.getPictures();
      if (images == null || images.isEmpty) {
        if (mounted) Navigator.of(context).pop();
        return;
      }
      await _process(File(images.first));
    } catch (_) {
      setState(() => _status = 'Scan annulé ou indisponible.');
    }
  }

  /// Import d'un fichier déjà enregistré (PDF ou photo) — pas besoin
  /// d'imprimer une facture reçue par e-mail pour la scanner.
  Future<void> _importFile() async {
    setState(() => _choiceMade = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'heic'],
      );
      final path = picked?.files.single.path;
      if (path == null) {
        if (mounted) Navigator.of(context).pop();
        return;
      }

      File image;
      if (path.toLowerCase().endsWith('.pdf')) {
        setState(() => _status = 'Lecture du PDF…');
        image = await _firstPageAsImage(File(path));
      } else {
        image = File(path);
      }
      await _process(image);
    } catch (e) {
      setState(() { _busy = false; _status = "Impossible d'importer ce fichier : $e"; });
    }
  }

  /// Rendu de la 1ʳᵉ page du PDF en image (l'IA lit une image, pas un PDF).
  Future<File> _firstPageAsImage(File pdf) async {
    final bytes = await pdf.readAsBytes();
    Uint8List? page;
    await for (final raster in Printing.raster(bytes, pages: [0], dpi: 200)) {
      page = await raster.toPng();
      break;
    }
    if (page == null) throw Exception('PDF illisible ou vide');
    final tmp = await getTemporaryDirectory();
    final out = File('${tmp.path}/import_${DateTime.now().microsecondsSinceEpoch}.png');
    await out.writeAsBytes(page);
    return out;
  }

  Future<void> _process(File image) async {
    setState(() { _busy = true; _status = 'Vérification de la photo…'; });
    try {
      // Pré-contrôle de lisibilité (taille) — évite de gaspiller une analyse.
      final pre = assessScanQuality(imageBytes: await image.length());
      if (pre.verdict == ScanVerdict.retake) {
        setState(() { _busy = false; _status = pre.message; });
        return;
      }

      setState(() => _status = 'Envoi de la facture…');
      final docId = await _repo.uploadDocument(image);
      setState(() => _status = 'Analyse en cours…');
      final result = await _repo.analyze(docId);

      // Interprétation (logique pure, testée dans analysis_outcome).
      final outcome = parseAnalysis(result);
      final bill = outcome.bill;
      final billId = outcome.billId;

      if (!mounted) return;

      // Lisibilité post-analyse : le modèle indique s'il a vraiment pu lire.
      final quality = assessScanQuality(
        overallConfidence: bill.confidence.overall,
        amountConfidence: bill.confidence.totalAmount,
      );
      if (quality.verdict == ScanVerdict.retake) {
        setState(() { _busy = false; _status = quality.message; });
        return;
      }
      final needsReview = outcome.needsReview || quality.verdict == ScanVerdict.review;

      // Faible confiance -> on propose d'abord la correction.
      if (needsReview && billId != null) {
        final corrected = await Navigator.of(context).push<bool>(MaterialPageRoute(
          builder: (_) => CorrectionScreen(billId: billId, bill: bill),
        ));
        if (corrected != true && mounted) {
          Navigator.of(context).pop();
          return;
        }
      }

      if (!mounted) return;

      // Rétention : mémorise ce scan (compteur + économie du jour) pour les
      // pop-ups d'engagement affichés au retour sur l'accueil.
      final savings = outcome.comparison.savingsVsAvg ?? 0;
      await EngagementService.instance.recordScan(savings: savings.round());

      // Détection de hausse de prix vs l'historique de la même catégorie
      // (non bloquant : en cas d'échec, on n'affiche simplement pas d'alerte).
      PriceIncrease? increase;
      try {
        final history = await _priceWatch.historyForCategory(bill.category.name);
        increase = detectIncrease(
          current: {
            'id': billId,
            'category': bill.category.name,
            'total_amount_incl_tax': bill.billing.totalAmountInclTax,
            'subscription_monthly': bill.contract?.subscriptionMonthly,
            'period_start': bill.billing.periodStart?.toIso8601String(),
            'period_end': bill.billing.periodEnd?.toIso8601String(),
            'issue_date': bill.billing.issueDate?.toIso8601String(),
          },
          history: history,
        );
      } catch (_) {/* pas d'alerte plutôt qu'une fausse alerte */}

      // Notifications : demande contextuelle (1er scan), (re)programme la
      // surveillance passive, et notifie immédiatement une hausse détectée.
      final notif = NotificationService.instance;
      await notif.requestPermissions();
      await notif.scheduleRescanReminder();
      if (increase != null) {
        await notif.showPriceIncrease(
          increase,
          categoryLabel: BillCategoryStyle.of(bill.category).label,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        // `resCtx` = contexte de l'écran Résultat (valide tant qu'il est
        // affiché). Indispensable : l'écran de scan est détruit par le
        // pushReplacement, donc son `context` est périmé -> la navigation des
        // boutons (lettre / changer) échouait en silence (« rien ne se passe »).
        builder: (resCtx) => ResultScreen(
          bill: bill,
          comparison: outcome.comparison,
          offers: outcome.offers,
          offersFraming: outcome.offersFraming,
          priceIncrease: increase,
          onGenerateLetter: () => Navigator.of(resCtx).push(MaterialPageRoute(
            builder: (_) => LetterScreen(bill: bill, billId: billId),
          )),
          onChangeProvider: () => Navigator.of(resCtx).push(MaterialPageRoute(
            builder: (_) => LetterScreen(bill: bill, billId: billId),
          )),
        ),
      ));
    } catch (e) {
      setState(() { _busy = false; _status = 'Erreur : ${e.toString()}'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: !_choiceMade ? _buildChoice() : _buildStatus(),
        ),
      ),
    );
  }

  Widget _buildChoice() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const BobbingMascot(size: 120),
        const SizedBox(height: 28),
        const Text('Scanne ta facture, ou importe un fichier déjà enregistré',
            textAlign: TextAlign.center),
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: _startScan,
          icon: const Icon(Icons.camera_alt),
          label: const Text('Scanner avec l\'appareil photo'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.onAccent,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _importFile,
          icon: const Icon(Icons.upload_file_outlined),
          label: const Text('Importer un PDF ou une photo'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ],
    );
  }

  Widget _buildStatus() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_busy) ...[
          const BobbingMascot(size: 120),
          const SizedBox(height: 24),
          const CircularProgressIndicator(color: AppColors.accent),
          const SizedBox(height: 20),
        ],
        Text(_status, textAlign: TextAlign.center),
        if (!_busy && _status.isNotEmpty) ...[
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => setState(() => _choiceMade = false),
            child: const Text('Réessayer'),
          ),
        ],
      ],
    );
  }
}
