import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/bill_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'result_screen.dart';

/// Envoi → lecture → comparaison, avec la progression visible.
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key, required this.bytes});

  final Uint8List bytes;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  static const _steps = ['Envoi de la photo', 'Lecture de la facture', 'Comparaison au marché'];

  int _step = 0;
  UserFacingError? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _step = 0;
      _error = null;
    });
    final service = BillService.instance;
    try {
      final documentId = await service.upload(widget.bytes);
      if (!mounted) return;
      setState(() => _step = 1);
      final billId = await service.extract(documentId);
      if (!mounted) return;
      setState(() => _step = 2);
      final comparison = await service.compare(billId);
      final bill = await service.bill(billId);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(billId: billId, bill: bill, comparison: comparison),
        ),
      );
    } on UserFacingError catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (e) {
      if (mounted) {
        setState(() => _error = UserFacingError('Une erreur est survenue : $e'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final running = error == null;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Analyse')),
      body: Aurora(
        intensity: running ? 1.2 : .6,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Semantics(
                    label: running ? 'Analyse de ta facture en cours' : 'Photo de ta facture',
                    child: ScanFrame(
                      active: running,
                      radius: 22,
                      color: running ? AppColors.green : AppColors.rose,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(widget.bytes, fit: BoxFit.cover),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, AppColors.background.withValues(alpha: .85)],
                                stops: const [.55, 1],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 20,
                            right: 20,
                            bottom: 18,
                            child: Row(
                              children: [
                                Expanded(
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 350),
                                    child: Text(
                                      running ? '${_steps[_step]}…' : 'Analyse interrompue',
                                      key: ValueKey('$_step$running'),
                                      style: AppType.display(22, weight: 420),
                                    ),
                                  ),
                                ),
                                Text('0${_step + 1}/0${_steps.length}', style: AppType.label(color: AppColors.green)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                for (var i = 0; i < _steps.length; i++) _StepRow(index: i, label: _steps[i], state: _stateFor(i)),
                const SizedBox(height: 14),
                if (error != null) ...[
                  Text(
                    error.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.text, fontSize: 15, height: 1.4),
                  ),
                  const SizedBox(height: 18),
                  if (!error.quota) FilledButton(onPressed: _run, child: const Text('Réessayer')),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Retour')),
                ] else
                  Text(
                    'EN GÉNÉRAL 10 À 20 SECONDES',
                    textAlign: TextAlign.center,
                    style: AppType.label(size: 10, color: AppColors.faint),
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

enum _StepState { waiting, running, done, failed }

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.label, required this.state});

  final int index;
  final String label;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final Widget icon = switch (state) {
      _StepState.done => const Icon(Icons.check_rounded, color: AppColors.green, size: 20),
      _StepState.running => const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      _StepState.failed => const Icon(Icons.close_rounded, color: AppColors.rose, size: 20),
      _StepState.waiting => const SizedBox.shrink(),
    };
    final active = state == _StepState.running;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: active ? AppColors.green.withValues(alpha: .08) : Colors.transparent,
        border: Border.all(color: active ? AppColors.green.withValues(alpha: .35) : AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            '0${index + 1}',
            style: AppType.label(color: state == _StepState.waiting ? AppColors.faint : AppColors.green),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: state == _StepState.waiting ? AppColors.muted : AppColors.text,
              ),
            ),
          ),
          SizedBox(width: 22, child: Center(child: icon)),
        ],
      ),
    );
  }
}
