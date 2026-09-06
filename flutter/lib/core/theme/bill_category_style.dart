import 'package:flutter/material.dart';

import 'package:fakt/core/features/extraction/domain/bill.dart';

/// Identité visuelle d'une catégorie (icône + couleur + libellé).
/// Sur fond sombre : on garde des couleurs saturées mais pas criardes, pour
/// que l'accent (économie) reste le seul signal fort à l'écran.
class BillCategoryStyle {
  final String label;
  final IconData icon;
  final Color color;
  const BillCategoryStyle(this.label, this.icon, this.color);

  factory BillCategoryStyle.fromKey(String? key) =>
      _byKey[key] ??
      const BillCategoryStyle('Autre', Icons.receipt_long, Color(0xFF94A3B8));

  factory BillCategoryStyle.of(BillCategory category) =>
      BillCategoryStyle.fromKey(category.name);

  Widget avatar({double size = 40}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: .25),
          color.withValues(alpha: .04),
        ],
      ),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: .35)),
    ),
    child: Icon(icon, color: color, size: size * .5),
  );

  // Variante ligne : trait gauche fin + fond teinté très léger (style facture).
  Widget rowAccent({required Widget child}) => Container(
    decoration: BoxDecoration(
      border: Border(left: BorderSide(color: color, width: 3)),
      color: color.withValues(alpha: .06),
      borderRadius: const BorderRadius.only(
        topRight: Radius.circular(12),
        bottomRight: Radius.circular(12),
      ),
    ),
    child: child,
  );

  static const _byKey = <String, BillCategoryStyle>{
    'electricite': BillCategoryStyle(
      'Électricité',
      Icons.bolt_rounded,
      Color(0xFFFBBF24),
    ),
    'gaz': BillCategoryStyle(
      'Gaz',
      Icons.local_fire_department_rounded,
      Color(0xFFFB923C),
    ),
    'energie_duale': BillCategoryStyle(
      'Énergie',
      Icons.energy_savings_leaf_rounded,
      Color(0xFF4ADE80),
    ),
    'telecom_mobile': BillCategoryStyle(
      'Mobile',
      Icons.smartphone_rounded,
      Color(0xFF60A5FA),
    ),
    'telecom_internet': BillCategoryStyle(
      'Internet',
      Icons.wifi_rounded,
      Color(0xFF38BDF8),
    ),
    'assurance_auto': BillCategoryStyle(
      'Assurance auto',
      Icons.directions_car_rounded,
      Color(0xFFA78BFA),
    ),
    'assurance_habitation': BillCategoryStyle(
      'Assurance habitation',
      Icons.home_rounded,
      Color(0xFF34D399),
    ),
    'assurance_sante': BillCategoryStyle(
      'Mutuelle',
      Icons.favorite_rounded,
      Color(0xFFEC4899),
    ),
    'banque': BillCategoryStyle(
      'Banque',
      Icons.account_balance_rounded,
      Color(0xFFF472B6),
    ),
    'eau': BillCategoryStyle(
      'Eau',
      Icons.water_drop_rounded,
      Color(0xFF22D3EE),
    ),
    'autre': BillCategoryStyle(
      'Autre',
      Icons.receipt_long_rounded,
      Color(0xFF94A3B8),
    ),
  };

  static List<MapEntry<BillCategory, BillCategoryStyle>> get all =>
      BillCategory.values
          .map((c) => MapEntry(c, BillCategoryStyle.of(c)))
          .toList();
}
