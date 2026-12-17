import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalorientracker/domain/image_check.dart';

Uint8List bytes(List<int> head, {int size = 16}) =>
    Uint8List(size)..setRange(0, head.length, head);

void main() {
  group('detectImageType', () {
    test('erkennt JPEG, PNG und WebP an den ersten Bytes', () {
      expect(detectImageType(bytes([0xff, 0xd8, 0xff, 0xe0])), 'image/jpeg');
      expect(detectImageType(bytes([0x89, 0x50, 0x4e, 0x47])), 'image/png');
      expect(detectImageType(bytes([...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits])), 'image/webp');
    });

    test('lehnt GIF, HEIC und zu kurze Dateien ab', () {
      expect(detectImageType(bytes('GIF89a'.codeUnits)), isNull);
      expect(detectImageType(bytes([0, 0, 0, 0x18, ...'ftypheic'.codeUnits])), isNull);
      expect(detectImageType(Uint8List.fromList([0xff, 0xd8])), isNull);
    });
  });

  group('imageProblem', () {
    test('kein Problem bei kleinem JPEG', () {
      expect(imageProblem(bytes([0xff, 0xd8, 0xff])), isNull);
    });

    test('meldet falsches Format und Bilder über 2 MB', () {
      expect(imageProblem(bytes('GIF89a'.codeUnits)), contains('JPEG, PNG oder WebP'));
      expect(imageProblem(bytes([0xff, 0xd8, 0xff], size: maxImageBytes + 1)), contains('zu groß'));
      expect(imageProblem(bytes([0xff, 0xd8, 0xff], size: maxImageBytes)), isNull);
    });
  });
}
