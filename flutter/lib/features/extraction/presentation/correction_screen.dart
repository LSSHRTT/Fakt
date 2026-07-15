import 'package:flutter/material.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_ui.dart';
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
    text: widget.bill.billing.totalAmountInclTax?.toString() ?? '',
  );
  late final _provider = TextEditingController(
    text: widget.bill.provider?.name ?? widget.bill.provider?.rawName ?? '',
  );
  late BillCategory _category = widget.bill.category;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Montant invalide');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      // Mise à jour des champs corrigés + statut du document repassé à extracted.
      await supabase
          .from('bills')
          .update({
            'total_amount_incl_tax': amount,
            'provider_raw_name': _provider.text.trim(),
            'category': _category.name,
            'confidence_amount': 1.0, // validé manuellement
          })
          .eq('id', widget.billId);

      // Relance la comparaison avec les bonnes valeurs.
      await supabase.functions.invoke(
        'compare-bill',
        body: {'billId': widget.billId},
      );

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = 'Échec de l\'enregistrement.';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Vérifier la facture')),
      body: FaktBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const FaktNotice(
              title: 'Une vérification rapide',
              message:
                  'Certaines informations sont difficiles à lire. Corrige uniquement ce qui semble incorrect.',
              tone: FaktNoticeTone.warning,
            ),
            const SizedBox(height: 18),
            FaktCard(
              child: Column(
                children: [
                  TextField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Montant TTC (€)',
                      prefixIcon: const Icon(Icons.euro_rounded),
                      errorText: _error,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _provider,
                    decoration: const InputDecoration(
                      labelText: 'Fournisseur',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<BillCategory>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Catégorie',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: BillCategoryStyle.all
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Row(
                              children: [
                                Icon(
                                  e.value.icon,
                                  color: e.value.color,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(e.value.label),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _category = v ?? _category),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FaktButton(
              onPressed: _save,
              loading: _saving,
              icon: Icons.check_rounded,
              label: 'Valider et analyser',
            ),
          ],
        ),
      ),
    );
  }
}
