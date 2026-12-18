import 'dart:convert';
import 'dart:typed_data';

import 'package:fakt/services/bill_service.dart';
import 'package:fakt/services/pdf_import.dart';
import 'package:fakt/services/scan_service.dart' show pdfSourceHash;
import 'package:flutter_test/flutter_test.dart';

// Marqueurs JPEG et identifiant de page fictif, sans moteur PDF natif.
Uint8List _page(int number) => Uint8List.fromList([0xff, 0xd8, 0xff, number, 0xff, 0xd9]);

void main() {
  test('deux choix de pages du même PDF ne partagent pas une ancienne analyse', () {
    final data = Uint8List.fromList([1, 2, 3]);
    final key = pdfSourceHash((data, null, [1, 3, 10]));
    expect(key, pdfSourceHash((data, null, [10, 3, 1])));
    expect(key, isNot(pdfSourceHash((data, null, [1, 3, 9]))));
    expect(key, isNot(pdfSourceHash((data, null, null))));
    expect(key, isNot(pdfSourceHash((data, null, [1]))));
    expect(
      pdfSourceHash((data, null, [2, 3, 4])),
      pdfSourceHash((data, (first: 2, last: 4), null)),
    );
  });

  test('une facture de cinq pages conserve les cinq images dans l’ordre', () async {
    final result = await renderPdfPages(
      pagesCount: 5,
      render: (number, _) async => _page(number),
    );
    expect(result.preview, _page(1));
    expect(result.extraction, {
      'pageCount': 5,
      'partial': false,
      'extraPages': [for (int i = 2; i <= 5; i++) base64Encode(_page(i))],
    });
    expect(result.warning, isNull);
    expect(() => ensureCompletePdf(result), returnsNormally);
  });

  test('seules les pages choisies sont rendues, dans l’ordre du PDF', () async {
    final rendered = <int>[];
    final result = await renderPdfPages(
      pagesCount: 100,
      firstPage: 12,
      lastPage: 30,
      selectedPages: const [30, 13, 12, 14, 15, 16],
      render: (number, _) async {
        rendered.add(number);
        return _page(number);
      },
    );
    expect(rendered, [12, 13, 14, 15, 16, 30]);
    expect(result.extraction['pageCount'], 6);
    expect(result.extraction['partial'], isFalse);
    expect(result.warning, isNull);
  });

  test('au-delà de six pages, exige un choix avant le premier rendu', () async {
    for (final (first, last) in [(1, 100), (3, 9)]) {
      await expectLater(
        renderPdfPages(
          pagesCount: 100,
          firstPage: first,
          lastPage: last,
          render: (_, _) async => fail('Aucun rendu attendu'),
        ),
        throwsA(isA<UserFacingError>().having(
          (e) => e.message, 'message', contains('Choisir les pages'),
        )),
      );
    }
  });

  test('rejette toute sélection vide, trop longue, répétée ou hors plage', () async {
    for (final pages in <List<int>>[[], [2, 3, 4, 5, 6, 7, 8], [2, 2], [1], [3, 9]]) {
      await expectLater(
        renderPdfPages(
          pagesCount: 10,
          firstPage: 2,
          lastPage: 8,
          selectedPages: pages,
          render: (_, _) async => fail('Aucun rendu attendu'),
        ),
        throwsA(isA<UserFacingError>()),
      );
    }
  });

  test('seul l’échec d’une page demandée rend la sélection partielle', () async {
    final result = await renderPdfPages(
      pagesCount: 80,
      selectedPages: const [71, 2, 11],
      render: (number, _) async => number == 11 ? null : _page(number),
    );
    expect(result.preview, _page(2));
    expect(result.extraction, {
      'pageCount': 3,
      'partial': true,
      'extraPages': [base64Encode(_page(71))],
    });
    expect(result.warning, contains('2/3'));
    expect(result.warning, contains('2, 71'));
  });

  test('une plage d’une page ne répète pas la page de fin', () async {
    final result = await renderPdfPages(
      pagesCount: 9,
      firstPage: 5,
      lastPage: 5,
      render: (number, _) async => _page(number),
    );
    expect(result.preview, _page(5));
    expect(result.extraction, {'pageCount': 1, 'partial': false});
    expect(result.warning, isNull);
  });

  test('bornes invalides refusées avant le rendu', () async {
    for (final (first, last) in [(0, 3), (3, 1), (1, 4)]) {
      await expectLater(
        renderPdfPages(
          pagesCount: 3,
          firstPage: first,
          lastPage: last,
          render: (_, _) async => fail('Aucun rendu attendu'),
        ),
        throwsA(isA<UserFacingError>()),
      );
    }
  });

  test('les autres pages restent exploitables si une page échoue ou dépasse le budget', () async {
    final result = await renderPdfPages(
      pagesCount: 5,
      render: (number, budget) async {
        if (number == 1) throw Exception('Rendu en échec');
        if (number == 3) {
          expect(budget, (4 * 1024 * 1024) ~/ 3);
          return Uint8List(budget + 1)
            ..[0] = 0xff
            ..[1] = 0xd8
            ..[2] = 0xff
            ..[budget - 1] = 0xff
            ..[budget] = 0xd9;
        }
        if (number == 4) return Uint8List(20);
        return _page(number);
      },
    );
    expect(result.preview, _page(2));
    expect(result.extraction['extraPages'], [base64Encode(_page(5))]);
    expect(result.warning, contains('2/5'));
    expect(() => ensureCompletePdf(result), throwsA(isA<UserFacingError>()
        .having((e) => e.message, 'message', contains('Aucun envoi effectué'))));
  });

  test('ne lance pas l’analyse sans une seule image valide', () async {
    await expectLater(
      renderPdfPages(pagesCount: 4, render: (_, _) async => null),
      throwsA(isA<UserFacingError>().having((e) => e.kind, 'kind', ProblemKind.unreadable)),
    );
  });
}
