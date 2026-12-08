import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../widgets.dart';
import 'home_shell.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

/// Aiguillage : non connecté → connexion ; profil incomplet → code postal ;
/// sinon → app.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, _) {
        final user = auth.currentUser;
        if (user == null) return const LoginScreen();
        return _ProfileGate(key: ValueKey(user.id));
      },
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
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return Scaffold(
            body: MessageView(
              icon: Icons.wifi_off_rounded,
              title: 'Connexion impossible',
              body: friendlyError(snap.error!),
              actionLabel: 'Réessayer',
              onAction: _reload,
            ),
          );
        }
        if (snap.data != true) return OnboardingScreen(onDone: _reload);
        return const HomeShell();
      },
    );
  }
}
