import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:pdfx/pdfx.dart';

import 'bill_service.dart' show ProblemKind, UserFacingError;

/// Une facture, y compris si elle occupe plusieurs pages du fichier.
/// Seul l’aperçu passe par Storage. Les autres pages accompagnent la requête.
class PdfImport {
  const PdfImport({required this.preview, required this.extraction, this.warning});

  final Uint8List preview;
  final Map<String, dynamic> extraction;
  final String? warning;
}

void ensureCompletePdf(PdfImport pdf) {
  if (pdf.extraction['partial'] == true) {
    throw UserFacingError(
      '${pdf.warning ?? 'Rendu incomplet.'} Aucun envoi effectué. '
      'Touche « Choisir les pages » et vérifie que le récapitulatif et les détails sont lisibles.',
      kind: ProblemKind.unreadable,
    );
  }
}

Future<int> pdfPageCount(Uint8List data) =>
    _withPdf(data, (doc) => doc.pagesCount);

/// Numéros de pages à partir de 1, bornes incluses. Une plage ne doit jamais
/// inclure de page de la facture suivante, même si la lecture échoue.
Future<PdfImport> readPdf(
  Uint8List data, {
  int? firstPage,
  int? lastPage,
  List<int>? selectedPages,
}) =>
    _withPdf(data, (doc) => renderPdfPages(
          pagesCount: doc.pagesCount,
          firstPage: firstPage,
          lastPage: lastPage,
          selectedPages: selectedPages,
          render: (number, budget) => _renderPage(doc, number, budget),
        ));

Future<T> _withPdf<T>(Uint8List data, FutureOr<T> Function(PdfDocument) read) async {
  try {
    final doc = await PdfDocument.openData(data);
    try {
      if (doc.pagesCount < 1) {
        throw const UserFacingError('Ce PDF ne contient aucune page.', kind: ProblemKind.unreadable);
      }
      return await read(doc);
    } finally {
      await doc.close();
    }
  } on UserFacingError {
    rethrow;
  } catch (_) {
    throw const UserFacingError(
      'Impossible d’ouvrir ce PDF. Vérifie qu’il se lit sans mot de passe ou importe une capture d’écran.',
      kind: ProblemKind.unreadable,
    );
  }
}

Future<Uint8List?> _renderPage(PdfDocument doc, int number, int budget) async {
  final page = await doc.getPage(number);
  try {
    final side = math.max(page.width, page.height);
    if (!side.isFinite || side <= 0) return null;
    // Deuxième rendu plus léger si le scan est très chargé.
    for (final (pixels, quality) in const [(2000, 90), (1400, 72)]) {
      final scale = pixels / side;
      final image = await page.render(
        width: page.width * scale,
        height: page.height * scale,
        format: PdfPageImageFormat.jpeg,
        quality: quality,
        backgroundColor: '#FFFFFF',
      );
      if (image != null && image.bytes.length <= budget) return image.bytes;
    }
    return null;
  } finally {
    // Android exige que la page précédente soit fermée avant la suivante.
    await page.close();
  }
}

/// Les limites correspondent à celles d’extract-bill, avant encodage base64.
/// Un seul rendu natif en mémoire à la fois, même dans une sélection multiple.
@visibleForTesting
Future<PdfImport> renderPdfPages({
  required int pagesCount,
  required Future<Uint8List?> Function(int number, int budget) render,
  int? firstPage,
  int? lastPage,
  List<int>? selectedPages,
}) async {
  const maxPages = 6;
  const maxExtraBytes = 4 * 1024 * 1024;
  final first = firstPage ?? 1;
  final last = lastPage ?? pagesCount;
  if (first < 1 || first > last || last > pagesCount) {
    throw const UserFacingError('Vérifie les pages choisies pour cette facture.');
  }
  // Ne jamais tronquer un PDF ou choisir des pages à la place du titulaire.
  final count = selectedPages?.length ?? (last - first + 1);
  if (count < 1 || count > maxPages) {
    throw const UserFacingError(
      'Touche « Choisir les pages » et sélectionne 1 à 6 pages de cette facture.',
    );
  }
  final List<int> candidates;
  if (selectedPages == null) {
    candidates = List.generate(count, (i) => first + i);
  } else {
    if (selectedPages.toSet().length != count ||
        selectedPages.any((page) => page < first || page > last)) {
      throw const UserFacingError('Choisis des pages distinctes dans la plage de cette facture.');
    }
    candidates = List.of(selectedPages)..sort();
  }
  Uint8List? preview;
  final extraPages = <String>[];
  final kept = <int>[];
  int remaining = maxExtraBytes;
  for (final (i, number) in candidates.indexed) {
    final budget = preview == null ? 10 * 1024 * 1024 : remaining ~/ (candidates.length - i);
    final Uint8List? bytes;
    try {
      bytes = await render(number, budget);
    } on Exception {
      // Une page endommagée ne rend pas les suivantes illisibles.
      continue;
    }
    if (bytes == null || bytes.length < 5 || bytes.length > budget ||
        bytes[0] != 0xff || bytes[1] != 0xd8 || bytes[2] != 0xff ||
        bytes[bytes.length - 2] != 0xff || bytes.last != 0xd9) {
      continue;
    }
    kept.add(number);
    if (preview == null) {
      preview = bytes;
    } else {
      extraPages.add(base64Encode(bytes));
      remaining -= bytes.length;
    }
  }
  if (preview == null) {
    throw const UserFacingError(
      'Aucune page exploitable. Essaie une capture d’écran du récapitulatif de la facture.',
      kind: ProblemKind.unreadable,
    );
  }
  final partial = kept.length != count;
  return PdfImport(
    preview: preview,
    extraction: {
      'pageCount': count,
      'partial': partial,
      if (extraPages.isNotEmpty) 'extraPages': extraPages,
    },
    warning: partial
        ? 'Lecture partielle (${kept.length}/$count, p. ${kept.join(', ')}). '
            'Vérifie le montant et la période.'
        : null,
  );
}
