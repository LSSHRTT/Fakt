// Tests de la logique pure des templates de lettres.
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/actions/data/letter_templates.dart';
import 'package:fakt/features/extraction/domain/bill.dart';

void main() {
  group('LetterTemplates.kindFor', () {
    test('mappe chaque catégorie au bon cadre légal', () {
      expect(
        LetterTemplates.kindFor(BillCategory.electricite),
        LetterKind.energie,
      );
      expect(LetterTemplates.kindFor(BillCategory.gaz), LetterKind.energie);
      expect(
        LetterTemplates.kindFor(BillCategory.assurance_auto),
        LetterKind.assuranceHamon,
      );
      expect(
        LetterTemplates.kindFor(BillCategory.assurance_habitation),
        LetterKind.assuranceHamon,
      );
      expect(
        LetterTemplates.kindFor(BillCategory.assurance_sante),
        LetterKind.mutuelleInfraAnnuelle,
      );
      expect(
        LetterTemplates.kindFor(BillCategory.telecom_mobile),
        LetterKind.telecomChatel,
      );
      expect(
        LetterTemplates.kindFor(BillCategory.telecom_internet),
        LetterKind.telecomChatel,
      );
      // Catégories sans cadre légal dédié -> lettre générique (pas de loi inapplicable).
      expect(LetterTemplates.kindFor(BillCategory.eau), LetterKind.generique);
      expect(
        LetterTemplates.kindFor(BillCategory.banque),
        LetterKind.generique,
      );
      expect(LetterTemplates.kindFor(BillCategory.autre), LetterKind.generique);
    });

    test('couvre toutes les catégories sans exception', () {
      for (final c in BillCategory.values) {
        expect(() => LetterTemplates.kindFor(c), returnsNormally);
      }
    });
  });

  group('LetterTemplates.noticeDays', () {
    test('préavis conformes au cadre légal', () {
      expect(LetterTemplates.noticeDays(LetterKind.energie), 0);
      expect(LetterTemplates.noticeDays(LetterKind.assuranceHamon), 30);
      expect(LetterTemplates.noticeDays(LetterKind.mutuelleInfraAnnuelle), 30);
      expect(LetterTemplates.noticeDays(LetterKind.telecomChatel), 10);
      expect(LetterTemplates.noticeDays(LetterKind.generique), 30);
    });

    test('couvre tous les cadres sans exception', () {
      for (final k in LetterKind.values) {
        expect(() => LetterTemplates.noticeDays(k), returnsNormally);
        expect(() => LetterTemplates.title(k), returnsNormally);
        expect(() => LetterTemplates.body(k), returnsNormally);
      }
    });
  });

  group('LetterTemplates.render', () {
    test('substitue les variables présentes', () {
      final out = LetterTemplates.render('Bonjour {{customer_name}}', {
        'customer_name': 'Dupont',
      });
      expect(out, 'Bonjour Dupont');
    });

    test('remplace une variable vide par un champ à compléter', () {
      final out = LetterTemplates.render('N° {{contract_number}}', {
        'contract_number': '',
      });
      expect(out, contains('________'));
    });

    test('le corps énergie cite bien le fondement légal', () {
      final body = LetterTemplates.body(LetterKind.energie);
      expect(body, contains('L.224-15'));
    });

    test('le corps Hamon cite la loi 2014-344', () {
      final body = LetterTemplates.body(LetterKind.assuranceHamon);
      expect(body, contains('2014-344'));
    });

    test('la lettre générique n\'invoque aucune loi inapplicable', () {
      final body = LetterTemplates.body(LetterKind.generique);
      expect(body, contains('résilier le contrat'));
      expect(body, isNot(contains('L.224-15'))); // pas le cadre énergie
      expect(body, isNot(contains('Hamon'))); // pas le cadre assurance
      expect(body, isNot(contains('10 jours'))); // pas le préavis télécom
    });
  });
}
