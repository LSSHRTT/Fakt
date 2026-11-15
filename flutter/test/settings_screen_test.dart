// Tests widget de l'écran Réglages (suppression de compte : exigence Apple + RGPD).
// Point critique : la suppression NE doit jamais partir sans confirmation explicite.
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/features/account/presentation/settings_screen.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('affiche l\'e-mail du compte', (tester) async {
    await _pump(tester, const SettingsScreen(email: 'user@example.com'));
    expect(find.text('user@example.com'), findsOneWidget);
  });

  testWidgets(
    'taper « Supprimer mon compte » ouvre une confirmation sans rien supprimer',
    (tester) async {
      var deleted = false;
      await _pump(
        tester,
        SettingsScreen(onDeleteAccount: () async => deleted = true),
      );

      await tester.ensureVisible(find.text('Supprimer mon compte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer mon compte'));
      await tester.pumpAndSettle();

      expect(find.text('Supprimer mon compte ?'), findsOneWidget);
      expect(deleted, isFalse, reason: 'aucune suppression avant confirmation');
    },
  );

  testWidgets('annuler la confirmation ne supprime pas', (tester) async {
    var deleted = false;
    await _pump(
      tester,
      SettingsScreen(onDeleteAccount: () async => deleted = true),
    );

    await tester.ensureVisible(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(deleted, isFalse);
    expect(find.text('Supprimer mon compte ?'), findsNothing);
  });

  testWidgets('confirmer déclenche la suppression', (tester) async {
    var deleted = false;
    await _pump(
      tester,
      SettingsScreen(onDeleteAccount: () async => deleted = true),
    );

    await tester.ensureVisible(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer définitivement'));
    await tester.pumpAndSettle();

    expect(deleted, isTrue);
  });

  testWidgets('se déconnecter déclenche le callback', (tester) async {
    var signedOut = false;
    await _pump(
      tester,
      SettingsScreen(onSignOut: () async => signedOut = true),
    );

    await tester.ensureVisible(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();

    expect(signedOut, isTrue);
  });

  testWidgets('« Passer à Premium » déclenche le callback', (tester) async {
    var premium = false;
    await _pump(tester, SettingsScreen(onPremium: () => premium = true));

    // Le bouton est en pilule, libellé en 600 (direction v6 « Nuit / Brume »).
    await tester.tap(find.text('Passer à Premium'));
    await tester.pumpAndSettle();

    expect(premium, isTrue);
  });

  testWidgets('exporter mes données déclenche le callback', (tester) async {
    var exported = false;
    await _pump(
      tester,
      SettingsScreen(onExportData: () async => exported = true),
    );

    await tester.tap(find.text('Exporter mes données'));
    await tester.pumpAndSettle();

    expect(exported, isTrue);
  });
}
