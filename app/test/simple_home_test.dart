import 'dart:async';
import 'dart:convert';

import 'package:fakt/models.dart';
import 'package:fakt/screens/account_screen.dart';
import 'package:fakt/screens/history_tab.dart';
import 'package:fakt/screens/home_shell.dart';
import 'package:fakt/screens/home_tab.dart';
import 'package:fakt/services/bill_service.dart';
import 'package:fakt/theme.dart';
import 'package:fakt/ui/app_icons.dart';
import 'package:fakt/ui/fete.dart';
import 'package:fakt/ui/liquid_glass.dart';
import 'package:fakt/ui/mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

String day(int offset) => DateTime.now().add(Duration(days: offset)).toIso8601String().substring(0, 10);

Bill bill(
  String id,
  String category,
  String provider, {
  double? monthly,
  int age = 1,
  String? end,
  String? issued,
  String currency = 'EUR',
}) => Bill(
  id: id,
  category: category,
  provider: provider,
  total: monthly ?? 90,
  monthly: monthly,
  currency: currency,
  issueDate: issued,
  engagementEnd: end,
  createdAt: DateTime.now().subtract(Duration(days: age)),
);

const _profile = {'id': '00000000-0000-0000-0000-000000000001', 'full_name': 'Léa', 'postal_code': '33000', 'savings_goal': null, 'is_premium': false};
final _rows = [
  for (final (id, category, name, price) in [('a', 'telecom_mobile', 'Orange', 24.99), ('d', 'assurance_auto', 'MAAF', 62.4)])
    {
      'id': id, 'category': category, 'provider_raw_name': name, 'currency': 'EUR', 'total_amount_incl_tax': price,
      'subscription_monthly': price, 'created_at': '2026-12-20T10:00:00Z', 'raw_extraction': <String, dynamic>{},
    },
];

/// Une session fictive : aucun appel ne part sur le réseau.
Future<void> signIn() async {
  SharedPreferences.setMockInitialValues({});
  await Supabase.initialize(
    url: 'http://localhost:9',
    publishableKey: 'x',
    debug: false,
    httpClient: MockClient((r) async => http.Response(
          jsonEncode(switch (r.url.pathSegments.last) {
            'profiles' => r.headers.toString().contains('pgrst.object') ? _profile : [_profile],
            'bills' => _rows,
            'savings_actions' => [
              {'bill_id': 'a', 'estimated_savings': 180},
            ],
            _ => <Object>[],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8', 'content-range': '0-0/1'},
          request: r,
        )),
    authOptions: const FlutterAuthClientOptions(
      localStorage: EmptyLocalStorage(),
      autoRefreshToken: false,
      detectSessionInUri: false,
    ),
  );
}

Future<void> openSession() async {
  const id = '00000000-0000-0000-0000-000000000001';
  final user = {
    'id': id,
    'aud': 'authenticated',
    'email': 'lea@exemple.fr',
    'app_metadata': <String, dynamic>{},
    'user_metadata': <String, dynamic>{},
    'created_at': '2026-10-01T00:00:00Z',
  };
  String b64(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 86400;
  await Supabase.instance.client.auth.recoverSession(
    jsonEncode({
      'access_token': '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': id, 'exp': exp})}.${b64('x')}',
      'refresh_token': 'r',
      'token_type': 'bearer',
      'expires_in': 86400,
      'expires_at': exp,
      'user': user,
    }),
  );
}

void main() {
  setUpAll(signIn);
  // Un test se déconnecte : chacun repart avec sa session.
  setUp(openSession);

  final mobile = bill('a', 'telecom_mobile', 'Orange', monthly: 24.99);
  final box = bill('c', 'telecom_internet', 'Free', monthly: 39.99, age: 20);
  final car = bill('d', 'assurance_auto', 'MAAF', monthly: 62.4, age: 40);
  final five = Dashboard(
    bills: [car, box, mobile],
    savings: const {'a': 180, 'c': 144},
    usage: const ScanUsage.free(1),
  );

  late List<String> taps;
  late ValueNotifier<bool> hidden;
  setUp(() {
    taps = [];
    hidden = ValueNotifier(false);
  });

  Future<void> show(WidgetTester t, Widget child, {Size size = const Size(393, 852), double scale = 1}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: true, textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: child),
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
  }

  Widget home(Dashboard d, {Map<String, dynamic> profile = const {'full_name': 'Léa'}}) => HomeTab(
    data: Future.value(d),
    profile: Future.value(profile),
    hidden: hidden,
    onRefresh: () async {},
    onScan: () => taps.add('scan'),
    onOpenBill: (b) => taps.add('bill ${b.id}'),
    onOpenAccount: () => taps.add('compte'),
    onOpenPlans: () => taps.add('abonnements'),
    onSearch: () => taps.add('recherche'),
    onGoPremium: () => taps.add('premium'),
  );
  Widget list(Dashboard d) => HistoryTab(
    data: Future.value(d),
    onRefresh: () async {},
    onScan: () => taps.add('scan'),
    onOpenBill: (b) => taps.add('bill ${b.id}'),
    onDeleteBill: (b) => taps.add('supprimer ${b.id}'),
    onOpenPlans: () => taps.add('abonnements'),
    hidden: hidden,
  );
  double y(WidgetTester t, String text) => t.getTopLeft(find.text(text)).dy;

  group('accueil', () {
    testWidgets('la somme à récupérer, puis la facture qui rapporte le plus', (t) async {
      await show(t, home(five));
      expect(find.text('Tu peux récupérer'), findsOneWidget);
      expect(find.text(euros(324, decimals: 0)), findsOneWidget);
      expect(find.text('par an, soit ${euros(27, decimals: 0)} par mois'), findsOneWidget);
      expect(find.text('Estimation sur 3 factures'), findsOneWidget);
      expect(find.text('Commence par celle-ci'), findsOneWidget);
      expect(find.text('Orange'), findsOneWidget);
      expect(find.text('Free'), findsNothing, reason: 'une seule facture à la fois');
      await t.tap(find.text('Voir l’offre moins chère'));
      await t.tap(find.text('Chercher une offre sans facture'));
      expect(taps, ['bill a', 'recherche']);
      expect(find.textContaining('gratuite'), findsNothing, reason: 'le compteur attend la feuille de scan');
    });

    testWidgets('première ouverture : une seule action principale', (t) async {
      await show(t, home(const Dashboard(bills: [], savings: {}, usage: ScanUsage.free(0))));
      expect(find.text('Combien tu paies en trop ?'), findsOneWidget);
      expect(find.text('3 analyses gratuites ce mois-ci'), findsOneWidget);
      await t.tap(find.text('Scanner ma première facture'));
      await t.tap(find.text('Je n’ai pas de facture sous la main'));
      expect(taps, ['scan', 'recherche']);
      expect(find.text('Chercher une offre sans facture'), findsNothing, reason: 'une seule entrée vers la recherche');
      expect(find.byIcon(Icons.visibility_outlined), findsNothing);
    });

    testWidgets('aucune économie : on le dit, et la dernière facture reste à portée', (t) async {
      await show(t, home(Dashboard(bills: [mobile, car], savings: const {})));
      expect(find.text('Rien de moins cher trouvé'), findsOneWidget);
      expect(find.text('Ta dernière facture'), findsOneWidget);
      expect(find.text('Commence par celle-ci'), findsNothing);
      await t.tap(find.text('Orange'));
      expect(taps, ['bill a']);
    });

    testWidgets('masquer les montants les cache partout', (t) async {
      await show(t, home(five));
      await t.tap(find.byIcon(Icons.visibility_outlined));
      await t.pump();
      expect(find.textContaining('€'), findsNothing);
      expect(find.text('Voir l’offre moins chère'), findsOneWidget);
      await show(t, list(five));
      expect(find.textContaining('€'), findsNothing, reason: 'l’onglet Factures suit l’accueil');
    });

    testWidgets('une hausse passe avant une fin d’engagement, et une seule ligne s’affiche', (t) async {
      final before = bill('o', 'electricite', 'EDF', monthly: 70, issued: day(-60), age: 60);
      final after = bill('n', 'electricite', 'EDF', monthly: 74, issued: day(-2), age: 1);
      final ending = bill('f', 'telecom_mobile', 'SFR', monthly: 20, end: day(20));
      await show(t, home(Dashboard(bills: [after, before, ending], savings: const {})));
      expect(find.text('EDF a augmenté'), findsOneWidget);
      expect(find.text('+${euros(4, decimals: 0)} par mois depuis la dernière facture'), findsOneWidget);
      expect(find.textContaining('engagement'), findsNothing);
      await t.tap(find.text('EDF a augmenté'));
      expect(taps, ['abonnements']);

      await show(t, home(Dashboard(bills: [ending], savings: const {})));
      expect(find.text('Fin d’engagement SFR'), findsOneWidget);
      await show(
        t,
        home(
          Dashboard(
            bills: [bill('f', 'telecom_mobile', 'SFR', monthly: 20, end: day(200))],
            savings: const {},
          ),
        ),
      );
      expect(find.textContaining('engagement'), findsNothing, reason: 'trop loin pour prévenir');
    });

    testWidgets('« déjà récupéré » apparaît après un vrai changement de fournisseur', (t) async {
      final old = bill('x', 'telecom_mobile', 'SFR', monthly: 32.49, age: 90);
      await show(t, home(Dashboard(bills: [mobile, old], savings: const {'a': 60})));
      expect(find.text('Déjà récupéré : ${euros(90, decimals: 0)}/an'), findsOneWidget);
    });

    testWidgets('les analyses s’affichent quand il n’en reste presque plus', (t) async {
      await show(t, home(Dashboard(bills: [mobile], savings: const {}, usage: const ScanUsage.free(2))));
      expect(find.textContaining('1 analyse gratuite'), findsOneWidget);
      await t.tap(find.textContaining('1 analyse gratuite'));
      expect(taps, ['premium']);
      await show(t, home(Dashboard(bills: [mobile], savings: const {}, usage: const ScanUsage.free(3))));
      expect(find.textContaining('Analyses du mois épuisées'), findsOneWidget);
      await show(t, home(Dashboard(bills: [mobile], savings: const {}, usage: const ScanUsage.premium(40))));
      expect(find.textContaining('nalyse'), findsNothing);
    });

    testWidgets('petit iPhone et texte doublé : rien ne déborde', (t) async {
      for (final d in [
        five,
        const Dashboard(bills: [], savings: {}, usage: ScanUsage.free(0)),
        Dashboard(bills: [car], savings: const {}),
      ]) {
        await show(t, home(d), size: const Size(320, 568), scale: 2);
      }
    });

    void le(DateTime date) {
      final avant = Fete.horloge;
      Fete.horloge = () => date;
      addTearDown(() => Fete.horloge = avant);
    }

    String costume(WidgetTester t) =>
        (t.widget<Image>(find.descendant(of: find.byType(Mascot), matching: find.byType(Image))).image as AssetImage).assetName;

    testWidgets('à Noël : bonjour de fête, neige sur la carte et Fakto en bonnet', (t) async {
      le(DateTime(2026, 12, 25, 9));
      await show(t, home(five));
      expect(find.textContaining('Joyeux Noël Léa'), findsOneWidget);
      expect(find.byType(NeigePosee), findsOneWidget);
      expect(costume(t), 'assets/mascot/noel_happy.png');
      expect(find.text(euros(324, decimals: 0)), findsOneWidget, reason: 'la décoration ne cache pas le montant');
    });

    testWidgets('au Nouvel An : bonne année', (t) async {
      le(DateTime(2027, 1, 1, 9));
      await show(t, home(five));
      expect(find.textContaining('Bonne année Léa'), findsOneWidget);
    });

    testWidgets('le reste de l’année : aucune décoration', (t) async {
      le(DateTime(2027, 1, 7, 9));
      await show(t, home(five));
      expect(find.textContaining('Bonne année'), findsNothing);
      expect(find.text('Prêt à faire baisser tes factures ?'), findsOneWidget);
      expect(find.byType(NeigePosee), findsNothing);
      expect(find.byType(Sapin), findsNothing);
    });

    testWidgets('l’objectif choisi reste affiché pendant les fêtes', (t) async {
      le(DateTime(2026, 12, 25, 9));
      await show(t, home(five, profile: const {'full_name': 'Léa', 'savings_goal': 'vacances'}));
      expect(find.textContaining('Objectif'), findsOneWidget);
    });

    testWidgets('fêtes, petit iPhone, texte doublé et prénom long : rien ne déborde', (t) async {
      le(DateTime(2026, 12, 25, 9));
      for (final d in [five, const Dashboard(bills: [], savings: {}, usage: ScanUsage.free(0))]) {
        await show(t, home(d, profile: const {'full_name': 'Marie-Alexandrine'}), size: const Size(320, 568), scale: 2);
        expect(find.textContaining('Marie-Alexandrine'), findsOneWidget);
      }
    });

    testWidgets('une panne propose de réessayer, sans inventer de chiffre', (t) async {
      final failed = Completer<Dashboard>();
      final view = HomeTab(
        data: failed.future,
        profile: Future.value(null),
        hidden: hidden,
        onRefresh: () async => taps.add('recharger'),
        onScan: () {},
        onOpenBill: (_) {},
        onOpenAccount: () {},
        onOpenPlans: () {},
        onSearch: () {},
        onGoPremium: () {},
      );
      await show(t, view);
      failed.completeError(const UserFacingError('Pas de réseau.', kind: ProblemKind.offline));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('€'), findsNothing);
      await t.tap(find.text('Réessayer'));
      expect(taps, ['recharger']);
    });
  });

  group('factures', () {
    testWidgets('celles qui peuvent baisser d’abord, de la plus grosse économie à la plus petite', (t) async {
      await show(t, list(five));
      expect(find.text('Peuvent baisser'), findsOneWidget);
      expect(find.text('${euros(324, decimals: 0)} par an'), findsOneWidget);
      expect(y(t, 'Orange'), lessThan(y(t, 'Free')));
      expect(y(t, 'Free'), lessThan(y(t, 'Autres factures')));
      expect(y(t, 'Autres factures'), lessThan(y(t, 'MAAF')));
      expect(find.text('Toutes'), findsNothing, reason: 'pas de filtres pour 3 factures');
      await t.tap(find.text('Abonnements et échéances'));
      await t.tap(find.text('MAAF'));
      expect(taps, ['abonnements', 'bill d']);
    });

    testWidgets('un ancien mois du même contrat ne promet pas une deuxième économie', (t) async {
      final older = bill('a0', 'telecom_mobile', 'Orange', monthly: 24.99, age: 35);
      await show(t, list(Dashboard(bills: [mobile, older], savings: const {'a': 180, 'a0': 180})));
      expect(find.text('−${euros(180, decimals: 0)}/an'), findsOneWidget);
      expect(find.text('Autres factures'), findsOneWidget);
    });

    testWidgets('beaucoup de factures : les filtres et les mois reviennent', (t) async {
      final many = [for (var i = 0; i < 9; i++) bill('m$i', i.isEven ? 'eau' : 'banque', 'Marque $i', age: i * 20)];
      await show(
        t,
        list(Dashboard(bills: many, savings: const {})),
        size: const Size(393, 2400),
      );
      expect(find.text('Toutes'), findsOneWidget);
      expect(find.text('Marque 1'), findsOneWidget);
      await t.tap(find.text('Eau').first);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Marque 1'), findsNothing);
      expect(find.text('Marque 2'), findsOneWidget);
    });

    testWidgets('« Déjà récupéré » ouvre le détail avant / après', (t) async {
      final old = bill('x', 'telecom_mobile', 'SFR', monthly: 32.49, age: 90);
      await show(t, list(Dashboard(bills: [mobile, old], savings: const {})));
      await t.tap(find.text('Déjà récupéré'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('SFR → Orange'), findsOneWidget);
    });

    testWidgets('glisser supprime ; liste vide : une seule action', (t) async {
      final gone = <String>{};
      final data = Future.value(Dashboard(bills: five.bills, savings: five.savings, hidden: gone));
      await show(
        t,
        StatefulBuilder(
          builder: (context, update) => HistoryTab(
            data: data,
            hidden: hidden,
            onRefresh: () async {},
            onScan: () {},
            onOpenBill: (_) {},
            onOpenPlans: () {},
            onDeleteBill: (b) => update(() => gone.add(b.id)),
          ),
        ),
      );
      await t.drag(find.text('Orange'), const Offset(-500, 0));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(t.takeException(), isNull);
      expect(find.text('Orange'), findsNothing);
      expect(find.text('${euros(144, decimals: 0)} par an'), findsOneWidget, reason: 'le total suit la suppression');
      await show(t, list(const Dashboard(bills: [], savings: {})));
      expect(find.text('Abonnements et échéances'), findsNothing);
      expect(find.text('Scanner ma première facture'), findsOneWidget);
    });

    testWidgets('petit iPhone et texte doublé : rien ne déborde', (t) async {
      await show(t, list(five), size: const Size(320, 568), scale: 2);
    });
  });

  testWidgets('compte : ouvert par-dessus l’accueil, avec la série et un retour', (t) async {
    await show(
      t,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AccountScreen(
                data: Future.value(five),
                onGoPremium: () async => false,
                onScan: () => taps.add('scan'),
              ),
            ),
          ),
          child: const Text('ouvrir'),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(t.takeException(), isNull);
    }

    await t.tap(find.text('ouvrir'));
    await settle();
    expect(find.text('Compte'), findsOneWidget);
    expect(find.textContaining('joker'), findsOneWidget);
    await t.tap(find.byType(GlassIconButton));
    await settle();
    expect(find.text('Compte'), findsNothing);

    // Se déconnecter ferme l'écran : la connexion ne reste pas cachée dessous.
    await t.tap(find.text('ouvrir'));
    await settle();
    await t.scrollUntilVisible(find.text('Se déconnecter'), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Se déconnecter'));
    await settle();
    expect(find.text('Compte'), findsNothing);
  });

  testWidgets('barre : trois entrées, le scan porte son nom', (t) async {
    for (final scale in [1.0, 2.0]) {
      await show(
        t,
        Align(
          alignment: Alignment.bottomCenter,
          child: GlassTabBar(
            index: 0,
            onChanged: (i) => taps.add('onglet $i'),
            tabs: const [
              GlassTab(icon: AppIcons.home, label: 'Accueil'),
              GlassTab(icon: AppIcons.bills, label: 'Factures'),
            ],
            onScan: () => taps.add('scan'),
          ),
        ),
        size: const Size(320, 568),
        scale: scale,
      );
    }
    await t.tap(find.text('Scanner'));
    await t.tap(find.text('Factures'));
    expect(taps, ['scan', 'onglet 1']);
  });

  testWidgets('la vraie app : accueil, factures, abonnements, compte et scan s’enchaînent', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(t.takeException(), isNull);
    }

    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
      home: const HomeShell(),
    ));
    await settle();
    expect(find.text('Commence par celle-ci'), findsOneWidget);
    expect(find.textContaining('Léa'), findsOneWidget);

    // Masquer sur l'accueil vaut pour toute l'app.
    await t.tap(find.byIcon(Icons.visibility_outlined));
    await settle();
    await t.tap(find.text('Factures'));
    await settle();
    expect(find.text('Peuvent baisser'), findsOneWidget);
    expect(find.textContaining('€'), findsNothing);
    await t.tap(find.text('Abonnements et échéances'));
    await settle();
    expect(find.text('Afficher les montants'), findsOneWidget);
    await t.pageBack();
    await settle();

    await t.tap(find.text('Accueil'));
    await settle();
    await t.tap(find.text('L'));
    await settle();
    expect(find.text('Compte'), findsOneWidget);
    expect(find.text('lea@exemple.fr'), findsOneWidget);
    await t.tap(find.byType(GlassIconButton));
    await settle();

    await t.tap(find.text('Scanner'));
    await settle();
    expect(find.text('Prendre en photo'), findsOneWidget);
    expect(find.textContaining('demande-lui son accord'), findsNothing, reason: 'ce n’est plus le premier scan');
    expect(find.text('Il te reste 2 analyses gratuites ce mois-ci'), findsOneWidget);
  });
}
