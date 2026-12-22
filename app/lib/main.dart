import 'dart:async';

import 'services/analytics.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/auth_gate.dart';
import 'theme.dart';
import 'widgets.dart';
import 'ui/mascot.dart';

/// Démarrage volontairement minimal : une seule étape (Supabase), bornée dans
/// le temps. Aucune erreur ne peut laisser un écran noir ou figé : tout
/// problème s'affiche en clair.
Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // En release, Flutter remplace un écran qui plante par un rectangle sombre :
    // on affiche l'erreur à la place.
    ErrorWidget.builder = (details) => ErrorPanel(message: details.exceptionAsString());

    if (!AppConfig.isValid) {
      runApp(const StartupProblemApp(
        message: 'Configuration Supabase absente du build (SUPABASE_URL / SUPABASE_ANON_KEY).',
      ));
      return;
    }

    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: AppConfig.supabaseAnonKey,
      ).timeout(const Duration(seconds: 15));
    } catch (e) {
      runApp(StartupProblemApp(message: e.toString()));
      return;
    }

    Analytics.log('app_open');
    Analytics.log('app_open');
    runApp(const MyFaktApp());
  }, (error, stack) {
    debugPrint('Erreur non gérée : $error\n$stack');
  });
}

class MyFaktApp extends StatelessWidget {
  const MyFaktApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyFakt',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const AuthGate(),
    );
  }
}

/// Écran affiché si l'app ne peut pas démarrer.
class StartupProblemApp extends StatelessWidget {
  const StartupProblemApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Mascot(mood: MascotMood.sad, size: 72),
                const SizedBox(height: 20),
                const Text(
                  'MyFakt n’a pas pu démarrer',
                  style: TextStyle(fontSize: 22, letterSpacing: -1.0, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Vérifie ta connexion, puis ferme et rouvre l’app.',
                  style: TextStyle(fontSize: 15, color: AppColors.muted, height: 1.4),
                ),
                const SizedBox(height: 24),
                Text(
                  message.length > 300 ? '${message.substring(0, 300)}…' : message,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
