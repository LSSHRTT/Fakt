import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../services/bill_service.dart';
import '../services/scan_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import 'result_screen.dart';
import '../ui/app_icons.dart';
import '../ui/mascot.dart';
import '../ui/privacy_promise.dart';

/// Préparation → envoi → lecture IA → comparaison. La facture scannée est
/// balayée par un faisceau pendant que les étapes s'allument une à une.
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key, required this.bytes, this.onDelete, this.onScanAnother});

  final Uint8List bytes;
  final ValueChanged<Bill>? onDelete;
  final VoidCallback? onScanAnother;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  static const _steps = [
    ('Envoi sécurisé', AppIcons.upload),
    ('Lecture de la facture', AppIcons.magic),
    ('Comparaison au marché', AppIcons.stats),
  ];

  /// Message fixe sur la confidentialité, affiché pendant toute l'analyse.
  static const privacyNote =
      'Ta facture reste privée. Elle sert uniquement à ton analyse, la photo est supprimée juste après, '
      'et rien n’est vendu ni utilisé pour entraîner une IA.';

  static const _tips = [
    'En moyenne, un foyer peut économiser plus de 300 € par an en renégociant ses contrats.',
    'Changer de fournisseur d’électricité est gratuit et sans coupure.',
    'La loi Hamon permet de résilier son assurance à tout moment après un an.',
    'Les box internet augmentent souvent leurs prix après la première année.',
  ];

  int _step = 0;
  int _tip = 0;
  UserFacingError? _error;
  Timer? _tipTimer;

  @override
  void initState() {
    super.initState();
    _tip = math.Random().nextInt(_tips.length);
    _tipTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) setState(() => _tip = (_tip + 1) % _tips.length);
    });
    _run();
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() {
      _step = 0;
      _error = null;
    });
    final service = BillService.instance;
    try {
      final jpeg = await ScanService.prepare(widget.bytes);
      final documentId = await service.upload(jpeg);
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() => _step = 1);
      final billId = await service.extract(documentId);
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() => _step = 2);
      final comparison = await service.compare(billId);
      final bill = await service.bill(billId);
      if (!mounted) return;
      setState(() => _step = 3);
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        smoothRoute<void>(ResultScreen(
          billId: billId,
          bill: bill,
          comparison: comparison,
          onDelete: widget.onDelete,
          onScanAnother: widget.onScanAnother,
        )),
      );
    } on UserFacingError catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (e) {
      if (!mounted) return;
      final kind = problemKindOf(e);
      setState(() => _error = UserFacingError(
            kind == ProblemKind.offline ? 'La connexion a été coupée pendant l’analyse.' : 'Une erreur est survenue : $e',
            kind: kind,
          ));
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
                    const Spacer(),
                    AnimatedSwitcher(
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
                    const Spacer(),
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
                        : Column(
                            key: const ValueKey('progress'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: Center(
                                  child: _ScannedDocument(
                                    bytes: widget.bytes,
                                    scanning: !done,
                                    done: done,
                                    failed: false,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              LiquidGlass(
                                radius: 28,
                                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                                child: Column(
                                  children: [
                                    for (var i = 0; i < _steps.length; i++)
                                      _StepRow(
                                        label: _steps[i].$1,
                                        icon: _steps[i].$2,
                                        state: _stateFor(i),
                                        last: i == _steps.length - 1,
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              const _PrivacyNote(),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 64,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 500),
                                  transitionBuilder: (child, animation) => FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(begin: const Offset(0, .3), end: Offset.zero)
                                          .animate(animation),
                                      child: child,
                                    ),
                                  ),
                                  child: Row(
                                    key: ValueKey(_tip),
                                    children: [
                                      const AppIcon(AppIcons.idea, size: 22, color: AppColors.gold),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _tips[_tip],
                                          style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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

  _StepState _stateFor(int i) {
    if (i < _step) return _StepState.done;
    if (i == _step) return _error != null ? _StepState.failed : _StepState.running;
    return _StepState.waiting;
  }
}

/// La facture scannée, légèrement inclinée, balayée par un faisceau laser,
/// avec une grille de lecture qui apparaît.
class _ScannedDocument extends StatefulWidget {
  const _ScannedDocument({required this.bytes, required this.scanning, required this.done, required this.failed});

  final Uint8List bytes;
  final bool scanning;
  final bool done;
  final bool failed;

  @override
  State<_ScannedDocument> createState() => _ScannedDocumentState();
}

class _ScannedDocumentState extends State<_ScannedDocument> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.failed ? AppColors.danger : AppColors.green;
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .0012)
          ..rotateX((1 - v) * .5),
        child: Transform.scale(
          scale: .85 + .15 * v,
          child: Opacity(opacity: v.clamp(0, 1), child: child),
        ),
      ),
      child: AspectRatio(
        aspectRatio: .72,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accent.withValues(alpha: .7), width: 1.5),
            boxShadow: [BoxShadow(color: accent.withValues(alpha: .35), blurRadius: 40, spreadRadius: -6)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(widget.bytes, fit: BoxFit.cover, gaplessPlayback: true),
                // Voile sombre + grille pendant la lecture.
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: widget.scanning ? 1 : 0,
                  child: CustomPaint(painter: _GridPainter()),
                ),
                if (widget.scanning)
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final t = Curves.easeInOut.transform(_controller.value);
                      return Align(
                        alignment: Alignment(0, -1 + 2 * t),
                        child: Container(
                          height: 90,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: _controller.status == AnimationStatus.reverse
                                  ? Alignment.topCenter
                                  : Alignment.bottomCenter,
                              end: _controller.status == AnimationStatus.reverse
                                  ? Alignment.bottomCenter
                                  : Alignment.topCenter,
                              colors: [
                                AppColors.greenLight.withValues(alpha: .55),
                                AppColors.green.withValues(alpha: 0),
                              ],
                            ),
                            border: Border(
                              bottom: _controller.status == AnimationStatus.reverse
                                  ? BorderSide.none
                                  : const BorderSide(color: AppColors.greenLight, width: 2.5),
                              top: _controller.status == AnimationStatus.reverse
                                  ? const BorderSide(color: AppColors.greenLight, width: 2.5)
                                  : BorderSide.none,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                // Validation finale.
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 350),
                  opacity: widget.done ? 1 : 0,
                  child: Container(
                    color: AppColors.background.withValues(alpha: .55),
                    alignment: Alignment.center,
                    child: AnimatedScale(
                      scale: widget.done ? 1 : .3,
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.elasticOut,
                      child: const AppIcon(AppIcons.checkCircle, color: AppColors.green, size: 84),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black.withValues(alpha: .25));
    final paint = Paint()
      ..color = AppColors.green.withValues(alpha: .14)
      ..strokeWidth = 1;
    const step = 22.0;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _StepState { waiting, running, done, failed }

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
      _StepState.failed => AppColors.danger,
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
                    _StepState.done => const AppIcon(AppIcons.check, key: ValueKey('d'), size: 18, color: AppColors.green),
                    _StepState.failed =>
                      const AppIcon(AppIcons.close, key: ValueKey('f'), size: 18, color: AppColors.danger),
                    _StepState.running => const Padding(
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
