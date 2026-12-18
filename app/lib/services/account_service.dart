import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import 'callable.dart';

/// Fehler beim Löschen des Kontos, mit Meldung für die Oberfläche.
class AccountDeletionException extends UserFacingFailure {
  const AccountDeletionException(this.message, {required this.code});

  @override
  final String message;
  final String code;

  /// Fehler am Server oder im Netz: ein zweiter Versuch kann klappen.
  bool get retryable => code != 'failed-precondition' && code != 'unauthenticated';
}

/// Ruft die Cloud Function `deleteAccount` auf (US-22, architecture.md 6.3).
///
/// Die Function löscht alle Daten unter users/{uid} und danach das Konto.
/// Vorher muss die Person sich mit [AuthService.reauthenticate] frisch
/// angemeldet haben.
class AccountService {
  AccountService(this._functions);

  final FirebaseFunctions _functions;

  /// Etwas länger als das Zeitlimit der Function (60 s), damit die App
  /// nicht aufgibt, während am Server noch gelöscht wird.
  static const timeout = Duration(seconds: 75);

  /// true, solange gelöscht wird. Die ProfileGate zeigt dann einen
  /// Ladebildschirm statt der Ersteinrichtung, wenn das Profil verschwindet
  /// (Review Paket 5, Fund 6).
  final deleting = ValueNotifier<bool>(false);

  Future<void> deleteAccount() async {
    deleting.value = true;
    try {
      await _call();
    } catch (_) {
      deleting.value = false;
      rethrow;
    }
    // Bei Erfolg bleibt das Flag gesetzt, bis abgemeldet ist (resetAfterSignOut).
  }

  void resetAfterSignOut() => deleting.value = false;

  Future<void> _call() => callFunction(
        _functions,
        'deleteAccount',
        <String, dynamic>{},
        timeout: timeout,
        parse: (_) {},
        onError: (code) => AccountDeletionException(deletionErrorMessage(code), code: code),
      );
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
