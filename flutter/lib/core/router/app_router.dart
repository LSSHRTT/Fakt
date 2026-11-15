import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:fakt/core/theme/app_theme.dart' show AppMotion;
import 'package:fakt/features/auth/data/auth_repository.dart';
import 'package:fakt/features/auth/presentation/login_screen.dart';
import 'package:fakt/features/auth/presentation/onboarding_screen.dart';
import 'package:fakt/features/account/presentation/notification_settings_screen.dart';
import 'package:fakt/core/billing/billing_service.dart';
import 'package:fakt/core/widgets/error_screen.dart';
import 'package:fakt/features/premium/presentation/paywall_screen.dart';
import 'package:fakt/features/price_watch/presentation/price_alerts_screen.dart';
import 'package:fakt/features/referral/presentation/referral_screen.dart';
import 'package:fakt/features/scan/presentation/scan_screen.dart';
import 'package:fakt/features/shell/presentation/main_shell.dart';
import 'package:fakt/features/stock/presentation/stock_scan_screen.dart';

/// Routeur avec redirection selon l'état d'authentification ET la complétude
/// du profil (code postal requis pour la comparaison marché).
///
/// Toutes les routes passent par `pageBuilder` + `CustomTransitionPage` :
/// fade-through partagé pour la navigation dans l'app, slide-up modal
/// (translateY 8% + fade) pour /login et /onboarding.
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
      // Écrans d'ouverture : présentés comme une feuche modale (slide-up).
      GoRoute(
        path: '/login',
        pageBuilder: (_, __) => _slideUpModal(const LoginScreen()),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (_, __) => _slideUpModal(const OnboardingScreen()),
      ),
      // Coque à onglets : Accueil · Budget · Factures · Profil (MainShell).
      GoRoute(
        path: '/',
        pageBuilder: (_, __) => _fadeThrough(const MainShell()),
      ),
      GoRoute(
        path: '/scan',
        // Le choix de la source (caméra OU import PDF/photo enregistrée) se
        // présente D'ABORD — la caméra ne s'ouvre qu'au choix « Scanner ».
        pageBuilder: (_, __) => _fadeThrough(const ScanScreen()),
      ),
      GoRoute(
        path: '/stock-scan',
        pageBuilder: (_, __) => _fadeThrough(const StockScanScreen()),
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

/// Transition « push » de Fakt : l'écran entrant monte de 4 % en fondu, comme
/// une page qu'on pose sur une pile ; l'écran sortant recule (6 % de largeur,
/// fondu à 55 %) pour donner la profondeur. Durée 380 ms, easeOutCubic.
/// Aucune animation si « Réduire les animations » est actif.
CustomTransitionPage<void> _fadeThrough(Widget child) {
  return CustomTransitionPage<void>(
    child: child,
    transitionDuration: AppMotion.slow,
    reverseTransitionDuration: AppMotion.slow,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final reduce =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (reduce) return child;

      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.enter,
        reverseCurve: AppMotion.exit,
      );
      final secondaryCurved = CurvedAnimation(
        parent: secondaryAnimation,
        curve: AppMotion.enter,
        reverseCurve: AppMotion.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .035),
            end: Offset.zero,
          ).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-.06, 0),
            ).animate(secondaryCurved),
            child: FadeTransition(
              opacity: Tween<double>(
                begin: 1,
                end: .55,
              ).animate(secondaryCurved),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}

/// Présentation modale pour les écrans d'ouverture (/login, /onboarding) :
/// la feuille monte de 10 % en fondu, comme une bottom sheet plein écran.
CustomTransitionPage<void> _slideUpModal(Widget child) {
  return CustomTransitionPage<void>(
    child: child,
    transitionDuration: AppMotion.slow,
    reverseTransitionDuration: AppMotion.slow,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final reduce =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (reduce) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.enter,
        reverseCurve: AppMotion.exit,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .1),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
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
