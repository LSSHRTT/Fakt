import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';

import 'app.dart';
import 'core/theme/theme_controller.dart';
import 'core/config/supabase_client.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/push_token_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Le serveur vérifie les reçus iOS via verifyReceipt (format StoreKit 1).
  // Depuis in_app_purchase 3.2, StoreKit 2 est le défaut et fournit un jeton
  // JWS que verifyReceipt rejette (statut Apple 21002 « reçu malformé »).
  // À appeler AVANT le premier accès à InAppPurchase.instance (enregistrement
  // paresseux du plugin).
  if (Platform.isIOS) {
    // ignore: deprecated_member_use — délibéré tant que le serveur parle verifyReceipt
    await InAppPurchaseStoreKitPlatform.enableStoreKit1();
  }
  await ThemeController.instance.load();
  await initSupabase();
  await PushTokenService.instance.init(); // pont APNs iOS, no-op Android v1
  await NotificationService.instance.init(); // plugin + fuseau local
  await PushTokenService.instance
      .refresh(); // refresh/sync best-effort au démarrage
  runApp(const ProviderScope(child: FaktApp()));
}
