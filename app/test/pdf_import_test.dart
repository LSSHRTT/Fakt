import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:fakt/services/bill_service.dart';
import 'package:fakt/services/pdf_import.dart';
import 'package:fakt/services/scan_service.dart' show pdfSourceHash;
import 'package:flutter_test/flutter_test.dart';

// Marqueurs JPEG et identifiant de page fictif, sans moteur PDF natif.
Uint8List _page(int number) => Uint8List.fromList([0xff, 0xd8, 0xff, number, 0xff, 0xd9]);

void main() {
  test('deux choix de pages du même PDF ne partagent pas une ancienne analyse', () {
    final data = Uint8List.fromList([1, 2, 3]);
    final key = pdfSourceHash((data, 10, [1, 3, 10]));
    expect(key, pdfSourceHash((data, 10, [10, 3, 1])));
    expect(key, isNot(pdfSourceHash((data, 10, [1, 3, 9]))));
    expect(key, isNot(pdfSourceHash((data, 10, [1]))));
  });

  test('seules les lectures de plus de deux pages changent de clé de cache', () {
    final data = Uint8List.fromList([1, 2, 3]);
    final original = sha256.convert(data).toString();
    String oldSelection(String pages) => sha256.convert(utf8.encode('$original:$pages')).toString();
    expect(pdfSourceHash((data, 2, [1, 2])), original);
    expect(pdfSourceHash((data, 3, [1, 2, 3])), isNot(original));
    expect(pdfSourceHash((data, 10, [2, 3])), oldSelection('2-3'));
    expect(pdfSourceHash((data, 10, [2, 5])), oldSelection('2,5'));
    expect(pdfSourceHash((data, 10, [2, 3, 4])), isNot(oldSelection('2-4')));
  });

  test('une facture de cinq pages conserve les cinq images dans l’ordre', () async {
    final result = await renderPdfPages(
      pagesCount: 5,
      render: (number, _) async => _page(number),
    );
    expect(result.preview, _page(1));
    expect(result.extraction, {
      'source': 'pdf',
      'pageCount': 5,
      'pageNumbers': [1, 2, 3, 4, 5],
      'partial': false,
      'extraPages': [for (int i = 2; i <= 5; i++) base64Encode(_page(i))],
    });
    expect(result.warning, isNull);
    expect(() => ensureCompletePdf(result), returnsNormally);
  });

  test('douze pages consécutives sont toutes envoyées en une analyse', () async {
    final progress = <(int, int)>[];
    final result = await renderPdfPages(
      pagesCount: 12,
      onProgress: (page, total) => progress.add((page, total)),
      render: (number, _) async => _page(number),
    );
    expect(progress, [for (int i = 1; i <= 12; i++) (i, 12)]);
    expect(result.preview, _page(1));
    expect(result.extraction['pageCount'], 12);
    expect(result.extraction['pageNumbers'], [for (int i = 1; i <= 12; i++) i]);
    expect(result.extraction['extraPages'], [for (int i = 2; i <= 12; i++) base64Encode(_page(i))]);
    expect(() => ensureCompletePdf(result), returnsNormally);
  });

  test('la partie d’un PDF groupé conserve sa numérotation d’origine', () async {
    final result = await renderPdfPages(
      pagesCount: 24,
      firstPage: 13,
      lastPage: 24,
      render: (number, _) async => _page(number),
    );
    expect(result.extraction['pageCount'], 24);
    expect(result.extraction['pageNumbers'], [for (int i = 13; i <= 24; i++) i]);
    expect(result.extraction['partial'], isFalse);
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
    expect(result.extraction['pageCount'], 100);
    expect(result.extraction['pageNumbers'], rendered);
    expect(result.extraction['partial'], isFalse);
    expect(result.warning, isNull);
  });

  test('au-delà de douze pages, exige un choix avant le premier rendu', () async {
    for (final (first, last) in [(1, 100), (3, 15)]) {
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
    for (final pages in <List<int>>[[], List.generate(13, (i) => i + 2), [2, 2], [1], [3, 20]]) {
      await expectLater(
        renderPdfPages(
          pagesCount: 20,
          firstPage: 2,
          lastPage: 19,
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
      'source': 'pdf',
      'pageCount': 80,
      'pageNumbers': [2, 71],
      'partial': true,
      'extraPages': [base64Encode(_page(71))],
    });
    expect(result.warning, contains('2/3'));
    expect(result.warning, contains('la page 11'));
    expect(() => ensureCompletePdf(result), throwsA(isA<UserFacingError>()));
  });

  test('une plage d’une page ne répète pas la page de fin', () async {
    final result = await renderPdfPages(
      pagesCount: 9,
      firstPage: 5,
      lastPage: 5,
      render: (number, _) async => _page(number),
    );
    expect(result.preview, _page(5));
    expect(result.extraction, {'source': 'pdf', 'pageCount': 9, 'pageNumbers': [5], 'partial': false});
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
          return Uint8List(4 * 1024 * 1024 + 1);
        }
        if (number == 4) return Uint8List(20);
        return _page(number);
      },
    );
    expect(result.preview, _page(2));
    expect(result.extraction['extraPages'], [base64Encode(_page(5))]);
    expect(result.warning, contains('2/5'));
    expect(result.warning, contains('PDF trop lourd'));
    expect(() => ensureCompletePdf(result), throwsA(isA<UserFacingError>()
        .having((e) => e.message, 'message', contains('Aucun envoi effectué'))));
  });

  test('une page dense peut dépasser sa part sans dépasser 4 Mio au total', () async {
    const max = 4 * 1024 * 1024;
    for (final delta in [0, 1]) {
      final result = await renderPdfPages(
        pagesCount: 3,
        render: (number, budget) async {
          if (number == 1) return _page(1);
          expect(budget, number == 2 ? max ~/ 2 : max ~/ 4);
          final size = number == 2 ? 3 * max ~/ 4 : max ~/ 4 + delta;
          return Uint8List(size)
            ..[0] = 0xff
            ..[1] = 0xd8
            ..[2] = 0xff
            ..[size - 2] = 0xff
            ..[size - 1] = 0xd9;
        },
      );
      if (delta == 0) {
        expect(() => ensureCompletePdf(result), returnsNormally);
        expect(result.pageNumbers, [1, 2, 3]);
      } else {
        expect(() => ensureCompletePdf(result), throwsA(isA<UserFacingError>()));
        expect(result.warning, contains('la page 3'));
      }
    }
  });

  test('ne lance pas l’analyse sans une seule image valide', () async {
    await expectLater(
      renderPdfPages(pagesCount: 4, render: (_, _) async => null),
      throwsA(isA<UserFacingError>().having((e) => e.kind, 'kind', ProblemKind.unreadable)),
    );
  });
}
