import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:pdfx/pdfx.dart';

import 'bill_service.dart' show ProblemKind, UserFacingError;

/// Même plafond que dans extract-bill, pour une seule facture.
const maxPdfPages = 12;

/// Poids total des pages qui accompagnent la demande, avant base64 (plafond d’extract-bill).
const maxExtraBytes = 4 * 1024 * 1024;

/// Une facture, y compris si elle occupe plusieurs pages du fichier.
/// Seul l’aperçu passe par Storage. Les autres pages accompagnent la requête.
class PdfImport {
  const PdfImport({
    required this.preview,
    required this.pageCount,
    required this.pageNumbers,
    required this.extraPages,
    required this.partial,
    this.warning,
  });

  final Uint8List preview;
  final int pageCount;
  final List<int> pageNumbers;
  final List<String> extraPages;
  final bool partial;
  final String? warning;

  // Les numéros restent ceux du PDF d’origine, y compris après « Séparer ».
  // Une sélection volontaire et entièrement rendue n’est pas un échec.
  Map<String, dynamic> get extraction => {
    'source': 'pdf',
    'pageCount': pageCount,
    'pageNumbers': pageNumbers,
    'partial': partial,
    if (extraPages.isNotEmpty) 'extraPages': extraPages,
  };
}

void ensureCompletePdf(PdfImport pdf) {
  if (pdf.partial) {
    throw UserFacingError(
      '${pdf.warning ?? 'Rendu incomplet.'} Aucun envoi effectué. '
      'Touche « Choisir les pages » et vérifie que le récapitulatif et les détails sont lisibles.',
      kind: ProblemKind.unreadable,
    );
  }
}

Future<int> pdfPageCount(Uint8List data) =>
    _withPdf(data, (doc) => doc.pagesCount);

/// Nombre de pages et petite image de l’une d’elles, en une seule ouverture.
Future<({int pages, Uint8List? image})> pdfPeek(Uint8List data, int page) => _withPdf(data, (doc) async {
  Uint8List? image;
  try {
    image = await _renderThumb(doc, page.clamp(1, doc.pagesCount), 1100);
  } on Exception {
    // L’aperçu est un confort : l’analyse reste possible sans lui.
  }
  return (pages: doc.pagesCount, image: image);
});

/// Vignettes l’une après l’autre. Le PDF est refermé dès que la feuille se ferme.
Stream<({int page, Uint8List image})> pdfThumbnails(Uint8List data, int first, int last) async* {
  final doc = await PdfDocument.openData(data);
  try {
    for (var page = first; page <= last && page <= doc.pagesCount; page++) {
      Uint8List? image;
      try {
        image = await _renderThumb(doc, page, 420);
      } on Exception {
        // Une page endommagée garde son numéro et reste sélectionnable.
      }
      if (image != null) yield (page: page, image: image);
    }
  } finally {
    await doc.close();
  }
}

Future<Uint8List?> _renderThumb(PdfDocument doc, int number, double pixels) async {
  final page = await doc.getPage(number);
  try {
    final side = math.max(page.width, page.height);
    if (!side.isFinite || side <= 0) return null;
    final image = await page.render(
      width: page.width * pixels / side,
      height: page.height * pixels / side,
      format: PdfPageImageFormat.jpeg,
      quality: 82,
      backgroundColor: '#FFFFFF',
    );
    return image?.bytes;
  } finally {
    await page.close();
  }
}

/// Numéros de pages à partir de 1, bornes incluses. Une plage ne doit jamais
/// inclure de page de la facture suivante, même si la lecture échoue.
Future<PdfImport> readPdf(
  Uint8List data, {
  int? firstPage,
  int? lastPage,
  List<int>? selectedPages,
  void Function(int current, int total)? onProgress,
}) =>
    _withPdf(data, (doc) => renderPdfPages(
          pagesCount: doc.pagesCount,
          firstPage: firstPage,
          lastPage: lastPage,
          selectedPages: selectedPages,
          onProgress: onProgress,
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
    // Garder les petits caractères nets en baissant d’abord la qualité
    // JPEG, puis seulement la résolution. Un scan dense peut emprunter
    // une partie du budget des pages qui suivent au dernier palier.
    for (final (pixels, quality) in const [(2000, 90), (2000, 78), (1700, 74), (1400, 66)]) {
      final scale = pixels / side;
      final image = await page.render(
        width: page.width * scale,
        height: page.height * scale,
        format: PdfPageImageFormat.jpeg,
        quality: quality,
        backgroundColor: '#FFFFFF',
      );
      if (image != null && (image.bytes.length <= budget || pixels == 1400)) return image.bytes;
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
  void Function(int current, int total)? onProgress,
}) async {
  final first = firstPage ?? 1;
  final last = lastPage ?? pagesCount;
  if (first < 1 || first > last || last > pagesCount) {
    throw const UserFacingError('Vérifie les pages choisies pour cette facture.');
  }
  // Ne jamais tronquer un PDF ou choisir des pages à la place du titulaire.
  final count = selectedPages?.length ?? (last - first + 1);
  if (count < 1 || count > maxPdfPages) {
    throw const UserFacingError(
      'Touche « Choisir les pages » et sélectionne jusqu’à $maxPdfPages pages '
      'avec le total TTC, la période et le détail de ta consommation.',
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
  bool oversized = false;
  int remaining = maxExtraBytes;
  for (final (i, number) in candidates.indexed) {
    onProgress?.call(i + 1, count);
    final limit = preview == null ? 10 * 1024 * 1024 : remaining;
    if (limit == 0) {
      oversized = true;
      continue;
    }
    final budget = preview == null ? limit : limit ~/ (candidates.length - i);
    final Uint8List? bytes;
    try {
      bytes = await render(number, budget);
    } on Exception {
      // Une page endommagée ne rend pas les suivantes illisibles.
      continue;
    }
    if (bytes != null && bytes.length > limit) {
      oversized = true;
      continue;
    }
    if (bytes == null || bytes.length < 5 ||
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
  final missing = candidates.where((number) => !kept.contains(number));
  return PdfImport(
    preview: preview,
    pageCount: pagesCount,
    pageNumbers: kept,
    extraPages: extraPages,
    partial: partial,
    warning: partial
        ? '${oversized ? 'PDF trop lourd' : 'Lecture incomplète'} '
            '(${kept.length}/$count). Il manque ${missing.length == 1 ? 'la page' : 'les pages'} ${missing.join(', ')}.'
        : null,
  );
}
