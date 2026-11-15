import 'package:flutter/material.dart';

import 'package:fakt/features/extraction/domain/bill.dart';

/// Identité visuelle d'une catégorie (icône + couleur + libellé).
///
/// v4 « Grand livre » : la palette reste **strictement verte** (le rouge et le
/// bronze sont réservés aux hausses et à Premium), mais chaque catégorie reçoit
/// désormais une nuance réellement distincte — assez pour se repérer dans une
/// liste, assez sobre pour ne pas concurrencer le chiffre.
class BillCategoryStyle {
  final String label;
  final IconData icon;
  final Color color;
  const BillCategoryStyle(this.label, this.icon, this.color);

  factory BillCategoryStyle.fromKey(String? key) =>
      _byKey[key] ??
      const BillCategoryStyle('Autre', Icons.receipt_long, Color(0xFF5B6A64));

  factory BillCategoryStyle.of(BillCategory category) =>
      BillCategoryStyle.fromKey(category.name);

  /// Tuile d'icône : fond teinté + hairline, rayon aligné sur le kit.
  Widget avatar({double size = 40}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(size * .3),
      border: Border.all(color: color.withValues(alpha: .30)),
    ),
    child: Icon(icon, color: color, size: size * .48),
  );

  /// Variante ligne : filet gauche de 3 px sur fond à peine teinté.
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

  // Spectre vert : forêt → émeraude → menthe → sauge. Aucune teinte hors
  // périmètre. Les valeurs sont choisies pour rester lisibles sur papier clair
  // comme sur encre sombre (l'icône est toujours accompagnée de son libellé).
  static const _byKey = <String, BillCategoryStyle>{
    'electricite': BillCategoryStyle(
      'Électricité',
      Icons.bolt_rounded,
      Color(0xFF0B7A56),
    ),
    'gaz': BillCategoryStyle(
      'Gaz',
      Icons.local_fire_department_rounded,
      Color(0xFF0F6B4F),
    ),
    'energie_duale': BillCategoryStyle(
      'Énergie',
      Icons.energy_savings_leaf_rounded,
      Color(0xFF128062),
    ),
    'telecom_mobile': BillCategoryStyle(
      'Mobile',
      Icons.smartphone_rounded,
      Color(0xFF157F6E),
    ),
    'telecom_internet': BillCategoryStyle(
      'Internet',
      Icons.wifi_rounded,
      Color(0xFF0E7566),
    ),
    'assurance_auto': BillCategoryStyle(
      'Assurance auto',
      Icons.directions_car_rounded,
      Color(0xFF3F6B4B),
    ),
    'assurance_habitation': BillCategoryStyle(
      'Assurance habitation',
      Icons.home_rounded,
      Color(0xFF2E6B5B),
    ),
    'assurance_sante': BillCategoryStyle(
      'Mutuelle',
      Icons.favorite_rounded,
      Color(0xFF4C7A52),
    ),
    'banque': BillCategoryStyle(
      'Banque',
      Icons.account_balance_rounded,
      Color(0xFF1C6B78),
    ),
    'eau': BillCategoryStyle(
      'Eau',
      Icons.water_drop_rounded,
      Color(0xFF256B7A),
    ),
    'autre': BillCategoryStyle(
      'Autre',
      Icons.receipt_long_rounded,
      Color(0xFF5B6A64),
    ),
  };

  static List<MapEntry<BillCategory, BillCategoryStyle>> get all => BillCategory
      .values
      .map((c) => MapEntry(c, BillCategoryStyle.of(c)))
      .toList();
}
