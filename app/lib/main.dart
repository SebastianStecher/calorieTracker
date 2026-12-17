import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'firebase_bootstrap.dart';
import 'repositories/entry_repository.dart';
import 'repositories/profile_repository.dart';
import 'services/account_service.dart';
import 'services/auth_service.dart';
import 'services/food_database_service.dart';
import 'services/meal_analysis_service.dart';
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
        Provider(create: (_) => EntryRepository(FirebaseFirestore.instance)),
        Provider(create: (_) => FoodDatabaseService()),
        Provider(
          create: (_) => MealAnalysisService(FirebaseFunctions.instanceFor(region: AppConfig.functionsRegion)),
        ),
        Provider(
          create: (_) => AccountService(FirebaseFunctions.instanceFor(region: AppConfig.functionsRegion)),
        ),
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
