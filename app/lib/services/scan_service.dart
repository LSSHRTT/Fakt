import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:crypto/crypto.dart' show sha256;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:image/image.dart' as img;

import 'bill_service.dart' show ProblemKind, UserFacingError;
import 'pdf_import.dart';

/// Une facture dans un fichier, éventuellement limitée à une plage de pages.
/// Aucun octet du document ne reste dans la file après son analyse.
class InvoiceFile {
  const InvoiceFile(this.file, {this.range, this.selectedPages});

  final PlatformFile file;
  final ({int first, int last})? range;
  final List<int>? selectedPages;

  bool get isPdf => file.extension?.toLowerCase() == 'pdf';
  bool get canSplit => range == null && isPdf;

  /// Nom affiché, sans l’extension.
  String get title {
    final dot = file.name.lastIndexOf('.');
    return dot > 0 ? file.name.substring(0, dot) : file.name;
  }

  int get firstPage => selectedPages?.first ?? range?.first ?? 1;

  /// Pages réellement lues, sur les [total] du fichier.
  int pagesRead(int total) {
    final pages = range;
    return selectedPages?.length ?? (pages == null ? total : pages.last - pages.first + 1);
  }

  /// « PDF · 3 pages », « Pages 1 et 3 », « Photo ».
  String detail(int? total) {
    if (!isPdf) return 'Photo';
    final pages = range;
    final chosen = selectedPages ?? (pages == null ? null : [for (var p = pages.first; p <= pages.last; p++) p]);
    if (chosen == null) return total == null ? 'PDF' : 'PDF · $total page${total > 1 ? 's' : ''}';
    if (chosen.length == 1) return 'Page ${chosen.single}';
    if (chosen.length > 2 && chosen.last - chosen.first + 1 == chosen.length) return 'Pages ${chosen.first} à ${chosen.last}';
    return 'Pages ${chosen.take(chosen.length - 1).join(', ')} et ${chosen.last}';
  }

  /// Le même fichier, limité à d’autres pages.
  InvoiceFile only({({int first, int last})? range, List<int>? selectedPages}) =>
      InvoiceFile(file, range: range, selectedPages: selectedPages);

  Future<Uint8List> _bytes() async {
    // Une seule source en mémoire. Le moteur PDF et le rendu natif en font
    // aussi des copies temporaires, indépendamment du poids du JPEG envoyé.
    const max = 64 * 1024 * 1024;
    const tooBig = UserFacingError('Ce fichier dépasse 64 Mo. Compresse-le avant l’import.');
    try {
      if ((await file.length() ?? 0) > max) throw tooBig;
      final data = await file.readAsBytes();
      if (data.isEmpty) throw const UserFacingError('Ce fichier est vide.');
      if (data.length > max) throw tooBig;
      return data;
    } on UserFacingError {
      rethrow;
    } catch (_) {
      throw const UserFacingError('Fichier inaccessible. Télécharge-le sur ton téléphone puis réessaie.');
    }
  }

  Future<int> pageCount() async => pdfPageCount(await _bytes());

  /// Coup d’œil local avant l’analyse : nombre de pages et petite image.
  Future<({int pages, Uint8List? image})> peek() async {
    final data = await _bytes();
    if (isPdf) return pdfPeek(data, firstPage);
    return (pages: 1, image: await ScanService._thumb(data));
  }

  Stream<({int page, Uint8List image})> thumbnails(int first, int last) async* {
    yield* pdfThumbnails(await _bytes(), first, last);
  }

  /// Aperçu local à la demande, sans envoi et sans consommation du quota.
  Future<Uint8List> previewPage(int page) async {
    if (!isPdf) return _bytes();
    final pdf = await readPdf(await _bytes(), firstPage: range?.first, lastPage: range?.last, selectedPages: [page]);
    return pdf.preview;
  }

  Future<({Uint8List jpeg, String? hash, Map<String, dynamic> pages, String? warning})> prepare({
    void Function(int current, int total)? onProgress,
  }) async {
    final data = await _bytes();
    final ext = file.extension?.toLowerCase();
    if (ext == 'pdf' || ScanService._looksLikePdf(data)) {
      final pdf = await readPdf(
        data,
        firstPage: range?.first,
        lastPage: range?.last,
        selectedPages: selectedPages,
        onProgress: onProgress,
      );
      // Une page manquante peut être précisément celle du total ou des remises.
      // Le contrôle précède l’envoi, le hachage du PDF et la consommation de quota.
      ensureCompletePdf(pdf);
      final hash = pdf.pageCount == 1
          ? null
          : await compute(pdfSourceHash, (data, pdf.pageCount, pdf.pageNumbers));
      return (
        // Le rendu natif est déjà un JPEG plafonné à 2 000 px et 10 Mio.
        // Éviter une seconde compression des petits caractères. Conserver
        // l’encodage historique si le cache repose sur le JPEG lui-même.
        jpeg: hash == null ? await ScanService.prepare(pdf.preview) : pdf.preview,
        hash: hash,
        pages: pdf.extraction,
        warning: pdf.warning,
      );
    }
    final photo = ext == 'heic' || ext == 'heif' ? await ScanService._toPng(data) : data;
    final scan = await ScanService.preparePhotos([photo]);
    return (jpeg: scan.jpeg, hash: scan.hash, pages: scan.extraction, warning: null);
  }
}

/// Les mêmes pages donnent la même empreinte, quel que soit l’ordre des
/// touches ou le passage par « Séparer » avant la sélection.
@visibleForTesting
String pdfSourceHash((Uint8List, int, List<int>) input) {
  final (data, count, selected) = input;
  final hash = sha256.convert(data).toString();
  final sorted = selected.toList()..sort();
  // Ne pas resservir le résultat d’une ancienne lecture en un seul appel.
  // Seules les factures de plus de deux pages changent de clé de cache.
  if (sorted.length > 2) {
    return sha256.convert(utf8.encode('pdf-v2:$hash:${sorted.join(',')}')).toString();
  }
  if (sorted.length == count) return hash;
  final pages = sorted.length == sorted.last - sorted.first + 1
      ? '${sorted.first}-${sorted.last}'
      : sorted.join(',');
  return sha256.convert(utf8.encode('$hash:$pages')).toString();
}

/// Pages photographiées d'une même facture, prêtes à envoyer.
class PhotoScan {
  const PhotoScan(this.jpeg, this.hash, this.extraction);

  /// Première page, envoyée dans le stockage privé.
  final Uint8List jpeg;

  /// Empreinte de toutes les pages. Nulle pour une seule : celle de son JPEG suffit.
  final String? hash;

  /// Ce qui accompagne la demande de lecture : l'origine et les pages suivantes.
  final Map<String, dynamic> extraction;
}

/// Scanner de documents natif : sur iPhone, c'est la caméra « Documents »
/// d'iOS (bords détectés, page redressée, déclenchement automatique) ; sur
/// Android, le scanner de documents de Google (ML Kit), sans permission caméra.
class ScanService {
  ScanService._();

  /// Ouvre le scanner (ou la photothèque si [fromGallery]) et renvoie les pages
  /// d'une même facture en JPEG brut, dans l'ordre. Vide si la personne annule.
  /// Au-delà de [max], on refuse : une page perdue en silence peut être celle du total.
  static Future<List<Uint8List>> capture({bool fromGallery = false, int max = maxPdfPages}) async {
    final ScanResult? result;
    try {
      result = await CunningDocumentScanner.scanDocuments(
        noOfPages: max,
        scannerSource: fromGallery ? ScannerSource.gallery : ScannerSource.camera,
        iosScannerOptions: IosScannerOptions(
          imageFormat: IosImageFormat.jpg,
          jpgCompressionQuality: .85,
          defaultFilter: IosDocumentFilter.color,
        ),
      );
    } on CunningDocumentScannerException catch (e) {
      if (e.code == 'permission_denied') {
        throw UserFacingError(
          Platform.isAndroid
              ? 'MyFakt n’a pas accès à l’appareil photo. Autorise-le dans Paramètres › Applications › MyFakt.'
              : 'MyFakt n’a pas accès à l’appareil photo. Autorise-le dans Réglages › MyFakt.',
          kind: ProblemKind.permission,
        );
      }
      throw UserFacingError('Le scanner n’a pas pu s’ouvrir (${e.message}).');
    }
    if (result == null || result.images.isEmpty) return const [];
    try {
      if (result.discardedPages > 0 || result.images.length > max) {
        throw UserFacingError('Tu as pris trop de pages : $max ${max > 1 ? 'pages' : 'page'} au plus. '
            'Garde celle du total et celle du détail.');
      }
      return [for (final path in result.images) await File(path).readAsBytes()];
    } finally {
      // Les fichiers du scanner sont temporaires : on les libère tout de suite.
      try {
        await CunningDocumentScanner.cleanCache();
      } catch (_) {}
    }
  }

  /// Le sélecteur v13 renvoie des références et une liste vide à l’annulation.
  static Future<List<InvoiceFile>> pickFiles() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'heic', 'heif'],
      );
      return [for (final file in files) InvoiceFile(file)];
    } catch (_) {
      throw const UserFacingError('Impossible d’ouvrir tes fichiers. Réessaie depuis ton téléphone.');
    }
  }

  /// Petite image pour l’écran : la photo d’origine n’est pas gardée en mémoire.
  static Future<Uint8List?> _thumb(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 800);
      final frame = await codec.getNextFrame();
      codec.dispose();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      return png?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List> _toPng(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      try {
        final frame = await codec.getNextFrame();
        try {
          final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
          if (png == null) throw StateError('png');
          return png.buffer.asUint8List();
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      throw const UserFacingError(
        'Impossible de lire cette image. Essaie avec un PDF, un JPEG ou une capture d’écran.',
        kind: ProblemKind.unreadable,
      );
    }
  }

  static bool _looksLikePdf(Uint8List b) =>
      b.length > 4 && b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46; // %PDF

  /// Ramène la photo à 2000 px max et la recompresse en JPEG (hors du fil
  /// principal, pour garder les animations fluides).
  static Future<Uint8List> prepare(Uint8List bytes) => compute(_shrink, bytes);

  /// Toutes les photos d'une même facture, pour une seule lecture.
  static Future<PhotoScan> preparePhotos(List<Uint8List> pages) async {
    final first = await prepare(pages.first);
    if (pages.length == 1) return PhotoScan(first, null, const {'source': 'photo'});
    final extra = await prepareExtra(pages.sublist(1));
    // Deux factures peuvent avoir la même première page.
    final hashes = [for (final page in [first, ...extra]) sha256.convert(page)].join(',');
    return PhotoScan(first, sha256.convert(utf8.encode('photos-v1:$hashes')).toString(),
        {'source': 'photo', 'extraPages': [for (final page in extra) base64Encode(page)]});
  }

  /// Pages qui accompagnent une demande : elles se partagent le poids accepté par le serveur.
  static Future<List<Uint8List>> prepareExtra(List<Uint8List> pages) async {
    final out = <Uint8List>[];
    var left = maxExtraBytes;
    for (final (i, page) in pages.indexed) {
      out.add(await fit(page, left ~/ (pages.length - i)));
      checkWeight(out);
      left -= out.last.length;
    }
    return out;
  }

  /// Une page sous [budget] octets si possible, en restant lisible.
  @visibleForTesting
  static Future<Uint8List> fit(Uint8List bytes, int budget) => compute(_fit, (bytes, budget));

  @visibleForTesting
  static void checkWeight(List<Uint8List> pages) {
    if (pages.fold(0, (sum, page) => sum + page.length) > maxExtraBytes) {
      throw const UserFacingError('Ces photos sont trop lourdes. Garde la page du total et celle du détail.',
          kind: ProblemKind.unreadable);
    }
  }
}

img.Image _decode(Uint8List bytes) =>
    img.decodeImage(bytes) ??
    (throw const UserFacingError('Image non reconnue. Essaie un PDF, un JPEG ou un PNG.', kind: ProblemKind.unreadable));

Uint8List _encode(img.Image image, int maxSide, int quality, [img.JpegChroma chroma = img.JpegChroma.yuv444]) {
  var page = image;
  if (page.width > maxSide || page.height > maxSide) {
    page = page.width >= page.height ? img.copyResize(page, width: maxSide) : img.copyResize(page, height: maxSide);
  }
  return Uint8List.fromList(img.encodeJpg(page, quality: quality, chroma: chroma));
}

Uint8List _shrink(Uint8List bytes) => _encode(_decode(bytes), 2000, 82);

/// Baisse la qualité, puis la taille, comme pour les pages d'un PDF.
Uint8List _fit((Uint8List, int) input) {
  final (bytes, budget) = input;
  final image = _decode(bytes);
  var page = _encode(image, 2000, 82);
  for (final (side, quality) in const [(2000, 72), (1700, 70), (1400, 62), (1400, 50)]) {
    if (page.length <= budget) break;
    page = _encode(image, side, quality, img.JpegChroma.yuv420);
  }
  return page;
}
