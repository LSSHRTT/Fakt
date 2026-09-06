// Messages de partage (Dart PUR, testable) — croissance virale.
// L'envoi (share_plus) est déclenché par l'UI ; ici on ne fait que composer
// le texte, honnête et sans promesse exagérée.

import 'package:fakt/core/format/money.dart';

/// Message partagé quand l'utilisateur diffuse ses économies.
/// - avec économies : met en avant le montant réel trouvé ;
/// - sans économie encore : invite simplement à essayer.
/// Un code de parrainage éventuel est inclus pour amorcer la boucle virale.
String savingsShareMessage(int annualSavings, {String? referralCode}) {
  final base = annualSavings > 0
      ? 'J\'ai trouvé jusqu\'à ${euros(annualSavings)}/an d\'économies sur mes '
            'factures avec MyFakt 💸 Scanne les tiennes, tu paies peut-être trop cher.'
      : 'MyFakt scanne tes factures et te dit où tu paies trop cher. '
            'Essaie, c\'est gratuit 💸';

  final ref = (referralCode != null && referralCode.isNotEmpty)
      ? '\n\nMon code parrainage : $referralCode (30 jours de Premium offerts pour toi).'
      : '';

  return '$base$ref\n\nhttps://myfakt.fr';
}
