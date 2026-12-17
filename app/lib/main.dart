import 'package:flutter/material.dart';

import 'firebase_bootstrap.dart';
import 'screens/start_screen.dart';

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
    return MaterialApp(
      title: 'KI-Kalorientracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
      ),
      home: const StartScreen(),
    );
  }
}
