import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../actions/presentation/letter_screen.dart';
import '../../extraction/presentation/correction_screen.dart';
import '../../result/presentation/result_screen.dart';
import '../data/scan_repository.dart';
import '../domain/analysis_outcome.dart';
import '../domain/scan_quality.dart';

/// Parcours scan : capture (détection de bords) -> upload -> analyse -> résultat.
/// Vise les TAP 1/2 du parcours < 3 clics ; l'analyse est ensuite automatique.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _repo = ScanRepository();
  String _status = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScan());
  }

  Future<void> _startScan() async {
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
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        // `resCtx` = contexte de l'écran Résultat (valide tant qu'il est
        // affiché). Indispensable : l'écran de scan est détruit par le
        // pushReplacement, donc son `context` est périmé -> la navigation des
        // boutons (lettre / changer) échouait en silence (« rien ne se passe »).
        builder: (resCtx) => ResultScreen(
          bill: bill,
          comparison: outcome.comparison,
          offers: outcome.offers,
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
          child: Column(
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
                  onPressed: _startScan,
                  child: const Text('Réessayer'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
