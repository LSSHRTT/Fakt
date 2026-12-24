import 'dart:async';
import 'dart:typed_data';

import 'package:fakt/screens/analysis_screen.dart' show ScanProgress;
import 'package:fakt/screens/import_screen.dart';
import 'package:fakt/services/bill_service.dart';
import 'package:fakt/services/scan_service.dart';
import 'package:fakt/theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'simple_home_test.dart' show openSession, signIn;

final _image = img.encodeJpg(img.Image(width: 30, height: 42)..clear(img.ColorRgb8(240, 240, 235)));

final class _Picked extends PlatformFile {
  _Picked(this.name);
  @override
  final String name;
  @override
  Uri get uri => Uri.file('/$name');
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => 1;
  @override
  Future<int?> length() async => 1;
  @override
  Future<Uint8List> readAsBytes() async => _image;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(_image);
}

/// Un fichier dont on connaît d'avance le nombre de pages : rien n'est lu sur le disque.
class _File extends InvoiceFile {
  _File(String name, this.pages, {this.problem}) : super(_Picked(name));
  const _File._(super.file, this.pages, {super.range, super.selectedPages}) : problem = null;

  final int pages;
  final String? problem;

  @override
  Future<int> pageCount() async => pages;
  @override
  Future<({int pages, Uint8List? image})> peek() async {
    if (problem != null) throw UserFacingError(problem!);
    return (pages: pages, image: _image);
  }

  @override
  Stream<({int page, Uint8List image})> thumbnails(int first, int last) =>
      Stream.fromIterable([for (var p = first; p <= last; p++) (page: p, image: _image)]);
  @override
  InvoiceFile only({({int first, int last})? range, List<int>? selectedPages}) =>
      _File._(file, pages, range: range, selectedPages: selectedPages);
  @override
  Future<({Uint8List jpeg, String? hash, Map<String, dynamic> pages, String? warning})> prepare({
    void Function(int current, int total)? onProgress,
  }) async => (jpeg: _image, hash: null, pages: <String, dynamic>{'source': 'pdf'}, warning: null);
}

class _Bills extends Fake implements BillService {
  // Créé au moment de l’envoi : il doit vivre dans l’horloge du test.
  late final sent = Completer<String>();
  @override
  Future<ScanUsage> usage() async => const ScanUsage.premium(7);
  @override
  Future<String> upload(Uint8List jpeg, {String? sourceHash, String? ownerId}) => sent.future;
}

void main() {
  setUpAll(signIn);
  setUp(() async {
    await openSession();
    BillService.instance = _Bills();
  });

  Future<void> open(WidgetTester t, List<InvoiceFile> files, {Size size = const Size(393, 852), double text = 1}) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: ImportScreen(key: UniqueKey(), files: files, ownerId: '00000000-0000-0000-0000-000000000001'),
    ));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('une facture d’une page : son aperçu et un bouton, sans explication inutile', (t) async {
    await open(t, [_File('Document PDF.pdf', 1)]);
    expect(find.text('Ta facture'), findsOneWidget);
    expect(find.text('Document PDF'), findsOneWidget);
    expect(find.text('PDF · 1 page'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Aperçu de la facture')), findsOneWidget);
    expect(find.text('Choisir les pages'), findsNothing);
    expect(find.text('Séparer les factures'), findsNothing);
    expect(find.textContaining('12 pages'), findsNothing);
    expect(find.text('Analyser ma facture'), findsOneWidget);
    expect(find.textContaining('93 analyses'), findsOneWidget);
  });

  testWidgets('une photo ne parle jamais de PDF ni de pages', (t) async {
    await open(t, [_File('IMG_7735.heic', 1)]);
    expect(find.text('Photo'), findsOneWidget);
    expect(find.textContaining('page'), findsNothing);
  });

  testWidgets('plusieurs pages : on peut choisir les pages ou séparer les factures', (t) async {
    await open(t, [_File('box.pdf', 3)]);
    expect(find.text('PDF · 3 pages'), findsOneWidget);
    expect(find.text('Choisir les pages'), findsOneWidget);
    expect(find.text('Séparer les factures'), findsOneWidget);
    expect(find.text('Analyser ma facture'), findsOneWidget);
  });

  testWidgets('un PDF trop long demande les pages avant de lancer l’analyse', (t) async {
    await open(t, [_File('contrat.pdf', 24)]);
    expect(find.textContaining('24 pages'), findsWidgets);
    expect(find.textContaining('12 au maximum'), findsOneWidget);
    expect(find.text('Analyser ma facture'), findsNothing);
    await t.tap(find.text('Choisir les pages'));
    await settle(t);
    await t.tap(find.bySemanticsLabel(RegExp(r'^Page 1\b')).first);
    await t.tap(find.bySemanticsLabel(RegExp(r'^Page 3\b')).first);
    await t.pump();
    await t.tap(find.text('Valider 2 pages'));
    await settle(t);
    expect(find.text('Pages 1 et 3'), findsOneWidget);
    expect(find.text('Je lis seulement les pages 1 et 3'), findsOneWidget);
    expect(find.text('Analyser ma facture'), findsOneWidget);
    expect(find.textContaining('12 au maximum'), findsNothing);
  });

  testWidgets('séparer un PDF donne une carte par facture, et on peut revenir en arrière', (t) async {
    await open(t, [_File('annee.pdf', 4)]);
    await t.tap(find.text('Séparer les factures'));
    await settle(t);
    expect(find.text('Facture 1'), findsOneWidget);
    await t.tap(find.bySemanticsLabel(RegExp(r'^Page 3\b')).first);
    await t.pump();
    expect(find.text('Facture 2'), findsOneWidget);
    await t.tap(find.text('Séparer en 2 factures'));
    await settle(t);
    expect(find.text('Tes factures'), findsOneWidget);
    expect(find.text('Pages 1 et 2'), findsOneWidget);
    expect(find.text('Pages 3 et 4'), findsOneWidget);
    expect(find.text('Analyser 2 factures'), findsOneWidget);
    await t.tap(find.text('Regrouper'));
    await settle(t);
    expect(find.text('Ta facture'), findsOneWidget);
  });

  testWidgets('un PDF illisible est signalé tout de suite', (t) async {
    await open(t, [_File('coffre.pdf', 0, problem: 'Impossible d’ouvrir ce PDF.')]);
    expect(find.text('Impossible d’ouvrir ce PDF.'), findsOneWidget);
    expect(find.text('Analyser ma facture'), findsNothing);
    expect(find.text('Choisir un autre fichier'), findsOneWidget);
  });

  testWidgets('dans un lot, un fichier illisible ou trop long n’est pas coché', (t) async {
    await open(t, [_File('box.pdf', 2), _File('coffre.pdf', 0, problem: 'Impossible d’ouvrir ce PDF.'), _File('long.pdf', 24)]);
    expect(find.text('Tes factures'), findsOneWidget);
    expect(find.text('Analyser 1 facture'), findsOneWidget);
    await t.tap(find.text('box'));
    await t.pump();
    expect(find.text('Choisis une facture'), findsOneWidget);
  });

  testWidgets('une facture seule s’analyse avec le même écran qu’une photo', (t) async {
    await open(t, [_File('box.pdf', 3)]);
    await t.tap(find.text('Analyser ma facture'));
    await settle(t);
    expect(find.byType(ScanProgress), findsOneWidget);
    expect(find.text('Arrêter après cette facture'), findsNothing);
    expect(find.textContaining('Garde MyFakt ouvert'), findsOneWidget);
    // Échec : l'écran revient, l'erreur est lisible et on peut réessayer.
    (BillService.instance as _Bills).sent.completeError(const UserFacingError('Connexion perdue.'));
    await settle(t);
    expect(find.text('Connexion perdue.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('rien ne déborde sur un petit iPhone avec un grand texte', (t) async {
    for (final files in [
      [_File('Document PDF.pdf', 1)],
      [_File('une facture avec un nom vraiment très long 2026.pdf', 24)],
      [_File('box.pdf', 3), _File('coffre.pdf', 0, problem: 'Impossible d’ouvrir ce PDF.'), _File('IMG_1.jpg', 1)],
    ]) {
      await open(t, files, size: const Size(320, 568), text: 1.4);
      expect(t.takeException(), isNull);
    }
    await open(t, [_File('annee.pdf', 5)], size: const Size(320, 568), text: 1.4);
    await t.scrollUntilVisible(find.text('Séparer les factures'), 120, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Séparer les factures'));
    await settle(t);
    expect(t.takeException(), isNull);
  });
}
