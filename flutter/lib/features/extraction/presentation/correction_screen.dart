import 'package:flutter/material.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/bill.dart';

/// Correction manuelle d'une facture marquée `needs_review`.
/// L'utilisateur valide/corrige les champs clés ; on relance la comparaison.
class CorrectionScreen extends StatefulWidget {
  final String billId;
  final Bill bill;
  const CorrectionScreen({super.key, required this.billId, required this.bill});

  @override
  State<CorrectionScreen> createState() => _CorrectionScreenState();
}

class _CorrectionScreenState extends State<CorrectionScreen> {
  late final _amount = TextEditingController(
      text: widget.bill.billing.totalAmountInclTax?.toString() ?? '');
  late final _provider = TextEditingController(
      text: widget.bill.provider?.name ?? widget.bill.provider?.rawName ?? '');
  late BillCategory _category = widget.bill.category;
  bool _saving = false;
  String? _error;

  static const _labels = {
    BillCategory.electricite: 'Électricité', BillCategory.gaz: 'Gaz',
    BillCategory.energie_duale: 'Énergie (duale)',
    BillCategory.telecom_mobile: 'Mobile', BillCategory.telecom_internet: 'Internet',
    BillCategory.assurance_auto: 'Assurance auto',
    BillCategory.assurance_habitation: 'Assurance habitation',
    BillCategory.assurance_sante: 'Mutuelle', BillCategory.banque: 'Banque',
    BillCategory.eau: 'Eau', BillCategory.autre: 'Autre',
  };

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Montant invalide');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      // Mise à jour des champs corrigés + statut du document repassé à extracted.
      await supabase.from('bills').update({
        'total_amount_incl_tax': amount,
        'provider_raw_name': _provider.text.trim(),
        'category': _category.name,
        'confidence_amount': 1.0, // validé manuellement
      }).eq('id', widget.billId);

      // Relance la comparaison avec les bonnes valeurs.
      await supabase.functions.invoke('compare-bill', body: {'billId': widget.billId});

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() { _saving = false; _error = 'Échec de l\'enregistrement.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vérifier la facture')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Nous ne sommes pas sûrs d\'avoir bien lu. Corrige si besoin :',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 20),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Montant TTC (€)',
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _provider,
            decoration: const InputDecoration(
              labelText: 'Fournisseur', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<BillCategory>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Catégorie', border: OutlineInputBorder()),
            items: _labels.entries
                .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                .toList(),
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: AppColors.accent,
              foregroundColor: const Color(0xFF04130C),
            ),
            child: _saving
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Valider et analyser'),
          ),
        ],
      ),
    );
  }
}
