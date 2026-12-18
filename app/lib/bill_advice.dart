import 'models.dart';

String quantity(double n) => n.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '').replaceFirst('.', ',');

/// Texte prévisualisé et copié uniquement sur demande. Aucun identifiant personnel.
String quoteRequest(Bill b, Comparison c) {
  final insurance = b.category.startsWith('assurance_');
  final energy = const {'electricite', 'gaz', 'energie_duale'}.contains(b.category);
  final mobile = b.category == 'telecom_mobile';
  final amount = c.annualUser;
  final parts = <String>[
    'Bonjour, je souhaite réduire le coût de mon contrat (${categoryLabel(b.category).toLowerCase()}).',
    if (energy && b.kwh != null) 'Ma consommation est de ${quantity(b.kwh!)} kWh${b.periodStart != null && b.periodEnd != null && b.period != null ? ' ${b.period}' : ' sur la période facturée'}.',
    if (energy && b.powerKva != null) 'Puissance souscrite de ${quantity(b.powerKva!)} kVA.',
    if (energy && b.peakKwh != null && b.offpeakKwh != null)
      'Je consomme ${quantity(b.peakKwh!)} kWh en heures pleines et ${quantity(b.offpeakKwh!)} kWh en heures creuses sur cette période.',
    if (mobile && c.dataUnlimited) 'Je souhaite conserver les données illimitées.'
    else if (mobile && c.dataGo != null) 'Je souhaite conserver au moins ${quantity(c.dataGo!)} Go par mois.',
    if (b.category == 'assurance_sante' && c.persons != null)
      'Mon contrat couvre ${c.persons == 6 ? 'au moins 6' : c.persons} personne${c.persons == 1 ? '' : 's'}.',
    if (amount != null && amount.isFinite && amount > 0)
      'Mon objectif est de payer moins de ${euros(amount)} TTC sur 12 mois.',
    if (b.category == 'eau')
      'Pouvez-vous vérifier les index de départ et de fin, les éventuelles estimations et le montant facturé ?'
    else if (b.category == 'banque')
      'Pouvez-vous identifier mes options payantes inutilisées et chiffrer les frais annuels sans ces options ?'
    else
      'Pouvez-vous me proposer un seul tarif plus avantageux, ${insurance ? 'à garanties et franchises identiques' : 'à service équivalent'}, avec le coût TTC sur 12 mois, tous frais inclus, le prix après promotion et la durée d’engagement ?',
    'Merci de ne rien modifier sans mon accord.',
  ];
  return parts.join(' ');
}
