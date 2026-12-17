import 'package:flutter_test/flutter_test.dart';
import 'package:kalorientracker/services/account_service.dart';
import 'package:kalorientracker/services/auth_service.dart';

void main() {
  test('Fehlercodes von deleteAccount ergeben verständliche Meldungen (US-22)', () {
    expect(deletionErrorMessage('failed-precondition'), contains('Passwort'));
    expect(deletionErrorMessage('unavailable'), contains('Keine Verbindung'));
    expect(deletionErrorMessage('internal'), contains('erneut versuchen'));
  });

  test('"Erneut versuchen" nur bei Server- oder Netzfehlern', () {
    expect(const AccountDeletionException('x', code: 'internal').retryable, isTrue);
    expect(const AccountDeletionException('x', code: 'deadline-exceeded').retryable, isTrue);
    expect(const AccountDeletionException('x', code: 'failed-precondition').retryable, isFalse);
  });

  test('Konto schon gelöscht wird erkannt (Review Paket 5, Fund 2)', () {
    expect(const AuthFailure('x', code: 'user-not-found').accountGone, isTrue);
    expect(const AuthFailure('x', code: 'wrong-password').accountGone, isFalse);
    expect(const AuthFailure('x').accountGone, isFalse);
  });
}
