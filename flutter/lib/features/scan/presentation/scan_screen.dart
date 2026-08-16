import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/engagement/engagement_service.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/notifications/notification_prefs.dart';
import '../../../core/price_watch/price_increase.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/glass_pane.dart';
import '../../../core/widgets/pressable.dart';
import '../../actions/presentation/letter_screen.dart';
import '../../extraction/domain/bill.dart';
import '../../extraction/presentation/correction_screen.dart';
import '../../price_watch/data/price_watch_repository.dart';
import '../../result/presentation/result_screen.dart';
import '../data/scan_repository.dart';
import '../domain/analysis_outcome.dart';
import '../domain/scan_quality.dart';

/// Parcours scan : capture OU import (PDF/photo déjà enregistrée) -> upload ->
/// analyse -> résultat. Vise les TAP 1/2 du parcours < 3 clics.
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
  // Affiche le choix Scanner/Importer au lieu de lancer la caméra direct.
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
    final out = File(
      '${tmp.path}/import_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await out.writeAsBytes(page);
    return out;
  }

  /// Effets de bord post-résultat, lancés en tâche de fond ([unawaited]) :
  /// enregistrement rétention + permissions + rappels + notification hausse.
  /// Jamais sur le chemin critique de l'affichage.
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
      // Pré-contrôle de lisibilité (taille) — évite de gaspiller une analyse.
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
        setState(() {
          _busy = false;
          _status = quality.message;
        });
        return;
      }
      final needsReview =
          outcome.needsReview || quality.verdict == ScanVerdict.review;

      // Faible confiance -> on propose d'abord la correction.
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

      // Économie trouvée (pour la rétention post-scan) + hausse de prix
      // (affichée dans le résultat, donc calculée avant navigation).
      final savings = outcome.comparison.savingsVsAvg ?? 0;

      // Détection de hausse de prix vs l'historique de la même catégorie
      // (borné par timeout — ne retarde jamais l'arrivée du résultat).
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
      HapticFeedback.mediumImpact(); // petit « pop » de succès avant le résultat

      // AVANT la permission système : navigation vers le résultat. Les effets
      // de bord (permissions notifications, rappels, enregistrement) partent
      // en tâche de fond — la boîte de dialogue système iOS ne bloque JAMAIS
      // l'arrivée du résultat (cause du « chargement infini » après scan).
      unawaited(_afterScan(savings: savings, increase: increase, bill: bill));

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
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
      appBar: AppBar(title: const Text('Analyser une facture')),
      body: FaktBackground(
        child: SafeArea(
          top: false,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: AnimatedSwitcher(
                  duration: reduceMotion ? Duration.zero : AppMotion.standard,
                  switchInCurve: AppMotion.enter,
                  switchOutCurve: AppMotion.exit,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween(begin: .985, end: 1.0).animate(animation),
                      child: child,
                    ),
                  ),
                  child: !_choiceMade ? _buildChoice() : _buildStatus(),
                ),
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
        const SizedBox(height: 6),
        const Center(
          child: FaktGlyphBadge(size: 84, icon: Icons.document_scanner_rounded),
        ),
        const SizedBox(height: 16),
        Text(
          'Ajouter une facture',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: theme.text,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          'Choisis la voie la plus simple. Chiffré, vérifiable, supprimable.',
          textAlign: TextAlign.center,
          style: TextStyle(color: theme.muted, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 20),
        _ScanSourceCard(
          icon: Icons.document_scanner_outlined,
          title: 'Scanner maintenant',
          subtitle: 'Cadre auto · netteté vérifiée',
          badge: 'Recommandé',
          onTap: _startScan,
          primary: true,
        ),
        const SizedBox(height: 10),
        _ScanSourceCard(
          icon: Icons.upload_file_outlined,
          title: 'Importer un fichier',
          subtitle: 'PDF, JPG, PNG, HEIC',
          onTap: _importFile,
        ),
        const SizedBox(height: 20),
        FaktStepIndicator(
          labels: const ['Ajout', 'Lecture', 'Comparaison', 'Décision'],
          current: 0,
          color: theme.primary,
        ),
        const SizedBox(height: 16),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 8,
          children: [
            _ScanTrust(icon: Icons.lock_outline_rounded, label: 'Chiffré'),
            _ScanTrust(
              icon: Icons.delete_outline_rounded,
              label: 'Supprimable',
            ),
            _ScanTrust(icon: Icons.tune_rounded, label: 'Corrigeable'),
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
    return FaktCard(
      key: const ValueKey('scan-status'),
      tone: _busy ? FaktCardTone.brand : FaktCardTone.raised,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_busy) ...[
            FaktStepIndicator(
              labels: const ['Prépare', 'Envoie', 'Analyse', 'Décide'],
              current: _currentStep,
              color: context.faktTheme.primary,
            ),
            const SizedBox(height: 22),
            const Center(child: _AnalyzingVisual()),
            const SizedBox(height: 10),
            Text(
              'On transforme les lignes en réponse claire',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 7),
            Text(
              'Montant, contrat, consommation et repère marché sont vérifiés dans cet ordre.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
          ],
          if (failed)
            FaktNotice(
              title: 'On n’a pas pu terminer',
              message: _status,
              tone: FaktNoticeTone.warning,
            )
          else
            Semantics(
              liveRegion: true,
              label: _status,
              child: AnimatedSwitcher(
                duration:
                    (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
                    ? Duration.zero
                    : AppMotion.standard,
                child: Text(
                  _status,
                  key: ValueKey(_status),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.faktTheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          if (failed) ...[
            const SizedBox(height: 18),
            FaktButton(
              onPressed: () => setState(() {
                _choiceMade = false;
                _status = '';
              }),
              icon: Icons.refresh_rounded,
              label: 'Réessayer autrement',
            ),
          ],
        ],
      ),
    );
  }
}

class _ScanSourceCard extends StatelessWidget {
  const _ScanSourceCard({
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
        tint: primary ? null : theme.surfaceLow,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: primary
                      ? theme.primary.withValues(alpha: .14)
                      : theme.surfaceHigh,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: primary
                        ? theme.primary.withValues(alpha: .22)
                        : theme.border,
                  ),
                ),
                child: Icon(
                  icon,
                  color: primary ? theme.primary : theme.muted,
                  size: 22,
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
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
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
                              color: theme.primary.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              badge!,
                              style: TextStyle(
                                color: theme.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: theme.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.muted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanTrust extends StatelessWidget {
  const _ScanTrust({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: theme.muted, size: 14),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Halo animé autour d'un glyphe financier premium — remplace la mascotte
/// disparue par une attente « vivante » et cohéente avec le language sombre.
class _AnalyzingVisual extends StatefulWidget {
  const _AnalyzingVisual();
  @override
  State<_AnalyzingVisual> createState() => _AnalyzingVisualState();
}

class _AnalyzingVisualState extends State<_AnalyzingVisual>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _c.stop();
      _c.value = .35;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _ring(double phase) {
    final t = (_c.value + phase) % 1.0;
    final theme = context.faktTheme;
    final size = 120 + t * 70;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.primary.withValues(alpha: (1 - t) * .45),
          width: 2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      return SizedBox(
        width: 160,
        height: 160,
        child: Center(child: FaktGlyphBadge(size: 112, icon: Icons.euro_rounded)),
      );
    }
    return SizedBox(
      width: 200,
      height: 200,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(
          alignment: Alignment.center,
          children: [
            _ring(0),
            _ring(0.5),
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.primary.withValues(alpha: .35),
                    theme.surface,
                  ],
                ),
                border: Border.all(color: theme.primary.withValues(alpha: .55)),
                boxShadow: [
                  BoxShadow(
                    color: theme.primary.withValues(alpha: .35),
                    blurRadius: 40,
                    spreadRadius: 4,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                '€',
                style: TextStyle(
                  color: theme.primary,
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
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
