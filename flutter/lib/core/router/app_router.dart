import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:fakt/core/features/auth/data/auth_repository.dart';
import 'package:fakt/core/features/auth/presentation/login_screen.dart';
import 'package:fakt/core/features/auth/presentation/onboarding_screen.dart';
import 'package:fakt/core/features/account/presentation/notification_settings_screen.dart';
import 'package:fakt/core/billing/billing_service.dart';
import 'package:fakt/core/widgets/error_screen.dart';
import 'package:fakt/core/features/premium/presentation/paywall_screen.dart';
import 'package:fakt/core/features/price_watch/presentation/price_alerts_screen.dart';
import 'package:fakt/core/features/referral/presentation/referral_screen.dart';
import 'package:fakt/core/features/scan/presentation/scan_screen.dart';
import 'package:fakt/core/features/shell/presentation/main_shell.dart';

/// Routeur avec redirection selon l'état d'authentification ET la complétude
/// du profil (code postal requis pour la comparaison marché).
///
/// Singleton : la même instance est utilisée par `MaterialApp.router` ET par la
/// navigation déclenchée hors UI (ex. tap sur une notification → `appRouter`).
GoRouter? _routerSingleton;

/// Instance globale du routeur (pour naviguer depuis un service, ex. tap notif).
GoRouter get appRouter => buildRouter();

GoRouter buildRouter() {
  return _routerSingleton ??= _buildRouter();
}

GoRouter _buildRouter() {
  final auth = AuthRepository();
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthListenable(),
    errorBuilder: (context, state) =>
        AppErrorScreen(onRetry: () => context.go('/')),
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
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      // Coque à onglets : Accueil · Budget · Factures · Profil (MainShell, nav bar glass + Scan central).
      GoRoute(path: '/', builder: (_, __) => const MainShell()),
      GoRoute(
        path: '/scan',
        // Le choix de la source (caméra OU import PDF/photo enregistrée) se
        // présente D'ABORD — la caméra ne s'ouvre qu'au choix « Scanner ».
        pageBuilder: (_, __) => _fadeThrough(const ScanScreen()),
      ),
      GoRoute(
        path: '/parrainage',
        pageBuilder: (_, __) => _fadeThrough(const ReferralScreen()),
      ),
      GoRoute(
        path: '/alertes',
        pageBuilder: (_, __) => _fadeThrough(const PriceAlertsScreen()),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (_, __) =>
            _fadeThrough(const NotificationSettingsScreen()),
      ),
      // Paywall poussé en plein écran (depuis le nudge du résultat, p.ex.).
      GoRoute(
        path: '/premium',
        pageBuilder: (context, __) => _fadeThrough(
          PaywallScreen(
            onSubscribe: (plan) async {
              await BillingService.instance.buy(plan);
            },
            onRestore: BillingService.instance.restore,
          ),
        ),
      ),
    ],
  );
}

/// Transition « fade-through » (fondu + léger zoom/glissement) pour les écrans
/// poussés — plus fluide et premium que la bascule par défaut.
CustomTransitionPage<void> _fadeThrough(Widget child) {
  return CustomTransitionPage<void>(
    child: child,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Rafraîchit le routeur quand l'auth change.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable() {
    Supabase.instance.client.auth.onAuthStateChange.listen(
      (_) => notifyListeners(),
    );
  }
}
