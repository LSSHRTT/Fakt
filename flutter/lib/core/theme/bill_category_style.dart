import 'package:flutter/material.dart';

import '../../features/extraction/domain/bill.dart';

/// Identité visuelle d'une catégorie : icône + couleur + libellé.
/// Palette resserrée : tons sourds institutionnels, jamais fluo, pour que
/// l'accent (économie) reste le seul signal fort.
class BillCategoryStyle {
  final String label;
  final IconData icon;
  final Color color;
  const BillCategoryStyle(this.label, this.icon, this.color);

  factory BillCategoryStyle.fromKey(String? key) =>
      _byKey[key] ??
      const BillCategoryStyle(
        'Autre',
        Icons.receipt_long_rounded,
        Color(0xFF8FA0AD),
      );

  factory BillCategoryStyle.of(BillCategory category) =>
      BillCategoryStyle.fromKey(category.name);

  Widget avatar({double size = 40}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: color.withValues(alpha: .22)),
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
      Color(0xFFF2B705),
    ),
    'gaz': BillCategoryStyle(
      'Gaz',
      Icons.local_fire_department_rounded,
      Color(0xFFE85D5D),
    ),
    'energie_duale': BillCategoryStyle(
      'Énergie',
      Icons.energy_savings_leaf_rounded,
      Color(0xFF2EC4A5),
    ),
    'telecom_mobile': BillCategoryStyle(
      'Mobile',
      Icons.smartphone_rounded,
      Color(0xFF3AA0FF),
    ),
    'telecom_internet': BillCategoryStyle(
      'Internet',
      Icons.wifi_rounded,
      Color(0xFF4A90E2),
    ),
    'assurance_auto': BillCategoryStyle(
      'Assurance auto',
      Icons.directions_car_rounded,
      Color(0xFF8B7CF7),
    ),
    'assurance_habitation': BillCategoryStyle(
      'Assurance habitation',
      Icons.home_rounded,
      Color(0xFF2EBFA5),
    ),
    'assurance_sante': BillCategoryStyle(
      'Mutuelle',
      Icons.favorite_rounded,
      Color(0xFFE07BA0),
    ),
    'banque': BillCategoryStyle(
      'Banque',
      Icons.account_balance_rounded,
      Color(0xFF7B8CFF),
    ),
    'eau': BillCategoryStyle(
      'Eau',
      Icons.water_drop_rounded,
      Color(0xFF38BDF8),
    ),
    'autre': BillCategoryStyle(
      'Autre',
      Icons.receipt_long_rounded,
      Color(0xFF8FA0AD),
    ),
  };

  static List<MapEntry<BillCategory, BillCategoryStyle>> get all => BillCategory
      .values
      .map((c) => MapEntry(c, BillCategoryStyle.of(c)))
      .toList();
}
