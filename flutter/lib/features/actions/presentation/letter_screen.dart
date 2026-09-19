import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/engagement/engagement_service.dart';
import 'package:fakt/core/usage/usage_service.dart';
import 'package:fakt/features/extraction/domain/bill.dart';
import 'package:fakt/features/actions/data/letter_repository.dart';
import 'package:fakt/features/actions/data/letter_templates.dart';

/// Écran de génération de lettre de résiliation.
/// Style fintech utilitaire : formulaire dense, hiérarchie claire, action unique.
class LetterScreen extends StatefulWidget {
  final Bill bill;
  final String? billId;
  final String? customerName;
  const LetterScreen({
    super.key,
    required this.bill,
    this.billId,
    this.customerName,
  });

  @override
  State<LetterScreen> createState() => _LetterScreenState();
}

class _LetterScreenState extends State<LetterScreen> {
  final _repo = LetterRepository();
  late final LetterKind _kind = LetterTemplates.kindFor(widget.bill.category);

  late final _name = TextEditingController(
    text: widget.customerName ?? widget.bill.customer?.name ?? '',
  );
  final _address = TextEditingController();
  late final _city = TextEditingController();
  late final _postal = TextEditingController(
    text: widget.bill.customer?.postalCode ?? '',
  );
  late final _contract = TextEditingController(
    text: widget.bill.customer?.contractNumber ?? '',
  );
  final _providerAddress = TextEditingController();
  bool _generating = false;

  String get _effectiveDate {
    final d = DateTime.now().add(
      Duration(days: LetterTemplates.noticeDays(_kind)),
    );
    return DateFormat('dd/MM/yyyy').format(d);
  }

  bool get _needsOneYear =>
      _kind == LetterKind.assuranceHamon ||
      _kind == LetterKind.mutuelleInfraAnnuelle;

  Map<String, String> get _vars => {
    'customer_name': _name.text,
    'customer_address': _address.text,
    'postal_code': _postal.text,
    'city': _city.text,
    'provider_name':
        widget.bill.provider?.name ?? widget.bill.provider?.rawName ?? '',
    'provider_address': _providerAddress.text,
    'contract_number': _contract.text,
    'plan_name': widget.bill.contract?.planName ?? '',
    'today': DateFormat('dd/MM/yyyy').format(DateTime.now()),
    'effective_date': _effectiveDate,
  };

  Future<void> _generate() async {
    final can = await UsageService.instance.canGenerateLetter();
    if (!mounted) return;
    if (!can) {
      context.push('/premium');
      return;
    }
    setState(() => _generating = true);
    try {
      final pdf = await _repo.buildPdf(_kind, _vars);
      await Printing.sharePdf(bytes: pdf, filename: 'resiliation_myfakt.pdf');
      try {
        await EngagementService.instance.recordLetter();
      } catch (_) {}
      try {
        await _repo.recordGeneratedLetter(kind: _kind, billId: widget.billId);
      } catch (_) {}
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de générer le PDF : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _city.dispose();
    _postal.dispose();
    _contract.dispose();
    _providerAddress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.faktTheme;
    return Scaffold(
      backgroundColor: t.canvas,
      appBar: AppBar(
        backgroundColor: t.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          LetterTemplates.title(_kind),
          style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
        ),
        iconTheme: IconThemeData(color: t.muted),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeaderSummary(
                kind: _kind,
                effectiveDate: _effectiveDate,
                noticeDays: LetterTemplates.noticeDays(_kind),
              ),
              if (_needsOneYear) ...[
                const SizedBox(height: 12),
                _NoticeBanner(
                  title: 'Ancienneté du contrat',
                  message:
                      'Ce cadre n’est valable qu’après 1 an de contrat. Vérifie l’ancienneté avant d’envoyer.',
                  tone: _NoticeTone.warning,
                ),
              ],
              const SizedBox(height: 20),
              _SectionLabel(label: 'Informations expéditeur'),
              const SizedBox(height: 8),
              _FintechCard(
                children: [
                  _Field(controller: _name, label: 'Nom et prénom'),
                  const SizedBox(height: 14),
                  _Field(controller: _address, label: 'Adresse'),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked =
                          constraints.maxWidth < 340 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.2;
                      final postal = _Field(
                        controller: _postal,
                        label: 'Code postal',
                      );
                      final city = _Field(controller: _city, label: 'Ville');
                      if (stacked) {
                        return Column(
                          children: [postal, const SizedBox(height: 14), city],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: postal),
                          const SizedBox(width: 12),
                          Expanded(flex: 3, child: city),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  _Field(
                    controller: _contract,
                    label: 'N° de contrat / client',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _SectionLabel(label: 'Destinataire'),
              const SizedBox(height: 8),
              _FintechCard(
                children: [
                  _Field(
                    controller: _providerAddress,
                    label: 'Adresse du fournisseur (optionnel)',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _PrimaryButton(
                onPressed: _generating ? null : _generate,
                loading: _generating,
                label: 'Générer et partager le PDF',
                icon: Icons.picture_as_pdf_rounded,
              ),
              const SizedBox(height: 12),
              Text(
                'MyFakt fournit un modèle. Vérifie ta situation contractuelle avant envoi — ceci n’est pas un conseil juridique.',
                style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.4),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets utilitaires locaux — style fintech dense et neutre.
// ---------------------------------------------------------------------------

enum _NoticeTone { info, warning }

class _HeaderSummary extends StatelessWidget {
  const _HeaderSummary({
    required this.kind,
    required this.effectiveDate,
    required this.noticeDays,
  });
  final LetterKind kind;
  final String effectiveDate;
  final int noticeDays;

  @override
  Widget build(BuildContext context) {
    final t = context.faktTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.border, width: .7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description_outlined, size: 18, color: t.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Lettre de résiliation',
                  style: TextStyle(
                    color: t.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _MetaChip(
                icon: Icons.event_available_outlined,
                label: 'Prise d’effet',
                value: effectiveDate,
              ),
              const SizedBox(width: 10),
              _MetaChip(
                icon: Icons.schedule_outlined,
                label: 'Préavis',
                value: '$noticeDays j.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.faktTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: t.surfaceLow,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: t.border.withValues(alpha: .6), width: .5),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: t.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: t.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      color: t.text,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.title,
    required this.message,
    this.tone = _NoticeTone.info,
  });
  final String title;
  final String message;
  final _NoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final t = context.faktTheme;
    final color = tone == _NoticeTone.warning ? t.warning : t.info;
    final bg = color.withValues(alpha: .12);
    final border = color.withValues(alpha: .35);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: .7),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            tone == _NoticeTone.warning
                ? Icons.warning_amber_rounded
                : Icons.info_outline_rounded,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: t.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    color: t.textSoft,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    final t = context.faktTheme;
    return Text(
      label.toUpperCase(),
      style: TextStyle(
        color: t.muted,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: .8,
      ),
    );
  }
}

class _FintechCard extends StatelessWidget {
  const _FintechCard({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return GlassPane(
      radius: AppRadius.lg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(children: children),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.controller, required this.label});
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: t.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: TextStyle(color: t.text, fontSize: 14.5),
          decoration: InputDecoration(
            filled: true,
            fillColor: t.surfaceLow,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: t.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: t.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: t.primary, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.onPressed,
    required this.label,
    this.loading = false,
    this.icon,
  });
  final VoidCallback? onPressed;
  final String label;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.faktTheme;
    final disabled = onPressed == null || loading;
    return SizedBox(
      height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: disabled ? t.primary.withValues(alpha: .45) : t.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: disabled ? null : onPressed,
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: t.onPrimary,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 18, color: t.onPrimary),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: TextStyle(
                            color: t.onPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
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
