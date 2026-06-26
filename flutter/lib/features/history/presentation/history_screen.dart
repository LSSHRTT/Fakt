import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/theme/app_theme.dart';

/// Historique des factures scannées.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await supabase
        .from('bills')
        .select('id, category, provider_raw_name, total_amount_incl_tax, created_at')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  static const _labels = {
    'electricite': 'Électricité', 'gaz': 'Gaz', 'energie_duale': 'Énergie',
    'telecom_mobile': 'Mobile', 'telecom_internet': 'Internet',
    'assurance_auto': 'Assurance auto', 'assurance_habitation': 'Assurance habitation',
    'assurance_sante': 'Mutuelle', 'banque': 'Banque', 'eau': 'Eau', 'autre': 'Autre',
  };

  @override
  Widget build(BuildContext context) {
    final euro = NumberFormat.currency(locale: 'fr_FR', symbol: '€', decimalDigits: 0);
    return Scaffold(
      appBar: AppBar(title: const Text('Mes factures')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }
          if (snap.hasError) {
            return Center(child: Text('Erreur de chargement.\n${snap.error}', textAlign: TextAlign.center));
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.inbox_outlined, size: 56, color: AppColors.muted),
                    const SizedBox(height: 12),
                    Text('Aucune facture pour l\'instant.\nScanne ta première facture !',
                        textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => setState(() => _future = _load()),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final b = items[i];
                final date = DateTime.tryParse(b['created_at'] ?? '');
                final amount = b['total_amount_incl_tax'];
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ListTile(
                    title: Text(b['provider_raw_name'] ?? 'Fournisseur inconnu'),
                    subtitle: Text([
                      _labels[b['category']] ?? b['category'],
                      if (date != null) DateFormat('dd/MM/yyyy').format(date),
                    ].join(' · ')),
                    trailing: Text(
                      amount == null ? '—' : euro.format(amount),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
