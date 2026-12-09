import 'package:fakt/screens/notification_offer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('proposition : explique avant de demander, et peut être reportée', (t) async {
    await t.binding.setSurfaceSize(const Size(430, 900));
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: NotificationOfferSheet(isPremium: false))));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Ne rate plus une hausse de prix'), findsOneWidget);
    expect(find.text('Activer les notifications'), findsOneWidget);
    expect(find.text('Plus tard'), findsOneWidget);
    // Aucune offre commerciale avant que l'utilisateur ait accepté les notifications.
    expect(find.textContaining('Premium'), findsNothing);
  });
}
