import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import 'package:fakt/features/scan/core/theme/app_theme.dart';
import 'package:fakt/features/scan/core/theme/bill_category_style.dart';
import 'package:fakt/features/scan/core/engagement/engagement_service.dart';
import 'package:fakt/features/scan/core/notifications/notification_service.dart';
import 'package:fakt/features/scan/core/notifications/notification_prefs.dart';
import 'package:fakt/features/scan/core/price_watch/price_increase.dart';
import 'package:fakt/features/scan/core/widgets/fakt_brand.dart';
import 'package:fakt/features/scan/core/widgets/fakt_ui.dart';
import 'package:fakt/features/scan/core/widgets/pressable.dart';
import 'package:fakt/features/scan/actions/presentation/letter_screen.dart';
import 'package:fakt/features/scan/extraction/domain/bill.dart';
import 'package:fakt/features/scan/extraction/presentation/correction_screen.dart';
import 'package:fakt/features/scan/price_watch/data/price_watch_repository.dart';
import 'package:fakt/features/scan/result/presentation/result_screen.dart';
import 'package:fakt/features/scan/data/scan_repository.dart';
import 'package:fakt/features/scan/domain/analysis_outcome.dart';
import 'package:fakt/features/scan/domain/scan_quality.dart';

/// Parcours scan : capture OU import (PDF/photo déjà enregistrée) -> upload ->
/// analyse -> résultat. Vise les TAP 1/2 du parcours < 3 clics.
///
/// Style « fintech utilitaire » : hiérarchie dense, typographie fonctionnelle,
/// palette teal/slate, pas de glassmorphism décoratif, feedback opérationnel
/// explicite. L'accent est mis sur la lisibilité et la confiance plutôt que
/// sur l'ornement.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, this.autoStart = false});

  /// Opens the native camera as soon as the route is ready. The explicit
  /// choice screen remains available for deep links and tests.
  final bool autoStart;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _repo = ScanRepository();
  final _priceWatch = PriceWatchRepository();
  String _status = '';
  bool _busy = false;
  bool _choiceMade = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_choiceMade) _startScan();
      });
    }
  }

  Future<void> _startScan() async {
    setState(() => _choiceMade = true);
    try {
      final images = await CunningDocumentScanner.getPictures();
      if (images == null || images.isEmpty) {
        if (mounted) setState(() => _choiceMade = false);
        return;
      }
      await _process(File(images.first));
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = 'Scan annulé ou indisponible.');
    }
  }

  Future<void> _importFile() async {
    setState(() => _choiceMade = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'heic'],
      );
      final path = picked?.files.single.path;
      if (path == null) {
        if (mounted) setState(() => _choiceMade = false);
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
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status =
            'Ce fichier ne peut pas être lu. Essaie une autre photo ou un PDF moins volumineux.';
      });
    }
  }

  Future<File> _firstPageAsImage(File pdf) async {
    final bytes = await pdf.readAsBytes();
    Uint8List? page;
    await for (final raster in Printing.raster(bytes, pages: [0], dpi: 200)) {
      page = await raster.toPng();
      break;
    }
    if (page == null) throw Exception('PDF illisible ou vide');
    final tmp = await getTemporaryDirectory();
    final out = File(
      '${tmp.path}/import_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await out.writeAsBytes(page);
    return out;
  }

  Future<void> _afterScan({
    required double savings,
    required PriceIncrease? increase,
    required Bill bill,
  }) async {
    try {
      await EngagementService.instance.recordScan(savings: savings.round());
      final notif = NotificationService.instance;
      await notif.requestPermissions();
      await notif.scheduleRescanReminder();
      if (increase != null &&
          await NotificationPrefs.instance.alertsEnabled()) {
        await notif.showPriceIncrease(
          increase,
          categoryLabel: BillCategoryStyle.of(bill.category).label,
        );
      }
    } catch (_) {
      // Les effets de bord sont optionnels par définition.
    }
  }

  Future<void> _process(File image) async {
    setState(() {
      _busy = true;
      _status = 'Vérification de la photo…';
    });
    try {
      final pre = assessScanQuality(imageBytes: await image.length());
      if (pre.verdict == ScanVerdict.retake) {
        setState(() {
          _busy = false;
          _status = pre.message;
        });
        return;
      }

      setState(() => _status = 'Envoi de la facture…');
      final docId = await _repo.uploadDocument(image).timeout(
        const Duration(seconds: 45),
        onTimeout: () => throw ScanException(
          'Envoi trop long. Vérifie ta connexion et réessaie.',
        ),
      );
      setState(() => _status = 'Analyse en cours…');
      final result = await _repo.analyze(docId).timeout(
        const Duration(seconds: 75),
        onTimeout: () => throw ScanException(
          'Analyse trop longue. Réessaie dans un instant.',
        ),
      );

      final outcome = parseAnalysis(result);
      final bill = outcome.bill;
      final billId = outcome.billId;

      if (!mounted) return;

      final quality = assessScanQuality(
        overallConfidence: bill.confidence.overall,
        amountConfidence: bill.confidence.totalAmount,
      );
      if (quality.verdict == ScanVerdict.retake) {
        setState(() {
          _busy = false;
          _status = quality.message;
        });
        return;
      }
      final needsReview =
          outcome.needsReview || quality.verdict == ScanVerdict.review;

      if (needsReview && billId != null) {
        final corrected = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => CorrectionScreen(billId: billId, bill: bill),
          ),
        );
        if (corrected != true && mounted) {
          Navigator.of(context).pop();
          return;
        }
      }

      if (!mounted) return;

      final savings = outcome.comparison.savingsVsAvg ?? 0;

      PriceIncrease? increase;
      try {
        final history = await _priceWatch.historyForCategory(
          bill.category.name,
        ).timeout(const Duration(seconds: 20));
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
      } catch (_) {
        /* pas d'alerte plutôt qu'une fausse alerte */
      }

      if (!mounted) return;
      HapticFeedback.mediumImpact();

      unawaited(_afterScan(savings: savings, increase: increase, bill: bill));

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (resCtx) => ResultScreen(
            bill: bill,
            comparison: outcome.comparison,
            offers: outcome.offers,
            offersFraming: outcome.offersFraming,
            priceIncrease: increase,
            onGenerateLetter: () => Navigator.of(resCtx).push(
              MaterialPageRoute(
                builder: (_) => LetterScreen(bill: bill, billId: billId),
              ),
            ),
            onChangeProvider: () => Navigator.of(resCtx).push(
              MaterialPageRoute(
                builder: (_) => LetterScreen(bill: bill, billId: billId),
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status =
            'L’analyse n’a pas abouti. Vérifie ta connexion ou réessaie avec une image plus nette.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analyser une facture'),
        backgroundColor: _FintechColors.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      backgroundColor: _FintechColors.background,
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AnimatedSwitcher(
                duration: reduceMotion ? Duration.zero : AppMotion.standard,
                switchInCurve: AppMotion.enter,
                switchOutCurve: AppMotion.exit,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: child,
                ),
                child: !_choiceMade ? _buildChoice() : _buildStatus(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChoice() {
    return Column(
      key: const ValueKey('scan-choice'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        // En-tête utilitaire : icône sobre + titre fonctionnel
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _FintechColors.accent.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _FintechColors.accent.withValues(alpha: .20),
                ),
              ),
              child: const Icon(
                Icons.document_scanner_rounded,
                color: _FintechColors.accent,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Ajouter une facture',
              style: TextStyle(
                color: _FintechColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Chiffré · Vérifiable · Supprimable',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _FintechColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: .2,
          ),
        ),
        const SizedBox(height: 24),
        _FintechActionCard(
          icon: Icons.document_scanner_outlined,
          title: 'Scanner maintenant',
          subtitle: 'Cadre auto · Netteté vérifiée',
          badge: 'Recommandé',
          onTap: _startScan,
          primary: true,
        ),
        const SizedBox(height: 10),
        _FintechActionCard(
          icon: Icons.upload_file_outlined,
          title: 'Importer un fichier',
          subtitle: 'PDF · JPG · PNG · HEIC',
          onTap: _importFile,
        ),
        const SizedBox(height: 24),
        // Stepper compact style dashboard
        const _FintechStepper(
          labels: ['Ajout', 'Lecture', 'Comparaison', 'Décision'],
          current: 0,
        ),
        const SizedBox(height: 20),
        // Trust signals en ligne, discrets
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _TrustChip(icon: Icons.lock_outline_rounded, label: 'Chiffré'),
            SizedBox(width: 16),
            _TrustChip(icon: Icons.delete_outline_rounded, label: 'Supprimable'),
            SizedBox(width: 16),
            _TrustChip(icon: Icons.tune_rounded, label: 'Corrigeable'),
          ],
        ),
      ],
    );
  }

  int get _currentStep {
    if (_status.contains('Envoi')) return 1;
    if (_status.contains('Analyse')) return 2;
    if (!_busy && _status.isEmpty) return 3;
    return 0;
  }

  Widget _buildStatus() {
    final failed = !_busy && _status.isNotEmpty;
    return Container(
      key: const ValueKey('scan-status'),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        color: _FintechColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _FintechColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_busy) ...[
            _FintechStepper(
              labels: const ['Prépare', 'Envoie', 'Analyse', 'Décide'],
              current: _currentStep,
            ),
            const SizedBox(height: 28),
            const Center(child: _ProcessingIndicator()),
            const SizedBox(height: 16),
            const Text(
              'Traitement en cours',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _FintechColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _status,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _FintechColors.accent,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Montant, contrat, consommation et repère marché sont vérifiés dans cet ordre.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _FintechColors.textMuted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (failed)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _FintechColors.warningBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _FintechColors.warningBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.error_outline_rounded,
                          color: _FintechColors.warningText, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Échec du traitement',
                        style: TextStyle(
                          color: _FintechColors.warningText,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _status,
                    style: const TextStyle(
                      color: _FintechColors.warningText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            )
          else if (_busy)
            Semantics(
              liveRegion: true,
              label: _status,
              child: const SizedBox.shrink(),
            )
          else
            Semantics(
              liveRegion: true,
              label: _status,
              child: Text(
                _status,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _FintechColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          if (failed) ...[
            const SizedBox(height: 18),
            SizedBox(
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => setState(() {
                  _choiceMade = false;
                  _status = '';
                }),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Réessayer autrement'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _FintechColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Palette fintech utilitaire — teal/slate, pas de violet/indigo générique.
// ---------------------------------------------------------------------------

class _FintechColors {
  _FintechColors._();

  static const background = Color(0xFFF4F6F8);
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF1A2332);
  static const textMuted = Color(0xFF6B7A8D);
  static const accent = Color(0xFF0D9488); // teal-600
  static const accentSoft = Color(0xFFCCFBF1); // teal-100
  static const border = Color(0xFFE2E8F0);
  static const warningBg = Color(0xFFFFF7ED);
  static const warningBorder = Color(0xFFFED7AA);
  static const warningText = Color(0xFF9A3412);
}

// ---------------------------------------------------------------------------
// Carte d'action style fintech : fond blanc, bordure fine, badge discret.
// ---------------------------------------------------------------------------

class _FintechActionCard extends StatelessWidget {
  const _FintechActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
    this.primary = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _FintechColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: primary
                ? _FintechColors.accent.withValues(alpha: .40)
                : _FintechColors.border,
            width: primary ? 1.5 : 1,
          ),
          boxShadow: primary
              ? [
                  BoxShadow(
                    color: _FintechColors.accent.withValues(alpha: .08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: primary
                    ? _FintechColors.accentSoft
                    : _FintechColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: primary ? _FintechColors.accent : _FintechColors.textMuted,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: _FintechColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _FintechColors.accentSoft,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              color: _FintechColors.accent,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .2,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _FintechColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _FintechColors.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stepper horizontal compact, style tableau de bord financier.
// ---------------------------------------------------------------------------

class _FintechStepper extends StatelessWidget {
  const _FintechStepper({required this.labels, required this.current});

  final List<String> labels;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 1,
                color: i <= current
                    ? _FintechColors.accent
                    : _FintechColors.border,
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= current
                      ? _FintechColors.accent
                      : _FintechColors.background,
                  border: Border.all(
                    color: i <= current
                        ? _FintechColors.accent
                        : _FintechColors.border,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    color: i <= current ? Colors.white : _FintechColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                labels[i],
                style: TextStyle(
                  color: i <= current
                      ? _FintechColors.textPrimary
                      : _FintechColors.textMuted,
                  fontSize: 10,
                  fontWeight: i <= current ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Trust chip : icône + label en ligne, discret.
// ---------------------------------------------------------------------------

class _TrustChip extends StatelessWidget {
  const _TrustChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _FintechColors.textMuted, size: 13),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: _FintechColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Indicateur de traitement : spinner sobre + anneau teal, pas de halo décoratif.
// ---------------------------------------------------------------------------

class _ProcessingIndicator extends StatefulWidget {
  const _ProcessingIndicator();
  @override
  State<_ProcessingIndicator> createState() => _ProcessingIndicatorState();
}

class _ProcessingIndicatorState extends State<_ProcessingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _c.stop();
      _c.value = .5;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return const SizedBox(
        width: 64,
        height: 64,
        child: Center(
          child: Icon(Icons.euro_rounded, color: _FintechColors.accent, size: 32),
        ),
      );
    }
    return SizedBox(
      width: 80,
      height: 80,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(
          alignment: Alignment.center,
          children: [
            // Anneau extérieur rotatif
            Transform.rotate(
              angle: _c.value * 2 * 3.14159,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _FintechColors.accent.withValues(alpha: .15),
                    width: 2,
                  ),
                ),
              ),
            ),
            // Arc actif
            Transform.rotate(
              angle: -_c.value * 2 * 3.14159,
              child: SizedBox(
                width: 72,
                height: 72,
                child: CircularProgressIndicator(
                  value: .25,
                  strokeWidth: 2.5,
                  strokeCap: StrokeCap.round,
                  color: _FintechColors.accent,
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),
            // Symbole central statique
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _FintechColors.accent.withValues(alpha: .08),
              ),
              alignment: Alignment.center,
              child: const Text(
                '€',
                style: TextStyle(
                  color: _FintechColors.accent,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}