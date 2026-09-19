import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fakt/core/config/supabase_client.dart';
import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/features/extraction/domain/bill.dart';

/// Correction manuelle d'une facture marquée `needs_review`.
/// Style fintech utilitaire : densité, contraste, feedback immédiat.
class CorrectionScreen extends StatefulWidget {
  final String billId;
  final Bill bill;
  const CorrectionScreen({super.key, required this.billId, required this.bill});

  @override
  State<CorrectionScreen> createState() => _CorrectionScreenState();
}

class _CorrectionScreenState extends State<CorrectionScreen> {
  late final _amount = TextEditingController(
    text: widget.bill.billing.totalAmountInclTax?.toStringAsFixed(2) ?? '',
  );
  late final _provider = TextEditingController(
    text: widget.bill.provider?.name ?? widget.bill.provider?.rawName ?? '',
  );
  late BillCategory _category = widget.bill.category;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final normalized = _amount.text.replaceAll(' ', '').replaceAll(',', '.');
    final amount = double.tryParse(normalized);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Montant invalide');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await supabase
          .from('bills')
          .update({
            'total_amount_incl_tax': amount,
            'provider_raw_name': _provider.text.trim(),
            'category': _category.name,
            'confidence_amount': 1.0,
          })
          .eq('id', widget.billId);

      await supabase.functions.invoke(
        'compare-bill',
        body: {'billId': widget.billId},
      );

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = "Échec de l'enregistrement.";
      });
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _provider.dispose();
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
          'Vérifier la facture',
          style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
        ),
        iconTheme: IconThemeData(color: t.muted),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            _NoticeBanner(
              title: 'Vérification requise',
              message:
                  'Certaines informations sont peu lisibles. Corrige uniquement ce qui semble incorrect.',
              tone: _NoticeTone.warning,
            ),
            const SizedBox(height: 20),
            _SectionLabel(label: 'Données clés'),
            const SizedBox(height: 8),
            _FintechCard(
              children: [
                _MoneyField(
                  controller: _amount,
                  label: 'Montant TTC',
                  error: _error,
                  enabled: !_saving,
                ),
                const SizedBox(height: 16),
                _TextField(
                  controller: _provider,
                  label: 'Fournisseur',
                  icon: Icons.storefront_outlined,
                  enabled: !_saving,
                ),
                const SizedBox(height: 16),
                _CategoryField(
                  value: _category,
                  enabled: !_saving,
                  onChanged: (v) => setState(() => _category = v),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _PrimaryButton(
              onPressed: _saving ? null : _save,
              loading: _saving,
              label: 'Valider et analyser',
              icon: Icons.check_rounded,
            ),
            const SizedBox(height: 12),
            Text(
              'Les corrections relancent automatiquement la comparaison.',
              style: TextStyle(color: t.muted, fontSize: 12, height: 1.4),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets utilitaires locaux — style fintech dense et neutre.
// ---------------------------------------------------------------------------

enum _NoticeTone { info, warning }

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

class _MoneyField extends StatelessWidget {
  const _MoneyField({
    required this.controller,
    required this.label,
    this.error,
    this.enabled = true,
  });
  final TextEditingController controller;
  final String label;
  final String? error;
  final bool enabled;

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
          enabled: enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.,\s]')),
          ],
          style: TextStyle(
            color: t.text,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            hintText: '0,00',
            hintStyle: TextStyle(
              color: t.muted2,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
            prefixText: '€  ',
            prefixStyle: TextStyle(
              color: t.muted,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            suffixIcon: error != null
                ? const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: Color(0xFFEF4444),
                  )
                : null,
            filled: true,
            fillColor: t.surfaceLow,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: error != null ? const Color(0xFFEF4444) : t.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: error != null ? const Color(0xFFEF4444) : t.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: t.primary, width: 1.4),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: t.border.withValues(alpha: .5)),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 4),
          Text(
            error!,
            style: const TextStyle(color: Color(0xFFEF4444), fontSize: 11.5),
          ),
        ],
      ],
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.label,
    this.icon,
    this.enabled = true,
  });
  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final bool enabled;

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
          enabled: enabled,
          style: TextStyle(color: t.text, fontSize: 14.5),
          decoration: InputDecoration(
            prefixIcon: icon != null
                ? Icon(icon, size: 18, color: t.muted)
                : null,
            prefixIconConstraints: const BoxConstraints(
              minWidth: 38,
              minHeight: 0,
            ),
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
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: t.border.withValues(alpha: .5)),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });
  final BillCategory value;
  final ValueChanged<BillCategory> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Catégorie',
          style: TextStyle(
            color: t.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<BillCategory>(
          initialValue: value,
          isExpanded: true,
          dropdownColor: t.surfaceHigh,
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: t.muted),
          style: TextStyle(color: t.text, fontSize: 14.5),
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.category_outlined, size: 18, color: t.muted),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 38,
              minHeight: 0,
            ),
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
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: t.border.withValues(alpha: .5)),
            ),
          ),
          items: BillCategoryStyle.all.map((e) {
            final style = e.value;
            return DropdownMenuItem<BillCategory>(
              value: e.key,
              child: Row(
                children: [
                  Icon(style.icon, size: 16, color: style.color),
                  const SizedBox(width: 10),
                  Text(
                    style.label,
                    style: TextStyle(color: t.text, fontSize: 14),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: enabled ? (v) => onChanged(v ?? value) : null,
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
