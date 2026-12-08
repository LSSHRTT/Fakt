import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import 'home_shell.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import '../ui/mascot.dart';

/// Aiguillage : non connecté → connexion ; profil incomplet → onboarding ;
/// sinon → app. Chaque bascule se fait en fondu enchaîné.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, _) {
        final user = auth.currentUser;
        return _FadeSwitch(
          child: user == null
              ? const LoginScreen(key: ValueKey('login'))
              : _ProfileGate(key: ValueKey(user.id)),
        );
      },
    );
  }
}

class _FadeSwitch extends StatelessWidget {
  const _FadeSwitch({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 700),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 1.04, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _ProfileGate extends StatefulWidget {
  const _ProfileGate({super.key});

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  late Future<bool> _hasProfile = AuthService.instance.hasProfile();

  void _reload() => setState(() => _hasProfile = AuthService.instance.hasProfile());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _hasProfile,
      builder: (context, snap) {
        final Widget page;
        if (snap.connectionState != ConnectionState.done) {
          page = const SplashView(key: ValueKey('splash'));
        } else if (snap.hasError) {
          page = Scaffold(
            key: const ValueKey('error'),
            body: AuroraBackground(
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ProblemView.fromError(snap.error!, onRetry: _reload),
                  ),
                ),
              ),
            ),
          );
        } else if (snap.data != true) {
          page = OnboardingScreen(key: const ValueKey('onboarding'), onDone: _reload);
        } else {
          page = const HomeShell(key: ValueKey('home'));
        }
        return _FadeSwitch(child: page);
      },
    );
  }
}

/// Écran d'attente : mascotte qui respire sur fond aurore.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: AuroraBackground(
        child: Center(
          child: PulseRings(size: 220, child: Floating(child: AppLogo(size: 96))),
        ),
      ),
    );
  }
}
