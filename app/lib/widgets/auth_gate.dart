import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/profile.dart';
import '../repositories/profile_repository.dart';
import '../screens/auth/login_screen.dart';
import '../screens/goal_screen.dart';
import '../screens/home_screen.dart';
import '../services/auth_service.dart';

/// Entscheidet anhand des Login-Status, welcher Bildschirm angezeigt wird:
/// nicht angemeldet → Login; angemeldet → [ProfileGate].
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Stream nur einmal anlegen, sonst würde bei jedem build() neu abonniert.
  late final Stream<User?> _authState;

  @override
  void initState() {
    super.initState();
    _authState = context.read<AuthService>().authStateChanges();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authState,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const _Loading();
        final user = snapshot.data;
        if (user == null) {
          // Nach dem Abmelden dürfen keine zuvor geöffneten Seiten (z. B.
          // "Tagesziel ändern") über dem Login liegen bleiben (US-01 AK4).
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
          });
          return const LoginScreen();
        }
        return ProfileGate(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

/// Angemeldet: Ohne Profil wird zuerst das Tagesziel abgefragt (US-02 AK2),
/// sonst die Startseite gezeigt.
class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key, required this.uid});

  final String uid;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late Stream<Profile?> _profile;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() => _profile = context.read<ProfileRepository>().watchProfile(widget.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Profile?>(
      stream: _profile,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ProfileError(onRetry: () => setState(_subscribe));
        }
        if (snapshot.connectionState == ConnectionState.waiting) return const _Loading();
        final profile = snapshot.data;
        if (profile == null) return GoalScreen(uid: widget.uid, isFirstSetup: true);
        return HomeScreen(uid: widget.uid, profile: profile);
      },
    );
  }
}

/// Fehlerbildschirm mit Ausweg: erneut versuchen oder abmelden.
class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Profil konnte nicht geladen werden.'),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Erneut versuchen')),
            TextButton(
              onPressed: () => context.read<AuthService>().signOut(),
              child: const Text('Abmelden'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
