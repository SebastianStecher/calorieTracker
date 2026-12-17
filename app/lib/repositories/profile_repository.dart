import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/profile.dart';

/// Lesen und Schreiben des Profils in Firestore (`users/{uid}`).
class ProfileRepository {
  ProfileRepository(this._db);

  final FirebaseFirestore _db;

  /// Ohne Internet würde ein Schreibvorgang nie fertig (Firestore puffert ihn).
  /// Die App unterstützt laut NFR-08 keine Offline-Erfassung, daher brechen
  /// wir nach dieser Zeit ab und zeigen eine Meldung.
  static const writeTimeout = Duration(seconds: 10);

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  /// Liefert das Profil laufend aktuell; `null`, solange noch keines angelegt ist.
  ///
  /// Ein Ergebnis aus dem lokalen Zwischenspeicher ohne Dokument wird
  /// übersprungen: Es heißt nur "noch nichts geladen", nicht "kein Profil".
  /// Sonst sähe eine bestehende Person auf einem neuen Gerät kurz die
  /// Ersteinrichtung (Review Paket 1, Fund 2).
  Stream<Profile?> watchProfile(String uid) {
    return _doc(uid)
        // includeMetadataChanges: sonst kommt die Server-Bestätigung "kein
        // Profil" nie an, wenn der Zwischenspeicher dasselbe sagt.
        .snapshots(includeMetadataChanges: true)
        .where((snap) => snap.exists || !snap.metadata.isFromCache)
        .map((snap) {
      final data = snap.data();
      return data == null ? null : Profile.fromMap(data);
    });
  }

  /// Speichert das Tagesziel (US-02). Legt das Profil beim ersten Mal an.
  /// Die Security Rules prüfen zusätzlich den Bereich 800–6000.
  /// Wirft [TimeoutException], wenn keine Verbindung besteht.
  Future<void> saveDailyGoal(String uid, int kcal) {
    return _doc(uid).set({
      'dailyGoalKcal': kcal,
      'updatedAt': FieldValue.serverTimestamp(),
    }).timeout(writeTimeout);
  }
}
