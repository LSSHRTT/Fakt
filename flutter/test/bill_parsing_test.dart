// Tests de parsing du modèle Bill (contrat JSON v1.0, docs/01).
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart' hide ComparisonResult;
import 'package:fakt/features/extraction/domain/bill.dart';

void main() {
  group('Bill.fromJson', () {
    test('parse une facture énergie complète', () {
      final json = {
        'schema_version': '1.0',
        'document_type': 'facture',
        'category': 'electricite',
        'provider': {'name': 'EDF', 'raw_name': 'EDF'},
        'customer': {
          'name': 'M. Martin',
          'postal_code': '75011',
          'contract_number': 'C123',
        },
        'billing': {
          'currency': 'EUR',
          'total_amount_incl_tax': 128.47,
          'total_amount_excl_tax': 107.06,
          'vat_amount': 21.41,
          'issue_date': null,
          'due_date': '2026-03-15',
          'period_start': '2026-01-01',
          'period_end': '2026-02-28',
        },
        'contract': {
          'plan_name': 'Tarif Bleu',
          'subscription_monthly': null,
          'engagement_end_date': null,
          'option_type': 'heures_creuses',
        },
        'consumption': {
          'energy_kwh': 542,
          'data_go': null,
          'unit_price_kwh': null,
        },
        'line_items': [
          {'label': 'Abonnement', 'amount': 12.5},
          {'label': 'Consommation', 'amount': 94.56},
        ],
        'confidence': {
          'overall': 0.92,
          'total_amount': 0.97,
          'provider': 0.99,
          'period': 0.95,
        },
        'extraction_notes': null,
      };

      final bill = Bill.fromJson(json);

      expect(bill.category, BillCategory.electricite);
      expect(bill.provider?.name, 'EDF');
      expect(bill.customer?.postalCode, '75011');
      expect(bill.billing.totalAmountInclTax, 128.47);
      expect(bill.billing.dueDate, DateTime(2026, 3, 15));
      expect(bill.contract?.optionType, 'heures_creuses');
      expect(bill.consumption?.energyKwh, 542);
      expect(bill.lineItems.length, 2);
      expect(bill.confidence.totalAmount, 0.97);
    });

    test('gère les champs null et line_items absents', () {
      final json = {
        'schema_version': '1.0',
        'category': 'autre',
        'billing': {'total_amount_incl_tax': null},
        'confidence': {'overall': 0.5, 'total_amount': 0.4},
      };

      final bill = Bill.fromJson(json);

      expect(bill.category, BillCategory.autre);
      expect(bill.provider, isNull);
      expect(bill.billing.totalAmountInclTax, isNull);
      expect(bill.lineItems, isEmpty);
      expect(bill.billing.currency, 'EUR'); // valeur par défaut
    });

    test(
      'faible confiance correctement lue (déclenche needs_review côté UI)',
      () {
        final bill = Bill.fromJson({
          'schema_version': '1.0',
          'category': 'telecom_mobile',
          'billing': {
            'total_amount_incl_tax': 24.99,
            'subscription_monthly': 24.99,
          },
          'confidence': {'overall': 0.45, 'total_amount': 0.5},
        });
        expect(bill.confidence.totalAmount, lessThan(0.6));
      },
    );
  });

  group('ComparisonResult.fromJson', () {
    test('parse une comparaison disponible', () {
      final r = ComparisonResult.fromJson({
        'comparison_available': true,
        'annual_cost_user': 360,
        'market_avg_annual': 240,
        'savings_vs_avg': 120,
        'savings_vs_best': 180,
        'is_well_positioned': false,
        'basis': 'Estimation sur 12 mois à consommation constante',
      });
      expect(r.comparisonAvailable, isTrue);
      expect(r.savingsVsAvg, 120);
      expect(r.isWellPositioned, isFalse);
    });

    test('parse une comparaison indisponible', () {
      final r = ComparisonResult.fromJson({'comparison_available': false});
      expect(r.comparisonAvailable, isFalse);
      expect(r.savingsVsAvg, isNull);
    });
  });
}
