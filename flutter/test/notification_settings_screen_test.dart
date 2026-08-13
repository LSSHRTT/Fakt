// Tests widget des réglages de notifications (contrôle utilisateur).
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fakt/core/notifications/notification_prefs.dart';
import 'package:fakt/features/account/presentation/notification_settings_screen.dart';

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(home: NotificationSettingsScreen()),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('affiche les préférences intelligentes par défaut', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Digest hebdomadaire'), findsOneWidget);
    expect(find.text('Hausses de prix'), findsOneWidget);

    final digestTile = tester.widget<SwitchListTile>(
      find.ancestor(
        of: find.text('Digest hebdomadaire'),
        matching: find.byType(SwitchListTile),
      ),
    );
    final priceTile = tester.widget<SwitchListTile>(
      find.ancestor(
        of: find.text('Hausses de prix'),
        matching: find.byType(SwitchListTile),
      ),
    );
    expect(digestTile.value, isTrue);
    expect(priceTile.value, isTrue);
    expect(find.text('Heure locale du digest'), findsNothing);
  });

  testWidgets('couper le digest persiste la préférence', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Digest hebdomadaire'));
    await tester.pumpAndSettle();

    expect(await NotificationPrefs.instance.dailyEnabled(), isFalse);
  });

  testWidgets('couper les alertes de hausse persiste la préférence', (
    tester,
  ) async {
    await _pump(tester);

    await tester.ensureVisible(find.text('Hausses de prix'));
    await tester.tap(find.text('Hausses de prix'));
    await tester.pumpAndSettle();

    expect(await NotificationPrefs.instance.alertsEnabled(), isFalse);
  });
}
