// Tests widget de l'Accueil — direction v6 « Nuit / Brume ».
// Exécuter : flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/widgets/fakt_ui.dart';
import 'package:fakt/core/widgets/provider_logo.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/domain/spending_summary.dart';
import 'package:fakt/features/home/presentation/home_screen.dart';

const _emptySpending = SpendingSummary(
  byCategory: [],
  totalScanned: 0,
  totalAnnualized: 0,
);

const _spending = SpendingSummary(
  byCategory: [
    CategorySpending(
      category: 'electricite',
      scannedTotal: 426,
      annualizedEstimate: 1704,
      count: 3,
      providerName: 'EDF',
    ),
    CategorySpending(
      category: 'telecom_internet',
      scannedTotal: 360,
      annualizedEstimate: 360,
      count: 12,
    ),
  ],
  totalScanned: 786,
  totalAnnualized: 2064,
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  testWidgets('accueille par le prénom et le chiffre monumental', (
    tester,
  ) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(
          247,
          12,
          spending: _emptySpending,
          firstName: 'Camille',
        ),
      ),
    );

    expect(find.text('Bonjour'), findsOneWidget);
    expect(find.text('Camille'), findsOneWidget);
    expect(find.text('Économies réalisées'), findsOneWidget);
    expect(find.byType(FaktMoneyHero), findsOneWidget);
  });

  testWidgets('le montant monumental est lisible par VoiceOver', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(247, 12, spending: _emptySpending),
      ),
    );

    expect(find.bySemanticsLabel('247,00 €'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('présente les trois repères', (tester) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        streak: 5,
        scansLeft: 2,
        summary: const DashboardSummary(247, 12, spending: _emptySpending),
      ),
    );

    expect(find.text('factures analysées'), findsOneWidget);
    expect(find.text('5 j'), findsOneWidget);
    expect(find.text('scans restants'), findsOneWidget);
    expect(find.byType(FaktRepTile), findsNWidgets(3));
  });

  testWidgets('une ligne de dépense porte la marque du fournisseur', (
    tester,
  ) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(247, 12, spending: _spending),
      ),
    );

    expect(find.text('Électricité'), findsOneWidget);
    expect(find.textContaining('EDF'), findsOneWidget);
    expect(find.byType(ProviderLogo), findsNWidgets(2));
    expect(find.text('Total annualisé'), findsOneWidget);
  });

  testWidgets('invite à scanner quand aucune dépense n\'est connue', (
    tester,
  ) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(0, 0, spending: _emptySpending),
      ),
    );

    expect(find.textContaining('Scanne ta première facture'), findsOneWidget);
  });

  testWidgets('la cloche d\'alertes ouvre le feed (badge + tap)', (tester) async {
    var opened = false;
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        onAlerts: () => opened = true,
        alertCount: 3,
      ),
    );

    expect(find.text('3'), findsOneWidget);
    final bell = find.byTooltip('Alertes');
    expect(bell, findsOneWidget);
    await tester.tap(bell);
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('affiche l\'erreur de chargement avec une relance', (
    tester,
  ) async {
    var retried = false;
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        onRefresh: () async => retried = true,
        loadFailed: true,
        loadError: 'réseau indisponible',
      ),
    );

    expect(
      find.textContaining('Impossible de charger ton relevé'),
      findsOneWidget,
    );
    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    expect(retried, isTrue);
  });

  testWidgets('préserve la mention de confidentialité en pied', (tester) async {
    await _pump(
      tester,
      HomeScreen(
        onScan: () {},
        onGoPremium: () {},
        summary: const DashboardSummary(0, 0, spending: _emptySpending),
      ),
    );

    await tester.dragUntilVisible(
      find.textContaining('chiffrées'),
      find.byType(CustomScrollView),
      const Offset(0, -200),
    );
    expect(find.textContaining('chiffrées'), findsOneWidget);
  });

  group('ProviderLogo.assetFor', () {
    test('reconnaît les marques connues, même mal nommées', () {
      expect(ProviderLogo.assetFor('EDF'), 'assets/logos/edf.png');
      expect(ProviderLogo.assetFor('Sosh'), 'assets/logos/sosh.png');
      expect(ProviderLogo.assetFor('BNP Paribas'), 'assets/logos/bnpparibas.png');
      expect(
        ProviderLogo.assetFor('TotalEnergies'),
        'assets/logos/totalenergies.png',
      );
      expect(
        ProviderLogo.assetFor('Harmonie Mutuelle'),
        'assets/logos/harmonie.png',
      );
    });

    test('ne devine rien pour un fournisseur inconnu', () {
      expect(ProviderLogo.assetFor(null), isNull);
      expect(ProviderLogo.assetFor(''), isNull);
      expect(ProviderLogo.assetFor('Régie des eaux de Trifouillis'), isNull);
    });
  });
}
