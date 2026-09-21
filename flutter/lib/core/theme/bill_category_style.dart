import 'package:flutter/material.dart';

import 'package:fakt/features/extraction/domain/bill.dart';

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
      const BillCategoryStyle('Autre', Icons.receipt_long, Color(0xFF8C8172));

  factory BillCategoryStyle.of(BillCategory category) =>
      BillCategoryStyle.fromKey(category.name);

  Widget avatar({double size = 40}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.withValues(alpha: .25), color.withValues(alpha: .04)],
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

  // Palette blanc/vert uniquement — nuances de vert pour différencier les catégories
  // sans introduire de couleurs étrangères au thème.
  static const _byKey = <String, BillCategoryStyle>{
    'electricite': BillCategoryStyle(
      'Électricité',
      Icons.bolt_rounded,
      Color(0xFF10B981), // emerald
    ),
    'gaz': BillCategoryStyle(
      'Gaz',
      Icons.local_fire_department_rounded,
      Color(0xFF059669), // emeraldDeep
    ),
    'energie_duale': BillCategoryStyle(
      'Énergie',
      Icons.energy_savings_leaf_rounded,
      Color(0xFF34D399), // emerald light
    ),
    'telecom_mobile': BillCategoryStyle(
      'Mobile',
      Icons.smartphone_rounded,
      Color(0xFF6EE7B7), // emeraldMuted
    ),
    'telecom_internet': BillCategoryStyle(
      'Internet',
      Icons.wifi_rounded,
      Color(0xFFA7F3D0), // emerald-200
    ),
    'assurance_auto': BillCategoryStyle(
      'Assurance auto',
      Icons.directions_car_rounded,
      Color(0xFF047857), // emerald-700
    ),
    'assurance_habitation': BillCategoryStyle(
      'Assurance habitation',
      Icons.home_rounded,
      Color(0xFF10B981), // emerald
    ),
    'assurance_sante': BillCategoryStyle(
      'Mutuelle',
      Icons.favorite_rounded,
      Color(0xFF059669), // emeraldDeep
    ),
    'banque': BillCategoryStyle(
      'Banque',
      Icons.account_balance_rounded,
      Color(0xFF34D399), // emerald light
    ),
    'eau': BillCategoryStyle(
      'Eau',
      Icons.water_drop_rounded,
      Color(0xFF6EE7B7), // emeraldMuted
    ),
    'autre': BillCategoryStyle(
      'Autre',
      Icons.receipt_long_rounded,
      Color(0xFF9CA3AF), // gris neutre (pas de couleur)
    ),
  };

  static List<MapEntry<BillCategory, BillCategoryStyle>> get all => BillCategory
      .values
      .map((c) => MapEntry(c, BillCategoryStyle.of(c)))
      .toList();
}
