import 'dart:io';
import 'dart:typed_data';

import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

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
