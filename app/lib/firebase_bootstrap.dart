import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'config/app_config.dart';

/// Initialisiert Firebase und verbindet die App bei Bedarf mit den Emulatoren.
///
/// Muss einmal beim Start aufgerufen werden, bevor irgendein Firebase-Dienst
/// verwendet wird (siehe main.dart).
Future<void> initFirebase() async {
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: AppConfig.apiKey,
      appId: AppConfig.appId,
      messagingSenderId: AppConfig.messagingSenderId,
      projectId: AppConfig.projectId,
    ),
  );

  if (AppConfig.useEmulators) {
    final host = AppConfig.emulatorHost;
    await FirebaseAuth.instance.useAuthEmulator(host, AppConfig.authEmulatorPort);
    FirebaseFirestore.instance.useFirestoreEmulator(host, AppConfig.firestoreEmulatorPort);
    appFunctions.useFunctionsEmulator(host, AppConfig.functionsEmulatorPort);
  }
}

/// Cloud Functions in der Region aus der Architektur (europe-west3).
/// Eine Stelle für Region und Emulator, damit beides nicht auseinanderläuft.
FirebaseFunctions get appFunctions => FirebaseFunctions.instanceFor(region: AppConfig.functionsRegion);
