import 'package:flutter/material.dart';

import '../../features/extraction/domain/bill.dart';

/// Identité visuelle d'une catégorie de facture : icône + couleur + libellé.
/// Source unique du design — utilisée par l'historique, le résultat, la
/// correction… Évite de redéfinir les mêmes libellés/couleurs partout.
class BillCategoryStyle {
  final String label;
  final IconData icon;
  final Color color;
  const BillCategoryStyle(this.label, this.icon, this.color);

  /// À partir de la clé stockée en base (`bill.category` côté Postgres).
  factory BillCategoryStyle.fromKey(String? key) =>
      _byKey[key] ?? const BillCategoryStyle('Autre', Icons.receipt_long, Color(0xFF93A1B0));

  /// À partir de l'enum côté app (même clé via `.name`).
  factory BillCategoryStyle.of(BillCategory category) =>
      BillCategoryStyle.fromKey(category.name);

  /// Pastille ronde teintée avec l'icône — l'avatar visuel de la catégorie.
  Widget avatar({double size = 44}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(size * .28),
        ),
        child: Icon(icon, color: color, size: size * .52),
      );

  static const _byKey = <String, BillCategoryStyle>{
    'electricite': BillCategoryStyle('Électricité', Icons.bolt, Color(0xFFFBBF24)),
    'gaz': BillCategoryStyle('Gaz', Icons.local_fire_department, Color(0xFFFB7185)),
    'energie_duale': BillCategoryStyle('Énergie', Icons.energy_savings_leaf, Color(0xFF34D399)),
    'telecom_mobile': BillCategoryStyle('Mobile', Icons.smartphone, Color(0xFF22D3EE)),
    'telecom_internet': BillCategoryStyle('Internet', Icons.wifi, Color(0xFF60A5FA)),
    'assurance_auto': BillCategoryStyle('Assurance auto', Icons.directions_car, Color(0xFFA78BFA)),
    'assurance_habitation':
        BillCategoryStyle('Assurance habitation', Icons.home_outlined, Color(0xFF2DD4BF)),
    'assurance_sante': BillCategoryStyle('Mutuelle', Icons.favorite_outline, Color(0xFFF472B6)),
    'banque': BillCategoryStyle('Banque', Icons.account_balance, Color(0xFF818CF8)),
    'eau': BillCategoryStyle('Eau', Icons.water_drop, Color(0xFF38BDF8)),
    'autre': BillCategoryStyle('Autre', Icons.receipt_long, Color(0xFF93A1B0)),
  };

  /// Toutes les catégories sélectionnables (ordre stable pour les menus).
  static List<MapEntry<BillCategory, BillCategoryStyle>> get all =>
      BillCategory.values.map((c) => MapEntry(c, BillCategoryStyle.of(c))).toList();
}
