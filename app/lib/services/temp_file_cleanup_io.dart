import 'dart:io';

import 'package:flutter/foundation.dart';

/// Das Foto soll nirgends gespeichert bleiben (NFR-01). image_picker legt
/// auf Android/iOS eine (verkleinerte) Kopie im Cache der App ab; die wird
/// gelöscht, sobald die Bytes im Speicher sind.
Future<void> deleteTempFile(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } catch (e) {
    debugPrint('Temporäres Foto konnte nicht gelöscht werden: $e');
  }
}
