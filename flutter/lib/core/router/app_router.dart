import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/account/data/account_repository.dart';
import '../../features/account/data/export_repository.dart';
import '../../features/account/presentation/settings_screen.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/premium/presentation/paywall_screen.dart';
import '../../features/scan/presentation/scan_screen.dart';
import '../../features/history/presentation/history_screen.dart';

/// Routeur avec redirection selon l'état d'authentification ET la complétude
/// du profil (code postal requis pour la comparaison marché).
GoRouter buildRouter() {
  final auth = AuthRepository();
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthListenable(),
    redirect: (context, state) async {
      final loggedIn = Supabase.instance.client.auth.currentSession != null;
      final loc = state.matchedLocation;

      // Non connecté : tout vers /login.
      if (!loggedIn) return loc == '/login' ? null : '/login';

      // Connecté mais sur /login : sortir.
      if (loc == '/login') return '/';

      // Connecté : exiger un profil complet avant d'accéder à l'app.
      final hasProfile = await auth.hasProfile();
      if (!hasProfile && loc != '/onboarding') return '/onboarding';
      if (hasProfile && loc == '/onboarding') return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/scan', builder: (_, __) => const ScanScreen()),
      GoRoute(path: '/history', builder: (_, __) => const HistoryScreen()),
      GoRoute(
        path: '/settings',
        builder: (context, __) {
          final account = AccountRepository();
          final export = ExportRepository();
          // signOut/deleteAccount déclenchent un changement d'état auth -> le
          // redirect ci-dessus ramène automatiquement vers /login.
          return SettingsScreen(
            email: account.email,
            onSignOut: account.signOut,
            onDeleteAccount: account.deleteAccount,
            onExportData: export.exportMyData,
            onPremium: () => context.push('/premium'),
          );
        },
      ),
      GoRoute(
        path: '/premium',
        builder: (context, __) => PaywallScreen(
          onSubscribe: (plan) async {
            // TODO: brancher in_app_purchase / RevenueCat. Démo pour l'instant.
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Premium bientôt disponible — merci de ton intérêt !')),
            );
          },
        ),
      ),
    ],
  );
}

/// Rafraîchit le routeur quand l'auth change.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable() {
    Supabase.instance.client.auth.onAuthStateChange.listen((_) => notifyListeners());
  }
}
