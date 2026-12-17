import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Meldung für Fehler beim Speichern in Firestore.
///
/// Ohne Internet meldet Firestore entweder sofort den Code `unavailable`
/// oder antwortet gar nicht (dann greift unser Zeitlimit). Beides heißt für
/// die Nutzer:innen "keine Verbindung" (NFR-08).
String saveErrorMessage(Object error) {
  if (error is TimeoutException || (error is FirebaseException && error.code == 'unavailable')) {
    return 'Keine Verbindung. Bitte Internetverbindung prüfen.';
  }
  if (error is FirebaseException) debugPrint('Speichern fehlgeschlagen: ${error.code} ${error.message}');
  return 'Speichern fehlgeschlagen. Bitte erneut versuchen.';
}
