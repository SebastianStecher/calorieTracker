import 'package:flutter_test/flutter_test.dart';
import 'package:kalorientracker/services/account_service.dart';

void main() {
  test('Fehlercodes von deleteAccount ergeben verständliche Meldungen (US-22)', () {
    expect(deletionErrorMessage('failed-precondition'), contains('Passwort'));
    expect(deletionErrorMessage('unavailable'), contains('Keine Verbindung'));
    expect(deletionErrorMessage('internal'), contains('erneut versuchen'));
  });
}
