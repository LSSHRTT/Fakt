import 'dart:ui' as ui;
import 'package:fakt/models.dart';
import 'package:fakt/screens/analysis_screen.dart';
import 'package:fakt/screens/home_tab.dart';
import 'package:fakt/screens/home_shell.dart';
import 'package:fakt/theme.dart';
import 'package:fakt/ui/mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const bill = Bill(id: 'a', category: 'electricite', provider: 'Énergie', total: 94.30);
  const dashboard = Dashboard(bills: [bill], savings: {'a': 216});
  Widget frame(Widget child, {double scale = 1}) => MaterialApp(
    theme: buildTheme(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: true, textScaler: TextScaler.linear(scale)),
      child: Scaffold(body: child),
    ),
  );
  testWidgets('Fakto • le programme 3D est embarqué et charge ses quatre paramètres', (t) async {
    final program = await t.runAsync(() => ui.FragmentProgram.fromAsset('shaders/fakto.frag'));
    final shader = program!.fragmentShader();
    for (var i = 0; i < 4; i++) {
      shader.setFloat(i, 1);
    }
    shader.dispose();
  });
  testWidgets('Bilan • mois, année et confidentialité sans exposer de chiffres', (t) async {
    bool hidden = false;
    await t.pumpWidget(
      frame(
        StatefulBuilder(
          builder: (context, update) => ListView(
            children: [
              SavingsHero(
                data: dashboard,
                error: false,
                onScan: () {},
                hidden: hidden,
                onToggle: () => update(() => hidden = !hidden),
              ),
              BillTile(bill: bill, onTap: () {}, savings: 216, hideAmounts: hidden),
            ],
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.text(euros(216, decimals: 0)), findsOneWidget);
    await t.tap(find.text('Par mois'));
    await t.pump();
    expect(find.text(euros(18, decimals: 2)), findsOneWidget);
    await t.tap(find.byIcon(Icons.visibility_outlined));
    await t.pump();
    expect(find.textContaining('€'), findsNothing);
    expect(find.text('••••'), findsNWidgets(2));
    await t.tap(find.byIcon(Icons.visibility_off_outlined));
    await t.pump();
    expect(find.text(euros(94.30)), findsOneWidget);
  });
  testWidgets('Petit écran et texte agrandi • facture et étapes restent accessibles', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final image = await t.runAsync(() => rootBundle.load('assets/icon/logo_mark.png'));
    for (final step in [0, 1, 2, 3]) {
      await t.pumpWidget(
        frame(
          ScanProgress(pages: [image!.buffer.asUint8List()], step: step, bill: step >= 2 ? bill : null),
          scale: 2,
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text(euros(94.30).replaceAll(' ', '\u00a0')), step >= 2 ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('analysis-privacy-note')), findsOneWidget);
    }
    await t.pumpWidget(
      frame(
        ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SavingsHero(data: dashboard, error: false, onScan: () {}, hidden: false, onToggle: () {}),
          ],
        ),
        scale: 2,
      ),
    );
    await t.pump();
    expect(find.byType(Mascot), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
