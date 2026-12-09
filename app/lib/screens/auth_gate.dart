import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../theme.dart';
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

/// Écran d'attente, raccord avec l'écran de lancement natif d'iOS : même fond
/// noir, même logo de 96 pt au centre (voir tool/prepare_ios.sh). L'aurore
/// apparaît en fondu, et une fine barre ne s'affiche que si le chargement
/// dépasse [SplashView.slowAfter].
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  static const logoSize = 96.0;
  static const slowAfter = Duration(milliseconds: 1200);

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final Timer _slowTimer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _slowTimer = Timer(SplashView.slowAfter, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _slowTimer.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final aurora = CurvedAnimation(parent: _fade, curve: Curves.easeOut);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: aurora,
            child: const AuroraBackground(intensity: .6, child: SizedBox.expand()),
          ),
          Center(
            child: Semantics(
              label: 'MyFakt, chargement',
              child: reduceMotion
                  ? const AppLogo(size: SplashView.logoSize)
                  : const Floating(amplitude: 4, period: Duration(seconds: 4), child: AppLogo(size: SplashView.logoSize)),
            ),
          ),
          Center(
            child: Transform.translate(
              offset: const Offset(0, SplashView.logoSize / 2 + 40),
              child: AnimatedOpacity(
                key: const ValueKey('splash-progress'),
                opacity: _slow ? 1 : 0,
                duration: const Duration(milliseconds: 400),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: const SizedBox(
                    width: 64,
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: AppColors.border,
                      color: AppColors.green,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
