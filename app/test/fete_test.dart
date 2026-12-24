import 'package:fakt/ui/fete.dart';
import 'package:fakt/ui/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void le(DateTime date) {
    final avant = Fete.horloge;
    Fete.horloge = () => date;
    addTearDown(() => Fete.horloge = avant);
  }

  test('s’allume le 1er décembre et s’éteint après le 6 janvier', () {
    expect(Fete.du(DateTime(2026, 11, 30, 23, 59)), isNull);
    expect(Fete.du(DateTime(2026, 12, 1)), Fete.noel);
    expect(Fete.du(DateTime(2026, 12, 26, 23, 59)), Fete.noel);
    expect(Fete.du(DateTime(2026, 12, 27)), Fete.finAnnee);
    expect(Fete.du(DateTime(2026, 12, 31, 23, 59)), Fete.finAnnee);
    expect(Fete.du(DateTime(2027, 1, 1)), Fete.nouvelAn);
    expect(Fete.du(DateTime(2027, 1, 6, 23, 59)), Fete.nouvelAn);
    expect(Fete.du(DateTime(2027, 1, 7)), isNull);
    expect(Fete.du(DateTime(2031, 12, 24)), Fete.noel, reason: 'chaque année');
  });

  test('le bonjour de fête ne sort que les jours de fête', () {
    final attendu = {
      DateTime(2026, 12, 23): null,
      DateTime(2026, 12, 24): 'Joyeux Noël',
      DateTime(2026, 12, 26): 'Joyeux Noël',
      DateTime(2026, 12, 27): null,
      DateTime(2026, 12, 31): null,
      DateTime(2027, 1, 1): 'Bonne année',
      DateTime(2027, 1, 6): 'Bonne année',
      DateTime(2027, 1, 7): null,
    };
    for (final MapEntry(key: date, value: texte) in attendu.entries) {
      le(date);
      expect(Fete.bonjour, texte, reason: '$date');
    }
  });

  Future<void> fond(WidgetTester t, {bool fige = false}) => t.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: fige),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: AuroraBackground(child: SizedBox.expand()),
      ),
    ),
  );

  testWidgets('il neige pendant les fêtes, et seulement là', (t) async {
    le(DateTime(2026, 12, 10));
    await fond(t);
    expect(find.byType(Neige), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    Fete.horloge = () => DateTime(2027, 2, 10);
    await fond(t);
    expect(find.byType(Neige), findsNothing);
  });

  testWidgets('« Réduire les animations » : la neige ne tombe plus', (t) async {
    le(DateTime(2026, 12, 10));
    await fond(t, fige: true);
    await t.pump(const Duration(seconds: 1));
    final temps = t.widget<Neige>(find.byType(Neige)).temps;
    final avant = temps.value;
    await t.pump(const Duration(seconds: 2));
    expect(temps.value, avant);
  });
}
