import 'package:fakt/models.dart';
import 'package:fakt/screens/analysis_screen.dart';
import 'package:fakt/theme.dart';
import 'package:fakt/ui/app_icons.dart';
import 'package:fakt/ui/verdict_cards.dart';
import 'package:fakt/verdict.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bill = Bill(id: 'e', category: 'electricite', provider: 'EDF', total: 158, kwh: 640, periodStart: '2026-09-01', periodEnd: '2026-11-01');

List<(String, String, FactTone)> _rows(List<FactRow> rows) => [for (final r in rows) (r.label, r.value.replaceAll('\u00a0', ' '), r.tone)];

void main() {
  test('« Ce que je lis » : une coche par valeur trouvée, le manque dit où chercher', () {
    expect(_rows(readingRows(_bill, pages: 1)), [
      ('Fournisseur', 'EDF', FactTone.read),
      ('Total TTC', '158,00 €', FactTone.read),
      ('Consommation', '640 kWh', FactTone.read),
      ('Période', '2 mois', FactTone.read),
      ('Puissance', 'pas sur cette page', FactTone.missing),
      ('Option', 'pas sur cette page', FactTone.missing),
    ]);
    expect(_rows(readingRows(_bill, pages: 3)).last, ('Option', 'pas sur ces pages', FactTone.missing));
  });

  test('ce que la lecture seule ne permet pas de dire n’est pas annoncé manquant', () {
    const box = Bill(id: 'b', category: 'telecom_internet', provider: 'Free', planName: 'Freebox Pop', monthly: 39.99);
    expect(_rows(readingRows(box, pages: 1)), [
      ('Fournisseur', 'Free', FactTone.read), ('Prix par mois', '39,99 €', FactTone.read), ('Offre', 'Freebox Pop', FactTone.read),
    ]);
    const unknown = Bill(id: 'x', category: 'telecom_mobile');
    expect(_rows(readingRows(unknown, pages: 1)), [
      ('Fournisseur', 'pas sur cette page', FactTone.missing), ('Prix par mois', 'pas sur cette page', FactTone.missing),
    ]);
  });

  testWidgets('pendant l’analyse : les étapes, puis ce qui a été lu', (t) async {
    t.view.physicalSize = const Size(375, 667) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final image = await t.runAsync(() => rootBundle.load('assets/icon/logo_mark.png'));
    Future<void> show(int step, {int count = 1, double scale = 1}) async {
      final page = image!.buffer.asUint8List();
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(size: const Size(375, 667), disableAnimations: true, textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: ScanProgress(key: UniqueKey(), pages: List.filled(count, page), step: step, bill: step >= 2 ? _bill : null)),
        ),
      ));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
    }

    await show(1);
    expect(find.text('Lecture de la facture'), findsOneWidget);
    expect(find.text('Ce que je lis'), findsNothing);
    await show(1, count: 3);
    expect(find.text('Lecture de 3 pages'), findsOneWidget);
    expect(find.text('3 pages'), findsOneWidget);
    await show(2);
    expect(find.text('Lecture de la facture'), findsNothing);
    expect(find.text('Ce que je lis'), findsOneWidget);
    final read = find.descendant(of: find.byType(ReadingCard), matching: find.byType(AppIcon));
    expect([for (final e in t.widgetList<AppIcon>(read)) (e.icon == AppIcons.checkCircle, e.color)], [
      for (var i = 0; i < 4; i++) (true, AppColors.green),
      for (var i = 0; i < 2; i++) (false, AppColors.gold),
    ]);
    expect(find.text('pas sur cette page'), findsNWidgets(2));
    await show(2, count: 3, scale: 2);
    expect(find.text('pas sur ces pages'), findsNWidgets(2));
  });
}
