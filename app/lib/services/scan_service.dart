import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:pdfx/pdfx.dart';

import 'bill_service.dart' show ProblemKind, UserFacingError;

/// Scanner de documents natif : sur iPhone, c'est la caméra « Documents »
/// d'iOS (bords détectés, page redressée, déclenchement automatique) ; sur
/// Android, le scanner de documents de Google (ML Kit), sans permission caméra.
class ScanService {
  ScanService._();

  /// Ouvre le scanner (ou la photothèque si [fromGallery]) et renvoie la page
  /// en JPEG brut, ou null si l'utilisateur annule.
  static Future<Uint8List?> capture({bool fromGallery = false}) async {
    final ScanResult? result;
    try {
      result = await CunningDocumentScanner.scanDocuments(
        noOfPages: 1,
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
    if (result == null || result.images.isEmpty) return null;
    final bytes = await File(result.images.first).readAsBytes();
    // Les fichiers du scanner sont temporaires : on les libère tout de suite.
    try {
      await CunningDocumentScanner.cleanCache();
    } catch (_) {}
    return bytes;
  }

  /// Ouvre l'app Fichiers (iCloud Drive, Sur mon iPhone, Téléchargements…)
  /// et renvoie le document choisi en image, ou null si l'utilisateur annule.
  /// Un PDF est converti en image (1re page) avant l'envoi.
  static Future<Uint8List?> pickFile() async {
    final PlatformFile? file;
    try {
      file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'heic', 'heif'],
      );
    } catch (e) {
      throw UserFacingError('Impossible d’ouvrir tes fichiers ($e).');
    }
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw const UserFacingError('Ce fichier est vide.');
    final isPdf = (file.extension ?? '').toLowerCase() == 'pdf' || _looksLikePdf(bytes);
    if (isPdf) return _pdfFirstPage(bytes);
    // HEIC (format photo de l'iPhone) : décodé par iOS, ré-encodé en PNG que
    // `prepare` sait réduire en JPEG.
    final ext = (file.extension ?? '').toLowerCase();
    return (ext == 'heic' || ext == 'heif') ? _toPng(bytes) : bytes;
  }

  static Future<Uint8List> _toPng(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      if (png == null) throw StateError('png');
      return png.buffer.asUint8List();
    } catch (_) {
      throw const UserFacingError(
        'Impossible de lire cette image. Essaie avec un PDF, un JPEG ou une capture d’écran.',
        kind: ProblemKind.unreadable,
      );
    }
  }

  static bool _looksLikePdf(Uint8List b) =>
      b.length > 4 && b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46; // %PDF

  /// 1re page du PDF en JPEG, 2000 px sur le grand côté (comme une photo).
  static Future<Uint8List> _pdfFirstPage(Uint8List data) async {
    PdfDocument? doc;
    try {
      doc = await PdfDocument.openData(data);
      if (doc.pagesCount < 1) throw const UserFacingError('Ce PDF ne contient aucune page.');
      final page = await doc.getPage(1);
      try {
        final scale = 2000 / (page.width > page.height ? page.width : page.height);
        final image = await page.render(
          width: page.width * scale,
          height: page.height * scale,
          format: PdfPageImageFormat.jpeg,
          backgroundColor: '#FFFFFF',
          quality: 90,
        );
        if (image == null) throw const UserFacingError('Impossible de lire ce PDF.');
        return image.bytes;
      } finally {
        await page.close();
      }
    } on UserFacingError {
      rethrow;
    } catch (_) {
      throw const UserFacingError(
        'Impossible de lire ce PDF. S’il est protégé par un mot de passe, fais plutôt une capture d’écran de la facture.',
        kind: ProblemKind.unreadable,
      );
    } finally {
      await doc?.close();
    }
  }

  /// Ramène la photo à 2000 px max et la recompresse en JPEG (hors du fil
  /// principal, pour garder les animations fluides).
  static Future<Uint8List> prepare(Uint8List bytes) => compute(_shrink, bytes);
}

Uint8List _shrink(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes;
  const maxSide = 2000;
  var image = decoded;
  if (image.width > maxSide || image.height > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide)
        : img.copyResize(image, height: maxSide);
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 82));
}
