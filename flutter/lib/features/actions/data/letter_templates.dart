import 'package:fakt/features/extraction/domain/bill.dart';
import 'package:fakt/features/extraction/domain/bill.dart';

/// Type de lettre selon le cadre légal (docs/05_lettres_resiliation.md).
/// `generique` = catégories sans cadre légal de résiliation dédié (eau, banque,
/// autre) : on n'invoque AUCUNE loi qui ne s'appliquerait pas, on s'en remet au
/// préavis contractuel.
enum LetterKind {
  energie,
  assuranceHamon,
  mutuelleInfraAnnuelle,
  telecomChatel,
  generique,
}

/// Représentation structurée d'une lettre : permet une mise en page PDF
/// professionnelle (blocs expéditeur/destinataire, objet, corps, signature)
/// plutôt qu'un unique bloc de texte. `body()` reste la source de vérité testée.
class LetterSpec {
  final String subject; // sans le préfixe « Objet : »
  final String referenceLabel; // ex. « Référence client »
  final bool registeredMail; // mention LRAR recommandée
  final List<String> paragraphs; // corps (variables {{...}} incluses)
  final String closing; // formule de politesse
  const LetterSpec({
    required this.subject,
    required this.referenceLabel,
    required this.registeredMail,
    required this.paragraphs,
    this.closing =
        'Je vous prie d\'agréer, Madame, Monsieur, mes salutations distinguées.',
  });
}

class LetterTemplates {
  /// Choisit le bon cadre légal à partir de la catégorie de la facture.
  static LetterKind kindFor(BillCategory category) {
    switch (category) {
      case BillCategory.electricite:
      case BillCategory.gaz:
      case BillCategory.energie_duale:
        return LetterKind.energie;
      case BillCategory.assurance_auto:
      case BillCategory.assurance_habitation:
        return LetterKind.assuranceHamon;
      case BillCategory.assurance_sante:
        return LetterKind.mutuelleInfraAnnuelle;
      case BillCategory.telecom_mobile:
      case BillCategory.telecom_internet:
        return LetterKind.telecomChatel;
      // Pas de cadre légal de résiliation dédié -> lettre générique neutre.
      case BillCategory.eau:
      case BillCategory.banque:
      case BillCategory.autre:
        return LetterKind.generique;
    }
  }

  /// Préavis (en jours) appliqué pour calculer la date de prise d'effet.
  static int noticeDays(LetterKind kind) {
    switch (kind) {
      case LetterKind.energie:
        return 0;
      case LetterKind.assuranceHamon:
      case LetterKind.mutuelleInfraAnnuelle:
        return 30;
      case LetterKind.telecomChatel:
        return 10;
      case LetterKind.generique:
        return 30; // préavis inconnu -> buffer prudent, on s'en remet au contrat
    }
  }

  static String title(LetterKind kind) {
    switch (kind) {
      case LetterKind.energie:
        return 'Résiliation contrat énergie';
      case LetterKind.assuranceHamon:
        return 'Résiliation assurance (Loi Hamon)';
      case LetterKind.mutuelleInfraAnnuelle:
        return 'Résiliation mutuelle (infra-annuelle)';
      case LetterKind.telecomChatel:
        return 'Résiliation abonnement télécom';
      case LetterKind.generique:
        return 'Résiliation de contrat';
    }
  }

  /// Contenu structuré de la lettre (objet, référence, corps, signature).
  /// Source de vérité unique : `body()` et le PDF en dérivent tous les deux.
  static LetterSpec spec(LetterKind kind) {
    switch (kind) {
      case LetterKind.energie:
        return const LetterSpec(
          subject: 'Résiliation de mon contrat de fourniture d\'énergie',
          referenceLabel: 'Référence client',
          registeredMail: false,
          paragraphs: [
            'Par la présente, je vous informe de ma décision de résilier mon contrat de fourniture d\'énergie ({{plan_name}}) référencé ci-dessus.',
            'S\'agissant d\'un contrat résidentiel sans engagement, cette résiliation intervient sans frais ni préavis, conformément à l\'article L.224-15 du Code de la consommation. Je vous demande de la prendre en compte à la date du {{effective_date}}.',
            'Je vous remercie de me transmettre une facture de clôture ainsi que, le cas échéant, le remboursement du trop-perçu.',
          ],
        );
      case LetterKind.assuranceHamon:
        return const LetterSpec(
          subject: 'Résiliation de mon contrat d\'assurance (Loi Hamon)',
          referenceLabel: 'Numéro de contrat',
          registeredMail: true,
          paragraphs: [
            'Mon contrat d\'assurance {{plan_name}} étant souscrit depuis plus d\'un an, je souhaite y mettre fin en application de la loi n° 2014-344 du 17 mars 2014 (loi Hamon), qui autorise la résiliation à tout moment, sans frais ni pénalité.',
            'La résiliation prendra effet un mois après réception de la présente, soit le {{effective_date}}. Je vous remercie de me confirmer la date de prise d\'effet et de me rembourser la fraction de cotisation non courue.',
          ],
        );
      case LetterKind.mutuelleInfraAnnuelle:
        return const LetterSpec(
          subject: 'Résiliation de mon contrat de complémentaire santé',
          referenceLabel: 'Numéro d\'adhérent',
          registeredMail: true,
          paragraphs: [
            'Mon contrat étant souscrit depuis plus d\'un an, je vous notifie sa résiliation au titre du droit de résiliation infra-annuelle (loi n° 2019-733 du 14 juillet 2019), à tout moment, sans frais ni pénalité.',
            'La résiliation prendra effet un mois après réception, soit le {{effective_date}}. Je vous remercie de m\'en confirmer la date et de procéder au remboursement éventuel du trop-perçu.',
          ],
        );
      case LetterKind.telecomChatel:
        return const LetterSpec(
          subject: 'Résiliation de mon abonnement {{plan_name}}',
          referenceLabel: 'Numéro de ligne / client',
          registeredMail: false,
          paragraphs: [
            'Je vous demande de résilier mon abonnement référencé ci-dessus. La résiliation prendra effet à l\'issue du préavis légal de 10 jours à compter de la réception de ce courrier, soit le {{effective_date}}.',
            'Le cas échéant, je vous remercie de m\'indiquer le montant des frais de résiliation anticipée restant éventuellement dus.',
          ],
        );
      case LetterKind.generique:
        return const LetterSpec(
          subject: 'Résiliation de mon contrat {{plan_name}}',
          referenceLabel: 'Référence / numéro de contrat',
          registeredMail: true,
          paragraphs: [
            'Par la présente, je vous demande de résilier le contrat référencé ci-dessus. Je souhaite que la résiliation prenne effet le {{effective_date}}, dans le respect du préavis éventuellement prévu par mes conditions contractuelles.',
            'Je vous remercie de me confirmer la date de prise d\'effet et, le cas échéant, de me rembourser les sommes correspondant à la période non courue.',
          ],
        );
    }
  }

  /// Corps de la lettre en texte brut (variables `{{...}}` à substituer).
  /// Composé à partir de `spec()` — source de vérité unique. Conservé pour
  /// compatibilité (aperçu texte, tests) ; le PDF utilise `spec()` directement.
  static String body(LetterKind kind) {
    final s = spec(kind);
    final ref =
        '$_header\n\nObjet : ${s.subject}\n${s.referenceLabel} : {{contract_number}}'
        '${s.registeredMail ? '\nLettre recommandée avec accusé de réception' : ''}';
    final corps = s.paragraphs.join('\n\n');
    return '$ref\n\nMadame, Monsieur,\n\n$corps\n\n${s.closing}\n\n{{customer_name}}';
  }

  static const _header = '''{{customer_name}}
{{customer_address}}
{{postal_code}} {{city}}

{{provider_name}}
{{provider_address}}

À {{city}}, le {{today}}''';

  /// Substitution simple et sûre ; champ vide -> souligné à compléter.
  static String render(String template, Map<String, String> vars) {
    var t = template;
    vars.forEach(
      (k, v) => t = t.replaceAll('{{$k}}', v.trim().isEmpty ? '________' : v),
    );
    return t;
  }
}
