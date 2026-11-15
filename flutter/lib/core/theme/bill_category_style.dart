import 'package:flutter/material.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/features/extraction/domain/bill.dart';

/// Identité visuelle d'une catégorie (icône + couleur + libellé).
///
/// v6 « Nuit / Brume » : chaque catégorie reçoit une **teinte du spectre** —
/// menthe, teal, lime, ciel, prune, ambre, corail — et la garde partout (tuile,
/// barre, donut, pastille de facture). Une teinte = une famille de données.
///
/// `color` reste la valeur de contraste (texte, icône sur fond pâle) ; pour une
/// tuile pleine, utiliser [hueColor], qui suit la direction Nuit ou Brume.
class BillCategoryStyle {
  final String label;
  final IconData icon;

  /// Couleur de contraste (lisible sur blanc comme sur encre).
  final Color color;

  /// Index dans `FaktTheme.hues` : 0 menthe, 1 teal, 2 lime, 3 ciel,
  /// 4 prune, 5 ambre, 6 corail, -1 neutre.
  final int hue;

  const BillCategoryStyle(this.label, this.icon, this.color, {this.hue = -1});

  factory BillCategoryStyle.fromKey(String? key) =>
      _byKey[key] ??
      const BillCategoryStyle('Autre', Icons.receipt_long, Color(0xFF7F918A));

  factory BillCategoryStyle.of(BillCategory category) =>
      BillCategoryStyle.fromKey(category.name);

  /// La teinte pleine de la catégorie dans la direction courante.
  Color hueColor(FaktTheme theme) {
    final hues = theme.hues;
    if (hue < 0 || hue >= hues.length) return theme.muted;
    return hues[hue];
  }

  /// Tuile d'icône : dégradé de la teinte, icône contrastée, halo coloré.
  /// Sans `theme`, la couleur de contraste sert de teinte.
  Widget avatar({double size = 40, FaktTheme? theme}) {
    final tint = theme != null ? hueColor(theme) : color;
    final ink = tint.computeLuminance() > .55
        ? const Color(0xFF08110D)
        : Colors.white;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(tint, Colors.white, .12)!,
            Color.lerp(tint, Colors.black, .28)!,
          ],
        ),
        borderRadius: BorderRadius.circular(size * .35),
        boxShadow: [
          BoxShadow(
            color: tint.withValues(alpha: .26),
            blurRadius: size * .5,
            offset: Offset(0, size * .18),
          ),
        ],
      ),
      child: Icon(icon, color: ink, size: size * .48),
    );
  }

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

  // Spectre complet : chaque famille garde sa teinte d'un écran à l'autre.
  static const _byKey = <String, BillCategoryStyle>{
    'electricite': BillCategoryStyle(
      'Électricité',
      Icons.bolt_rounded,
      Color(0xFF0B7A56),
      hue: 0,
    ),
    'gaz': BillCategoryStyle(
      'Gaz',
      Icons.local_fire_department_rounded,
      Color(0xFFA9762A),
      hue: 5,
    ),
    'energie_duale': BillCategoryStyle(
      'Énergie',
      Icons.energy_savings_leaf_rounded,
      Color(0xFF0E8C7A),
      hue: 1,
    ),
    'telecom_mobile': BillCategoryStyle(
      'Mobile',
      Icons.smartphone_rounded,
      Color(0xFF62803A),
      hue: 2,
    ),
    'telecom_internet': BillCategoryStyle(
      'Internet',
      Icons.wifi_rounded,
      Color(0xFF2A6E9E),
      hue: 3,
    ),
    'assurance_auto': BillCategoryStyle(
      'Assurance auto',
      Icons.directions_car_rounded,
      Color(0xFF0E8C7A),
      hue: 1,
    ),
    'assurance_habitation': BillCategoryStyle(
      'Assurance habitation',
      Icons.home_rounded,
      Color(0xFF0B7A57),
      hue: 0,
    ),
    'assurance_sante': BillCategoryStyle(
      'Mutuelle',
      Icons.favorite_rounded,
      Color(0xFFB4462F),
      hue: 6,
    ),
    'banque': BillCategoryStyle(
      'Banque',
      Icons.account_balance_rounded,
      Color(0xFF6A4E9E),
      hue: 4,
    ),
    'eau': BillCategoryStyle(
      'Eau',
      Icons.water_drop_rounded,
      Color(0xFF2A6E9E),
      hue: 3,
    ),
    'autre': BillCategoryStyle(
      'Autre',
      Icons.receipt_long_rounded,
      Color(0xFF7F918A),
    ),
  };

  static List<MapEntry<BillCategory, BillCategoryStyle>> get all => BillCategory
      .values
      .map((c) => MapEntry(c, BillCategoryStyle.of(c)))
      .toList();
}
