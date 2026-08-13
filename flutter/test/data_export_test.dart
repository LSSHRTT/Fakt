// Tests de la logique pure d'export RGPD (portabilité).
// Exécuter : flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/account/domain/data_export.dart';

void main() {
  test('buildDataExport : structure versionnée + comptes corrects', () {
    final e = buildDataExport(
      userEmail: 'u@example.com',
      generatedAt: '2026-06-25T10:00:00Z',
      profile: {'postal_code': '49000'},
      bills: [
        {'id': 'b1'},
        {'id': 'b2'},
      ],
      documents: [
        {'id': 'd1'},
      ],
    );

    expect(e['schema_version'], dataExportSchemaVersion);
    expect(e['app'], 'MyFakt');
    expect(e['generated_at'], '2026-06-25T10:00:00Z');
    expect((e['account'] as Map)['email'], 'u@example.com');
    expect((e['profile'] as Map)['postal_code'], '49000');
    expect((e['counts'] as Map)['bills'], 2);
    expect((e['counts'] as Map)['documents'], 1);
    expect((e['counts'] as Map)['savings_actions'], 0);
    expect((e['bills'] as List).length, 2);
  });

  test('buildDataExport : valeurs par défaut (listes vides, profil null)', () {
    final e = buildDataExport(generatedAt: '2026-06-25T10:00:00Z');

    expect(e['profile'], isNull);
    expect((e['account'] as Map)['email'], isNull);
    expect((e['counts'] as Map)['bills'], 0);
    expect((e['counts'] as Map)['generated_letters'], 0);
    expect(e['bills'], isEmpty);
    expect(e['documents'], isEmpty);
  });
}
