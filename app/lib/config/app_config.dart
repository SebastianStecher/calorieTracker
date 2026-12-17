import 'package:flutter/foundation.dart' show kIsWeb;

/// Zentrale Konfiguration der App.
///
/// Alle Werte kommen beim Start über `--dart-define` herein (siehe README,
/// Abschnitt "Konfiguration"). Im Code stehen nur Standardwerte für den
/// lokalen Betrieb mit der Firebase Emulator Suite und dem Demo-Projekt
/// `demo-kalorientracker`. Diese Werte sind keine Zugangsdaten: Ein Projekt
/// mit dem Präfix "demo-" existiert nicht in der Cloud und funktioniert nur
/// mit den lokalen Emulatoren.
class AppConfig {
  AppConfig._();

  static const String projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'demo-kalorientracker',
  );

  static const String apiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: 'demo-api-key',
  );

  static const String messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: '000000000000',
  );

  static const String _appIdOverride = String.fromEnvironment('FIREBASE_APP_ID');

  /// Firebase verlangt je nach Plattform ein anderes Format der App-ID.
  static String get appId {
    if (_appIdOverride.isNotEmpty) return _appIdOverride;
    return kIsWeb
        ? '1:000000000000:web:0000000000000000000000'
        : '1:000000000000:android:0000000000000000000000';
  }

  /// true = mit den lokalen Firebase-Emulatoren verbinden (Standard).
  static const bool useEmulators = bool.fromEnvironment(
    'USE_EMULATORS',
    defaultValue: true,
  );

  /// Rechner, auf dem die Emulatoren laufen. Im Browser: localhost.
  static const String emulatorHost = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: 'localhost',
  );

  static const int authEmulatorPort = 9099;
  static const int firestoreEmulatorPort = 8080;
  static const int functionsEmulatorPort = 5001;

  /// Region der Cloud Functions (NFR-01, Frankfurt).
  static const String functionsRegion = 'europe-west3';

  /// Adresse der Lebensmitteldatenbank Open Food Facts (ADR-003).
  /// Für automatisierte Tests kann eine lokale Nachbildung angegeben werden.
  static const String foodDatabaseUrl = String.fromEnvironment(
    'FOOD_DATABASE_URL',
    defaultValue: 'https://world.openfoodfacts.org',
  );
}
