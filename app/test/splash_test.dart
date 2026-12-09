import 'package:fakt/screens/auth_gate.dart';
import 'package:fakt/theme.dart';
import 'package:fakt/ui/motion.dart';
import 'package:fakt/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _progressOpacity(WidgetTester t) =>
    t.widget<AnimatedOpacity>(find.byKey(const ValueKey('splash-progress'))).opacity;

void main() {
  testWidgets('écran de chargement : logo seul, raccord avec le lancement iOS, sans anneaux', (t) async {
    await t.pumpWidget(const MaterialApp(home: SplashView()));
    await t.pump(const Duration(milliseconds: 100));

    // Même logo, même taille que l'écran natif (tool/prepare_ios.sh).
    final logo = t.widget<AppLogo>(find.byType(AppLogo));
    expect(logo.size, 96);
    expect(t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, AppColors.background);
    // Plus de cercle autour du logo.
    expect(find.byType(PulseRings), findsNothing);
    // Pas de barre de chargement si l'app démarre vite.
    expect(_progressOpacity(t), 0);

    await t.pump(SplashView.slowAfter);
    await t.pump(const Duration(milliseconds: 100));
    expect(_progressOpacity(t), 1);

    // Démonte l'écran : coupe le minuteur et les animations en boucle.
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('écran de chargement : logo immobile si les animations sont réduites', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: MediaQuery(data: MediaQueryData(disableAnimations: true), child: SplashView()),
    ));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(Floating), findsNothing);
    expect(find.byType(AppLogo), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
