import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../services/bill_service.dart';
import '../services/scan_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import 'import_screen.dart' show SingleImport;
import 'result_screen.dart';
import '../ui/app_icons.dart';
import '../ui/mascot.dart';
import '../ui/privacy_promise.dart';
import '../services/analytics.dart';
import '../ui/verdict_cards.dart' show ReadingCard;
import '../verdict.dart' show readingRows;

/// Préparation → envoi → lecture IA → comparaison. La facture scannée
/// reste lisible pendant que les étapes s’allument une à une.
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({
    super.key,
    required this.pages,
    this.onDelete,
    this.onScanAnother,
    this.returnResult = false,
  });

  /// Photos d'une même facture, dans l'ordre.
  final List<Uint8List> pages;
  final bool returnResult;
  final ValueChanged<Bill>? onDelete;
  final VoidCallback? onScanAnother;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  /// Message fixe sur la confidentialité, affiché pendant toute l'analyse.
  static const privacyNote =
      'Ta facture reste privée. Elle sert uniquement à ton analyse, la photo est supprimée juste après, '
      'et rien n’est vendu ni utilisé pour entraîner une IA.';

  int _step = 0;
  Bill? _bill;
  UserFacingError? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _step = 0;
      _bill = null;
      _error = null;
    });
    final service = BillService.instance;
    Analytics.log('scan_started', {'source': 'scan', 'pages': widget.pages.length});
    try {
      final scan = await ScanService.preparePhotos(widget.pages);
      final documentId = await service.upload(scan.jpeg, sourceHash: scan.hash);
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() => _step = 1);
      final billId = await service.extract(documentId, pages: scan.extraction);
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() => _step = 2);
      final bill = await service.bill(billId);
      if (!mounted) return;
      setState(() => _bill = bill);
      final comparison = await service.compare(billId);
      Analytics.log('scan_succeeded', {'source': 'scan', 'category': bill.category, 'savings': comparison.hasSavings});
      if (!mounted) return;
      setState(() => _step = 3);
      HapticFeedback.lightImpact();
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      if (widget.returnResult) {
        Navigator.of(context).pop<SingleImport>((
          billId: billId,
          bill: bill,
          comparison: comparison,
        ));
        return;
      }
      Navigator.of(context).pushReplacement(
        smoothRoute<void>(
          ResultScreen(
            billId: billId,
            bill: bill,
            comparison: comparison,
            onDelete: widget.onDelete,
            onScanAnother: widget.onScanAnother,
          ),
        ),
      );
    } on UserFacingError catch (e) {
      Analytics.log('scan_failed', {'source': 'scan', 'kind': e.kind.name});
      if (mounted) setState(() => _error = e);
    } catch (e) {
      final kind = problemKindOf(e);
      Analytics.log('scan_failed', {'source': 'scan', 'kind': kind.name});
      if (!mounted) return;
      setState(
        () => _error = UserFacingError(
          kind == ProblemKind.offline
              ? 'La connexion a été coupée pendant l’analyse.'
              : 'Une erreur est survenue : $e',
          kind: kind,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final done = _step >= 3;
    return Scaffold(
      body: AuroraBackground(
        intensity: 1.3,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    GlassIconButton(icon: AppIcons.close, size: 42, onTap: () => Navigator.of(context).pop()),
                    Expanded(
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            error != null
                                ? 'Oups'
                                : done
                                ? 'Terminé !'
                                : 'Analyse en cours',
                            key: ValueKey('${error != null}$done'),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    switchInCurve: Curves.easeOutCubic,
                    child: error != null
                        ? SingleChildScrollView(
                            key: const ValueKey('problem'),
                            physics: const BouncingScrollPhysics(),
                            child: ProblemView.fromError(
                              error,
                              onRetry: _run,
                              onBack: () => Navigator.of(context).pop(),
                            ),
                          )
                        : ScanProgress(
                            key: const ValueKey('progress'),
                            pages: widget.pages,
                            step: _step,
                            bill: _bill,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Le document et les données ont leurs propres zones de lecture.
class ScanProgress extends StatelessWidget {
  const ScanProgress({super.key, required this.pages, required this.step, this.bill});
  final List<Uint8List> pages;
  final int step;
  final Bill? bill;

  @override
  Widget build(BuildContext context) {
    final several = pages.length > 1, read = bill;
    final steps = [
      ('Envoi sécurisé', AppIcons.upload),
      (several ? 'Lecture de ${pages.length} pages' : 'Lecture de la facture', AppIcons.magic),
      ('Comparaison des tarifs', AppIcons.stats),
    ];
    final done = step >= steps.length;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = reduced ? Duration.zero : const Duration(milliseconds: 360);
    return LayoutBuilder(
      builder: (context, box) {
        final height = (box.maxHeight * .40).clamp(155.0, 305.0);
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: height,
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Center(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: reduced ? 0.0 : .32, end: 0.0),
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          builder: (_, v, child) => Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, .001)
                              ..rotateX(v),
                            child: child,
                          ),
                          child: AspectRatio(
                            aspectRatio: .73,
                            child: _Sheets(count: pages.length, child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.green.withValues(alpha: .5)),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: Image.memory(
                                    pages.first,
                                    fit: BoxFit.contain,
                                    cacheWidth: 650,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: AppIcon(AppIcons.document, size: 44, color: AppColors.muted),
                                    ),
                                  ),
                                ),
                              ),
                            )),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(width: 10, child: step == 1 && !reduced ? const _ScanRail() : null),
                    Expanded(
                      flex: 2,
                      child: FittedBox(
                        child: Mascot(
                          mood: done
                              ? MascotMood.ok
                              : step == 0
                              ? MascotMood.happy
                              : MascotMood.searching,
                          size: 108,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                liveRegion: true,
                child: Text(
                  done ? 'Analyse terminée' : 'Étape ${step + 1} sur ${steps.length}${read == null ? '' : ' · ${steps[step].$1}'}',
                  style: const TextStyle(color: AppColors.greenLight, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (int i = 0; i < steps.length; i++)
                    Expanded(
                      child: AnimatedContainer(
                        height: 4,
                        duration: duration,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: i < step
                              ? AppColors.green
                              : i == step
                              ? AppColors.greenDark
                              : AppColors.border,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (read != null)
                ReadingCard(rows: readingRows(read, pages: pages.length))
              else
                LiquidGlass(
                  radius: 24,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      for (int i = 0; i < steps.length; i++)
                        _StepRow(
                          label: steps[i].$1,
                          icon: steps[i].$2,
                          state: i < step
                              ? _StepState.done
                              : i == step
                              ? _StepState.running
                              : _StepState.waiting,
                          last: i == steps.length - 1,
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              const _PrivacyNote(),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}

/// La première page, avec les suivantes derrière elle et leur nombre.
class _Sheets extends StatelessWidget {
  const _Sheets({required this.count, required this.child});
  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => count < 2
      ? child
      : Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
          for (final shift in [if (count > 2) 10.0, 5.0])
            Positioned(
              left: shift, top: shift, right: -shift, bottom: -shift,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.green.withValues(alpha: .3)),
                ),
              ),
            ),
          child,
          Positioned(
            left: 8, right: 8, bottom: 10,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: AppColors.background.withValues(alpha: .85), borderRadius: BorderRadius.circular(20)),
                child: Text('$count pages', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
              ),
            ),
          ),
        ]);
}

/// Rail indépendant de l'image. Le curseur ne passe jamais sur un montant.
class _ScanRail extends StatefulWidget {
  const _ScanRail();
  @override
  State<_ScanRail> createState() => _ScanRailState();
}

class _ScanRailState extends State<_ScanRail> with SingleTickerProviderStateMixin {
  late final AnimationController scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);
  @override
  void dispose() {
    scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: scan,
    builder: (_, child) =>
        Align(alignment: Alignment(0, 2 * Curves.easeInOut.transform(scan.value) - 1), child: child),
    child: Container(
      width: 3,
      height: 42,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, AppColors.green, Colors.transparent],
        ),
      ),
    ),
  );
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${_AnalysisScreenState.privacyNote} Voir le détail',
      excludeSemantics: true,
      child: Pressable(
        onTap: () => PrivacyPromise.show(context),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: AppIcon(AppIcons.shield, size: 20, color: AppColors.green),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _AnalysisScreenState.privacyNote,
                key: const ValueKey('analysis-privacy-note'),
                style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
              ),
            ),
            const SizedBox(width: 6),
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: AppIcon(AppIcons.chevron, size: 18, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

enum _StepState { waiting, running, done }

class _StepRow extends StatelessWidget {
  const _StepRow({required this.label, required this.icon, required this.state, required this.last});

  final String label;
  final AppIconData icon;
  final _StepState state;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _StepState.done => AppColors.green,
      _StepState.running => AppColors.greenLight,
      _StepState.waiting => AppColors.muted.withValues(alpha: .5),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: state == _StepState.waiting ? .08 : .18),
                  border: Border.all(color: color.withValues(alpha: .6)),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                  child: switch (state) {
                    _StepState.done => const AppIcon(
                      AppIcons.check,
                      key: ValueKey('d'),
                      size: 18,
                      color: AppColors.green,
                    ),
                    _StepState.running =>
                      MediaQuery.disableAnimationsOf(context)
                          ? AppIcon(icon, size: 17, color: AppColors.greenLight)
                          : const Padding(
                              key: ValueKey('r'),
                              padding: EdgeInsets.all(8),
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.greenLight),
                            ),
                    _StepState.waiting => AppIcon(icon, key: const ValueKey('w'), size: 16, color: color),
                  },
                ),
              ),
              if (!last)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: state == _StepState.done ? AppColors.green : Colors.white.withValues(alpha: .1),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 7, bottom: last ? 0 : 18),
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 300),
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 16,
                  fontWeight: state == _StepState.running ? FontWeight.w800 : FontWeight.w600,
                  color: state == _StepState.waiting ? AppColors.muted : AppColors.text,
                ),
                child: Text(label),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
