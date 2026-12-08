import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';

import 'app.dart';
import 'core/theme/theme_controller.dart';
import 'core/config/supabase_client.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/push_token_service.dart';

/// Démarrage incassable : une erreur ou une attente sans fin avant `runApp`
/// laisse l'utilisateur bloqué sur l'écran de lancement natif, sans aucun
/// message. Chaque étape est donc bornée dans le temps et rattrapée.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Le serveur vérifie les reçus iOS via verifyReceipt (format StoreKit 1).
  // Depuis in_app_purchase 3.2, StoreKit 2 est le défaut et fournit un jeton
  // JWS que verifyReceipt rejette (statut Apple 21002 « reçu malformé »).
  // À appeler AVANT le premier accès à InAppPurchase.instance (enregistrement
  // paresseux du plugin).
  if (Platform.isIOS) {
    await _bestEffort(
      'StoreKit 1',
      () async =>
          // ignore: deprecated_member_use — délibéré tant que le serveur parle verifyReceipt
          InAppPurchaseStoreKitPlatform.enableStoreKit1(),
    );
  }
  await _bestEffort('thème', ThemeController.instance.load);

  // Supabase est indispensable : sans lui, on affiche un écran d'erreur lisible
  // au lieu de rester sur le lancement.
  try {
    await initSupabase().timeout(const Duration(seconds: 15));
  } catch (error, stack) {
    debugPrint('Démarrage : Supabase indisponible — $error\n$stack');
    runApp(StartupErrorApp(error: error));
    return;
  }

  await _bestEffort(
    'push (init)',
    PushTokenService.instance.init, // pont APNs iOS, no-op Android v1
  );
  await _bestEffort(
    'notifications',
    NotificationService.instance.init, // plugin + fuseau local
  );
  await _bestEffort(
    'push (refresh)',
    PushTokenService.instance.refresh, // refresh/sync best-effort au démarrage
  );
  runApp(const ProviderScope(child: FaktApp()));
}

/// Étape non critique : au plus [timeout], et jamais bloquante.
Future<void> _bestEffort(
  String label,
  Future<void> Function() step, {
  Duration timeout = const Duration(seconds: 6),
}) async {
  try {
    await step().timeout(timeout);
  } catch (error) {
    debugPrint('Démarrage : étape « $label » ignorée — $error');
  }
}

/// Écran affiché quand l'app ne peut pas démarrer (configuration, réseau…).
/// Le message technique reste visible pour pouvoir diagnostiquer depuis une
/// simple capture d'écran ; il ne contient jamais les clés.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final details = error.toString();
    return MaterialApp(
      title: 'MyFakt',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF060B09),
        colorSchemeSeed: const Color(0xFF34D399),
      ),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 44,
                  color: Color(0xFF34D399),
                ),
                const SizedBox(height: 20),
                const Text(
                  'MyFakt n’a pas pu démarrer',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Vérifie ta connexion, puis ferme et rouvre l’app. '
                  'Si le problème continue, envoie-nous une capture de cet écran.',
                  style: TextStyle(fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 24),
                Text(
                  details.length > 300 ? '${details.substring(0, 300)}…' : details,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white54,
                    fontFamily: 'Menlo',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
