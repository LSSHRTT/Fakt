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
  String get label {
    final chosen = selectedPages;
    if (chosen != null) return 'P. ${chosen.join(', ')} · ${file.name}';
    final pages = range;
    if (pages == null) return file.name;
    return pages.first == pages.last
        ? 'P. ${pages.first} · ${file.name}'
        : 'P. ${pages.first}–${pages.last} · ${file.name}';
  }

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

  /// Aperçu local à la demande, sans envoi et sans consommation du quota.
  Future<Uint8List> previewPage(int page) async {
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
    return (jpeg: await ScanService.prepare(photo), hash: null, pages: <String, dynamic>{}, warning: null);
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

/// Scanner de documents natif : sur iPhone, c'est la caméra « Documents »
/// d'iOS (bords détectés, page redressée, déclenchement automatique) ; sur
/// Android, le scanner de documents de Google (ML Kit), sans permission caméra.
class ScanService {
  ScanService._();

  /// Ouvre le scanner (ou la photothèque si [fromGallery]) et renvoie les pages
  /// d'une même facture en JPEG brut, dans l'ordre. Vide si la personne annule.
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
    final pages = [for (final path in result.images.take(max)) await File(path).readAsBytes()];
    // Les fichiers du scanner sont temporaires : on les libère tout de suite.
    try {
      await CunningDocumentScanner.cleanCache();
    } catch (_) {}
    return pages;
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
}

Uint8List _shrink(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const UserFacingError('Image non reconnue. Essaie un PDF, un JPEG ou un PNG.', kind: ProblemKind.unreadable);
  }
  const maxSide = 2000;
  var image = decoded;
  if (image.width > maxSide || image.height > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide)
        : img.copyResize(image, height: maxSide);
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 82));
}
