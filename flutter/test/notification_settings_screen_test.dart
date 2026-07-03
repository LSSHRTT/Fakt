// Tests widget des réglages de notifications (contrôle utilisateur).
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fakt/core/notifications/notification_prefs.dart';
import 'package:fakt/features/account/presentation/notification_settings_screen.dart';

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: NotificationSettingsScreen()));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('affiche les interrupteurs (valeurs par défaut activées)', (tester) async {
    await _pump(tester);
    expect(find.text('Rappel quotidien'), findsOneWidget);
    expect(find.text('Alertes de hausse de prix'), findsOneWidget);
    // Deux switches, tous deux activés par défaut.
    final switches = tester.widgetList<SwitchListTile>(find.byType(SwitchListTile));
    expect(switches.length, 2);
    expect(switches.every((s) => s.value), isTrue);
    // L'heure du rappel est visible quand le rappel quotidien est actif.
    expect(find.text('Heure du rappel'), findsOneWidget);
  });

  testWidgets('couper le rappel quotidien persiste la préférence et masque l\'heure',
      (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Rappel quotidien'));
    await tester.pumpAndSettle();

    expect(await NotificationPrefs.instance.dailyEnabled(), isFalse);
    expect(find.text('Heure du rappel'), findsNothing);
  });

  testWidgets('couper les alertes persiste la préférence', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Alertes de hausse de prix'));
    await tester.pumpAndSettle();

    expect(await NotificationPrefs.instance.alertsEnabled(), isFalse);
  });
}
