import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/entry.dart';
import '../models/position.dart';

/// Einträge in Firestore (`users/{uid}/entries`).
class EntryRepository {
  EntryRepository(this._db);

  final FirebaseFirestore _db;

  /// Wie lange auf Server-Antworten gewartet wird, bevor "keine Verbindung" gilt.
  static const timeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> _entries(String uid) =>
      _db.collection('users').doc(uid).collection('entries');

  /// Alle Einträge eines Tages, laufend aktuell (US-12 AK3), nach Uhrzeit sortiert.
  /// Sortiert wird in der App; so braucht Firestore keinen zusammengesetzten Index.
  Stream<List<Entry>> watchDay(String uid, String date) {
    return _entries(uid)
        .where('date', isEqualTo: date)
        // includeMetadataChanges: sonst meldet Firestore die Server-Bestätigung
        // eines leeren Ergebnisses nicht, und der Filter unten würde ewig warten.
        .snapshots(includeMetadataChanges: true)
        // Leeres Ergebnis aus dem lokalen Zwischenspeicher heißt nur "noch nicht
        // geladen"; sonst zeigte die Bilanz kurz 0 kcal (Review Paket 2, Fund 5).
        .where((snap) => snap.docs.isNotEmpty || !snap.metadata.isFromCache)
        .map((snap) {
      final entries = snap.docs.map((d) {
        final data = d.data();
        // Firestore-Zeitstempel in DateTime umwandeln, damit das Modell
        // nichts von Firestore wissen muss.
        final created = data['createdAt'];
        return Entry.fromMap(d.id, {...data, 'createdAt': created is Timestamp ? created.toDate() : null});
      }).toList();
      entries.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return entries;
    });
  }

  /// Erzeugt vorab eine ID für einen neuen Eintrag. Der Prüfdialog merkt sie
  /// sich; ein zweiter Speicherversuch überschreibt dann denselben Eintrag,
  /// statt einen doppelten anzulegen.
  String newEntryId(String uid) => _entries(uid).doc().id;

  /// Speichert einen Eintrag (US-06 AK4). Mindestens eine Position (AK5).
  ///
  /// NFR-08: Offline-Erfassung wird nicht unterstützt. Firestore würde den
  /// Schreibvorgang sonst zwischenspeichern und später nachsenden. Deshalb
  /// wird vorher mit einem Lesezugriff direkt beim Server geprüft, ob eine
  /// Verbindung besteht. Wirft [TimeoutException] oder [FirebaseException].
  Future<void> save(String uid, String entryId, {required String date, required List<Position> positions}) async {
    if (positions.isEmpty) throw ArgumentError('Ein Eintrag braucht mindestens eine Position.');
    await _db.collection('users').doc(uid).get(const GetOptions(source: Source.server)).timeout(timeout);
    await _entries(uid).doc(entryId).set({
      'date': date,
      'createdAt': FieldValue.serverTimestamp(),
      'totalKcal': Entry.sumKcal(positions),
      'positions': positions.map((p) => p.toMap()).toList(),
    }).timeout(timeout);
  }
}
