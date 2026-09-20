import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/core/engagement/engagement_service.dart';
import 'package:fakt/core/notifications/notification_service.dart';
import 'package:fakt/core/notifications/notification_prefs.dart';
import 'package:fakt/core/price_watch/price_increase.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/features/actions/presentation/letter_screen.dart';
import 'package:fakt/features/extraction/domain/bill.dart';
import 'package:fakt/features/extraction/presentation/correction_screen.dart';
import 'package:fakt/features/price_watch/data/price_watch_repository.dart';
import 'package:fakt/features/result/presentation/result_screen.dart';
import 'package:fakt/features/scan/data/scan_repository.dart';
import 'package:fakt/features/scan/domain/analysis_outcome.dart';
import 'package:fakt/features/scan/domain/scan_quality.dart';

/// Parcours scan : capture OU import (PDF/photo déjà enregistrée) -> upload ->
/// analyse -> résultat. Vise les TAP 1/2 du parcours < 3 clics.
///
/// Design « moderne blanc/vert » (2026-09-20) : entièrement token-driven
/// (`context.faktTheme`), un seul accent émeraude, surfaces verre sobres,
/// aucun glow décoratif. L'accent est mis sur la lisibilité et la confiance.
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
        _status = 'Ce fichier ne peut pas être lu. Essaie une autre photo ou un PDF moins volumineux.';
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
      final docId = await _repo
          .uploadDocument(image)
          .timeout(
            const Duration(seconds: 45),
            onTimeout: () => throw ScanException(
              'Envoi trop long. Vérifie ta connexion et réessaie.',
            ),
          );
      setState(() => _status = 'Analyse en cours…');
      final result = await _repo
          .analyze(docId)
          .timeout(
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
        final history = await _priceWatch
            .historyForCategory(bill.category.name)
            .timeout(const Duration(seconds: 20));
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
        _status = 'L’analyse n’a pas abouti. Vérifie ta connexion ou réessaie avec une image plus nette.';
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
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      backgroundColor: Colors.transparent,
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
                transitionBuilder: (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
                child: !_choiceMade ? _buildChoice() : _buildStatus(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChoice() {
    final theme = context.faktTheme;
    return Column(
      key: const ValueKey('scan-choice'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        // Hero éditorial vertical : scanner monumental + titre centré.
        Column(
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: theme.primary.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: theme.primary.withValues(alpha: .22)),
              ),
              child: Icon(
                Icons.document_scanner_rounded,
                color: theme.primary,
                size: 34,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Ajouter une facture',
              style: TextStyle(
                color: theme.text,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Chiffré · Vérifiable · Supprimable',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.muted,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                letterSpacing: .2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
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
            _TrustChip(
              icon: Icons.delete_outline_rounded,
              label: 'Supprimable',
            ),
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
    final theme = context.faktTheme;
    final failed = !_busy && _status.isNotEmpty;
    return GlassPane(
      key: const ValueKey('scan-status'),
      radius: AppRadius.lg,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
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
            Text(
              'Traitement en cours',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.text,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _status,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.primary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Montant, contrat, consommation et repère marché sont vérifiés dans cet ordre.',
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.muted, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 18),
          ],
          if (failed)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.warning.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: theme.warning.withValues(alpha: .35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: theme.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Échec du traitement',
                        style: TextStyle(
                          color: theme.warning,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _status,
                    style: TextStyle(
                      color: theme.warning,
                      fontSize: 14,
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
                style: TextStyle(
                  color: theme.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (failed) ...[
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: () => setState(() {
                  _choiceMade = false;
                  _status = '';
                }),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Réessayer autrement'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Carte d'action : verre sobre, accent émeraude sur l'action recommandée.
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
    final theme = context.faktTheme;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: GlassPane(
        radius: AppRadius.lg,
        accent: primary ? theme.primary : null,
        borderColor: primary
            ? theme.primary.withValues(alpha: .40)
            : theme.border,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: primary
                    ? theme.primary.withValues(alpha: .12)
                    : theme.surfaceHigh,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                icon,
                color: primary ? theme.primary : theme.textSoft,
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
                          style: TextStyle(
                            color: theme.text,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primary.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(
                              color: theme.primary,
                              fontSize: 11,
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
                    style: TextStyle(color: theme.muted, fontSize: 14),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: theme.muted, size: 18),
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
    final theme = context.faktTheme;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 1,
                color: i <= current ? theme.primary : theme.border,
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
                  color: i <= current ? theme.primary : theme.surfaceHigh,
                  border: Border.all(
                    color: i <= current ? theme.primary : theme.border,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    color: i <= current ? theme.onPrimary : theme.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                labels[i],
                style: TextStyle(
                  color: i <= current ? theme.text : theme.muted,
                  fontSize: 12,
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
    final theme = context.faktTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: theme.muted, size: 14),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: theme.muted,
            fontSize: 12,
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
    final theme = context.faktTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return SizedBox(
        width: 64,
        height: 64,
        child: Center(
          child: Icon(Icons.euro_rounded, color: theme.primary, size: 32),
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
                    color: theme.primary.withValues(alpha: .15),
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
                  color: theme.primary,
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
                color: theme.primary.withValues(alpha: .08),
              ),
              alignment: Alignment.center,
              child: Text(
                '€',
                style: TextStyle(
                  color: theme.primary,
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
