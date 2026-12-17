import 'dart:typed_data';

/// Bildprüfung vor dem Senden an die KI (Review Paket 4, Fund 1).
///
/// Dieselben Regeln wie in der Cloud Function (functions/src/meal/schemas.ts):
/// nur JPEG, PNG oder WebP, höchstens 2 MB. So bekommt die Person sofort eine
/// verständliche Meldung statt eines Serverfehlers.
const maxImageBytes = 2 * 1024 * 1024;

/// Max. Länge des Freitexts (US-04 AK1). Dart zählt wie der Server
/// UTF-16-Einheiten, daher wird mit `String.length` geprüft.
const maxTextLength = 500;

/// Erkennt den Bildtyp an den ersten Bytes; `null` = nicht unterstützt.
String? detectImageType(Uint8List bytes) {
  bool at(int offset, List<int> expected) {
    if (bytes.length < offset + expected.length) return false;
    for (var i = 0; i < expected.length; i++) {
      if (bytes[offset + i] != expected[i]) return false;
    }
    return true;
  }

  if (at(0, [0xff, 0xd8, 0xff])) return 'image/jpeg';
  if (at(0, [0x89, 0x50, 0x4e, 0x47])) return 'image/png';
  if (at(0, 'RIFF'.codeUnits) && at(8, 'WEBP'.codeUnits)) return 'image/webp';
  return null;
}

/// Meldung, wenn das Bild nicht gesendet werden kann, sonst `null`.
String? imageProblem(Uint8List bytes) {
  if (detectImageType(bytes) == null) return 'Bitte ein Foto im Format JPEG, PNG oder WebP wählen.';
  if (bytes.length > maxImageBytes) return 'Das Foto ist zu groß (max. 2 MB). Bitte ein anderes wählen.';
  return null;
}
