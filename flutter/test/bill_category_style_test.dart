import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/theme/bill_category_style.dart';
import 'package:fakt/features/extraction/domain/bill.dart';

void main() {
  test(
    'chaque catégorie de l\'enum a un style dédié (pas de repli "Autre")',
    () {
      for (final c in BillCategory.values) {
        final style = BillCategoryStyle.of(c);
        if (c == BillCategory.autre) {
          expect(style.label, 'Autre');
        } else {
          // Un vrai mapping renvoie un libellé spécifique, pas le repli.
          expect(
            style.label,
            isNot('Autre'),
            reason: 'Catégorie ${c.name} sans style',
          );
        }
      }
    },
  );

  test('clé inconnue -> repli "Autre" sûr', () {
    final style = BillCategoryStyle.fromKey('categorie_inexistante');
    expect(style.label, 'Autre');
    expect(style.icon, Icons.receipt_long);
  });

  test('all couvre toutes les catégories dans l\'ordre de l\'enum', () {
    expect(BillCategoryStyle.all.map((e) => e.key), BillCategory.values);
  });
}
