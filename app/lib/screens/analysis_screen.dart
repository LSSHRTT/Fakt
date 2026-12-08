import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/bill_service.dart';
import '../theme.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Analyse')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 170,
                  child: Image.memory(widget.bytes, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 28),
              for (var i = 0; i < _steps.length; i++) _StepRow(label: _steps[i], state: _stateFor(i)),
              const Spacer(),
              if (error != null) ...[
                Text(
                  error.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.text, fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 18),
                if (!error.quota) FilledButton(onPressed: _run, child: const Text('Réessayer')),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Retour'),
                ),
              ] else
                const Text(
                  'Ça prend en général 10 à 20 secondes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
            ],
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
  const _StepRow({required this.label, required this.state});

  final String label;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final Widget icon = switch (state) {
      _StepState.done => const Icon(Icons.check_circle_rounded, color: AppColors.green),
      _StepState.running => const SizedBox(
          width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
      _StepState.failed => const Icon(Icons.error_rounded, color: AppColors.danger),
      _StepState.waiting => const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.border),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          SizedBox(width: 26, child: Center(child: icon)),
          const SizedBox(width: 14),
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: state == _StepState.running ? FontWeight.w700 : FontWeight.w500,
              color: state == _StepState.waiting ? AppColors.muted : AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
