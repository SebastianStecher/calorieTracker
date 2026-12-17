import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';

/// Vorläufiger Startbildschirm für Schritt 0.
///
/// Zeigt nur, ob Firebase läuft und womit die App verbunden ist.
/// Wird in Schritt 1 durch Login und Tagesübersicht ersetzt.
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = AppConfig.useEmulators
        ? 'Lokale Emulatoren (${AppConfig.emulatorHost})'
        : 'Firebase-Cloud';

    return Scaffold(
      appBar: AppBar(title: const Text('KI-Kalorientracker')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Firebase initialisiert ✓',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text('Projekt: ${AppConfig.projectId}'),
            Text('Verbindung: $mode'),
            const SizedBox(height: 16),
            // Zeigt live den Login-Zustand aus Firebase Auth (in Schritt 0 immer "nicht angemeldet").
            StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Text('Login-Status: wird geprüft …');
                }
                final user = snapshot.data;
                return Text(user == null
                    ? 'Login-Status: nicht angemeldet'
                    : 'Login-Status: angemeldet als ${user.email}');
              },
            ),
          ],
        ),
      ),
    );
  }
}
