import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:fakt/screens/home_shell.dart' show ScanSheet;
import 'package:fakt/services/bill_service.dart';
import 'package:fakt/services/scan_service.dart';
import 'package:fakt/theme.dart';
import 'package:fakt/ui/privacy_promise.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Page remplie de petits caractères de haut en bas, comme des conditions de vente.
Uint8List _dense() {
  final page = img.Image(width: 1500, height: 2100)..clear(img.ColorRgb8(247, 246, 242));
  const words = ['Abonnement', 'consommation', '12,45', 'kWh', 'TTC', 'du 01/09/2026', 'heures', '0,1952', 'acheminement', '198,07'];
  for (var y = 40, n = 0; y < 2060; y += 20) {
    for (var x = 50; x < 1340; n = (n + 7) % 23) {
      final word = words[n % words.length];
      img.drawString(page, word, font: img.arial14, x: x, y: y, color: img.ColorRgb8(35, 35, 45));
      x += word.length * 8 + 8;
    }
  }
  return img.encodeJpg(page, quality: 90);
}

Uint8List _page(int shade) => img.encodeJpg(img.Image(width: 30, height: 42)..clear(img.ColorRgb8(shade, shade, shade)));

final class _Picked extends PlatformFile {
  _Picked(this.bytes);

  final Uint8List bytes;

  @override
  String get name => 'box.jpg';
  @override
  Uri get uri => Uri.file('/box.jpg');
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => bytes.length;
  @override
  Future<int?> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class _Scanner extends Fake implements CunningDocumentScannerPlatform {
  _Scanner(this.result);

  final ScanResult? result;
  int? max;
  int cleaned = 0;

  @override
  Future<ScanResult?> scanDocuments({
    required int noOfPages, required ScannerSource scannerSource, required ScanOutput output,
    required AndroidScannerMode androidScannerMode, IosScannerOptions? iosScannerOptions,
  }) async {
    max = noOfPages;
    return result;
  }

  @override
  Future<void> cleanCache() async => cleaned++;
}

void main() {
  test('une seule page : même empreinte et même image qu’avant', () async {
    final scan = await ScanService.preparePhotos([_page(200)]);
    expect(scan.jpeg, await ScanService.prepare(_page(200)));
    expect(scan.hash, isNull);
    expect(scan.extraction, {'source': 'photo'});
  });

  test('plusieurs pages : la première passe par le stockage, les autres suivent dans l’ordre', () async {
    final pages = [_page(200), _page(120), _page(40)];
    final scan = await ScanService.preparePhotos(pages);
    expect(scan.jpeg, await ScanService.prepare(pages[0]));
    expect(scan.extraction, {
      'source': 'photo',
      'extraPages': [base64Encode(await ScanService.prepare(pages[1])), base64Encode(await ScanService.prepare(pages[2]))],
    });
    // Même première page, suite ou ordre différents : ce n'est pas la même facture.
    final hashes = <String?>{
      scan.hash,
      (await ScanService.preparePhotos([pages[0], pages[1]])).hash,
      (await ScanService.preparePhotos([pages[0], pages[2], pages[1]])).hash,
      sha256.convert(scan.jpeg).toString(),
    };
    expect(hashes, hasLength(4));
    expect(hashes, isNot(contains(null)));
    expect((await ScanService.preparePhotos(pages)).hash, scan.hash);
  });

  test('douze pages denses tiennent dans une demande et restent lisibles', () async {
    // Onze pages accompagnent la première : le serveur en accepte 4 Mio au total.
    const budget = 4 * 1024 * 1024 ~/ 11;
    final jpeg = await ScanService.fit(_dense(), budget);
    expect(jpeg.length, lessThanOrEqualTo(budget));
    expect(img.decodeJpg(jpeg)!.height, greaterThanOrEqualTo(1200));
    // Une page légère garde toute sa netteté.
    expect(await ScanService.fit(_page(90), budget), await ScanService.prepare(_page(90)));
  });

  test('une image choisie dans Fichiers est envoyée comme une photo', () async {
    final input = await InvoiceFile(_Picked(_page(200))).prepare();
    expect(input.jpeg, await ScanService.prepare(_page(200)));
    expect(input.hash, isNull);
    expect(input.pages, {'source': 'photo'});
  });

  test('des photos trop lourdes sont refusées avant l’envoi, avec la marche à suivre', () {
    expect(() => ScanService.checkWeight([Uint8List(3 * 1024 * 1024), Uint8List(2 * 1024 * 1024)]),
        throwsA(isA<UserFacingError>().having((e) => e.message, 'message', contains('Garde la page du total'))));
    expect(() => ScanService.checkWeight([Uint8List(2 * 1024 * 1024), Uint8List(2 * 1024 * 1024)]), returnsNormally);
  });

  testWidgets('avant le scan, on dit que plusieurs pages font un seul scan', (t) async {
    t.view.physicalSize = const Size(320, 568) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    Future<void> show(ScanSheet sheet) async {
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(320, 568), disableAnimations: true, textScaler: TextScaler.linear(1.3)),
          child: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: sheet)),
        ),
      ));
      await t.pump();
      expect(t.takeException(), isNull);
    }

    // Premier scan : les conseils et l'accord des proches. Ensuite, l'essentiel seulement.
    for (final first in [true, false]) {
      await show(ScanSheet(first: first, usage: const ScanUsage.free(1)));
      expect(find.text('Plusieurs pages ? Prends-les à la suite, c’est un seul scan.'), findsOneWidget);
      expect(find.textContaining('demande-lui son accord'), first ? findsOneWidget : findsNothing);
      expect(find.text('Montant visible'), first ? findsOneWidget : findsNothing);
      expect(find.text('Il te reste 2 analyses gratuites ce mois-ci'), findsOneWidget);
      expect(find.text(PrivacyPromise.title), findsOneWidget);
    }
    await show(const ScanSheet(usage: ScanUsage.premium(20)));
    expect(find.textContaining('nalyse'), findsNothing, reason: 'le compteur Premium n’apparaît que vers la fin');
    await show(const ScanSheet(addPage: true));
    expect(find.textContaining('Plusieurs pages'), findsNothing);
    expect(find.text('C’est le même scan : il ne compte pas en plus.'), findsOneWidget);
  });

  group('appareil photo', () {
    final real = CunningDocumentScannerPlatform.instance;
    late Directory folder;
    setUp(() => folder = Directory.systemTemp.createTempSync('fakt_scan'));
    tearDown(() {
      CunningDocumentScannerPlatform.instance = real;
      folder.deleteSync(recursive: true);
    });
    List<String> files(int count) => [
      for (var i = 0; i < count; i++) (File('${folder.path}/$i.jpg')..writeAsBytesSync([i])).path,
    ];

    test('toutes les pages sont gardées, dans l’ordre, puis effacées du téléphone', () async {
      final scanner = _Scanner(ScanResult(images: files(3)));
      CunningDocumentScannerPlatform.instance = scanner;
      expect(await ScanService.capture(), [[0], [1], [2]]);
      expect((scanner.max, scanner.cleaned), (12, 1));
    });

    test('annuler ne renvoie aucune page', () async {
      CunningDocumentScannerPlatform.instance = _Scanner(null);
      expect(await ScanService.capture(), isEmpty);
    });

    test('au-delà du maximum, on le dit : aucune page ne disparaît en silence', () async {
      final scanner = _Scanner(ScanResult(images: files(2), discardedPages: 1));
      CunningDocumentScannerPlatform.instance = scanner;
      await expectLater(ScanService.capture(max: 2),
          throwsA(isA<UserFacingError>().having((e) => e.message, 'message', contains('2 pages au plus'))));
      expect(scanner.cleaned, 1);
    });
  });
}
