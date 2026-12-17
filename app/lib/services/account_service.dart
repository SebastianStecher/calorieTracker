import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

/// Fehler beim Löschen des Kontos, mit Meldung für die Oberfläche.
class AccountDeletionException implements Exception {
  const AccountDeletionException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Ruft die Cloud Function `deleteAccount` auf (US-22, architecture.md 6.3).
///
/// Die Function löscht alle Daten unter users/{uid} und danach das Konto.
/// Vorher muss die Person sich mit [AuthService.reauthenticate] frisch
/// angemeldet haben.
class AccountService {
  AccountService(this._functions);

  final FirebaseFunctions _functions;

  static const timeout = Duration(seconds: 60);

  Future<void> deleteAccount() async {
    final callable = _functions.httpsCallable('deleteAccount', options: HttpsCallableOptions(timeout: timeout));
    try {
      await callable.call<dynamic>(<String, dynamic>{}).timeout(timeout + const Duration(seconds: 2));
    } on FirebaseFunctionsException catch (e) {
      throw AccountDeletionException(deletionErrorMessage(e.code));
    } on TimeoutException {
      throw AccountDeletionException(deletionErrorMessage('deadline-exceeded'));
    } catch (e) {
      debugPrint('Unerwarteter Fehler beim Löschen des Kontos: $e');
      throw AccountDeletionException(deletionErrorMessage('internal'));
    }
  }
}

String deletionErrorMessage(String code) {
  switch (code) {
    case 'failed-precondition':
    case 'unauthenticated':
      return 'Bitte zur Bestätigung erneut das Passwort eingeben.';
    case 'unavailable':
      return 'Keine Verbindung. Bitte Internetverbindung prüfen.';
    default:
      // Die Function ist wiederholbar: ein zweiter Versuch setzt fort.
      return 'Das Konto konnte nicht vollständig gelöscht werden. Bitte erneut versuchen.';
  }
}
