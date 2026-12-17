import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_bootstrap.dart';
import 'repositories/profile_repository.dart';
import 'services/auth_service.dart';
import 'widgets/auth_gate.dart';

Future<void> main() async {
  // Nötig, weil vor runApp() asynchron Firebase initialisiert wird.
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  runApp(const KalorienTrackerApp());
}

class KalorienTrackerApp extends StatelessWidget {
  const KalorienTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Services und Repositories werden hier einmal erzeugt und über Provider
    // an alle Bildschirme weitergegeben (architecture.md, 3.4).
    return MultiProvider(
      providers: [
        Provider(create: (_) => AuthService(FirebaseAuth.instance)),
        Provider(create: (_) => ProfileRepository(FirebaseFirestore.instance)),
      ],
      child: MaterialApp(
        title: 'KI-Kalorientracker',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
        home: const AuthGate(),
      ),
    );
  }
}
