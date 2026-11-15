// Tests du lancement : le splash couvre le premier frame puis s'efface.
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/boot/presentation/boot_splash.dart';

void main() {
  testWidgets('le lancement laisse place à l\'application', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FaktBoot(
          holdFor: Duration(milliseconds: 20),
          child: Scaffold(body: Text('application')),
        ),
      ),
    );

    // Pendant le lancement, la marque est affichée et l'app est dessous.
    expect(find.byType(FaktSplash), findsOneWidget);
    expect(find.textContaining('SCAN'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.byType(FaktSplash), findsNothing);
    expect(find.text('application'), findsOneWidget);
  });
}
