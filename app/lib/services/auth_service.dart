import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Kapselt Firebase Authentication (US-01).
///
/// Die Oberfläche spricht nur mit dieser Klasse, nie direkt mit Firebase.
/// So bleibt der Firebase-Code an einer Stelle (architecture.md, 3.4).
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  /// Liefert bei jeder An- oder Abmeldung den aktuellen Nutzer (oder null).
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> register(String email, String password) =>
      _guard(() => _auth.createUserWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> signIn(String email, String password) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> signOut() => _auth.signOut();

  /// Meldet die angemeldete Person mit ihrem Passwort frisch an.
  ///
  /// Vor dem Löschen des Kontos nötig (US-22 AK1): Die Cloud Function
  /// akzeptiert nur eine Anmeldung, die höchstens 5 Minuten zurückliegt.
  Future<void> reauthenticate(String password) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) throw AuthFailure(authErrorMessage('unknown'));
    try {
      await _guard(() => user.reauthenticateWithCredential(
            EmailAuthProvider.credential(email: email, password: password),
          ));
    } on AuthFailure catch (e) {
      // Hier ist die E-Mail bekannt; eine klarere Meldung verrät also nichts.
      if (e.code == 'wrong-password' || e.code == 'invalid-credential' || e.code == 'invalid-login-credentials') {
        throw AuthFailure('Das Passwort ist falsch.', code: e.code);
      }
      rethrow;
    }
  }

  /// Wandelt Firebase-Fehler in [AuthFailure] mit deutscher Meldung um.
  Future<void> _guard(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(authErrorMessage(e.code), code: e.code);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      // Unerwartete Fehler nicht verschlucken: protokollieren und neutral melden.
      debugPrint('Unerwarteter Fehler bei der Anmeldung: $e');
      throw AuthFailure(authErrorMessage('unknown'));
    }
  }
}

/// Fehler beim Anmelden oder Registrieren, mit Meldung für die Oberfläche.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});
  final String message;

  /// Fehlercode von Firebase (z. B. `wrong-password`), falls vorhanden.
  final String? code;

  /// Das Konto existiert nicht mehr (z. B. schon gelöscht).
  bool get accountGone => const {'user-not-found', 'user-disabled', 'user-token-expired'}.contains(code);

  @override
  String toString() => message;
}

/// Übersetzt Firebase-Fehlercodes in Meldungen für die Nutzer:innen.
///
/// US-01 AK3: Beim Login darf nicht erkennbar sein, ob eine E-Mail-Adresse
/// registriert ist. Deshalb führen „unbekannte E-Mail" und „falsches Passwort"
/// zur selben Meldung.
String authErrorMessage(String code) {
  switch (code) {
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'invalid-login-credentials':
      return 'E-Mail-Adresse oder Passwort ist falsch.';
    case 'email-already-in-use':
      return 'Für diese E-Mail-Adresse gibt es bereits ein Konto.';
    case 'invalid-email':
      return 'Bitte eine gültige E-Mail-Adresse eingeben.';
    case 'weak-password':
      return 'Das Passwort ist zu schwach.';
    case 'too-many-requests':
      return 'Zu viele Versuche. Bitte später erneut probieren.';
    case 'network-request-failed':
      return 'Keine Verbindung. Bitte Internetverbindung prüfen.';
    default:
      return 'Das hat nicht geklappt. Bitte erneut versuchen.';
  }
}
