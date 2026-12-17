// Löscht die Kopie, die image_picker auf Android/iOS im Cache ablegt (NFR-01).
// Im Web gibt es keine solche Datei; dort wird die Stub-Variante verwendet.
export 'temp_file_cleanup_stub.dart' if (dart.library.io) 'temp_file_cleanup_io.dart';
