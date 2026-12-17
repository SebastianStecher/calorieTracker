import 'package:flutter_test/flutter_test.dart';
import 'package:kalorientracker/domain/validators.dart';
import 'package:kalorientracker/services/auth_service.dart';

void main() {
  group('validateDailyGoal (US-02 AK1)', () {
    test('akzeptiert Grenzwerte 800 und 6000', () {
      expect(validateDailyGoal('800'), isNull);
      expect(validateDailyGoal('6000'), isNull);
    });
    test('lehnt Werte außerhalb, Kommazahlen und Text ab', () {
      expect(validateDailyGoal('799'), isNotNull);
      expect(validateDailyGoal('6001'), isNotNull);
      expect(validateDailyGoal('2200.5'), isNotNull);
      expect(validateDailyGoal('abc'), isNotNull);
      expect(validateDailyGoal('+2200'), isNotNull);
      expect(validateDailyGoal('0x7D0'), isNotNull);
      expect(validateDailyGoal(''), isNotNull);
    });
  });

  group('validatePassword (US-01 AK1)', () {
    test('mindestens 8 Zeichen', () {
      expect(validatePassword('1234567'), isNotNull);
      expect(validatePassword('12345678'), isNull);
    });
  });

  group('validateEmail', () {
    test('erkennt offensichtlich ungültige Adressen', () {
      expect(validateEmail('max@example.at'), isNull);
      expect(validateEmail(' max@example.at '), isNull);
      expect(validateEmail('max@'), isNotNull);
      expect(validateEmail('max.example.at'), isNotNull);
    });
  });

  group('authErrorMessage (US-01 AK3)', () {
    test('unbekannte E-Mail und falsches Passwort ergeben dieselbe Meldung', () {
      final unknownUser = authErrorMessage('user-not-found');
      expect(authErrorMessage('wrong-password'), unknownUser);
      expect(authErrorMessage('invalid-credential'), unknownUser);
    });
  });
}
