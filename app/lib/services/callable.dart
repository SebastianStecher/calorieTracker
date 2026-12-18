import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

/// Fehler, den ein Service schon in eine Meldung für die Oberfläche
/// übersetzt hat. [callFunction] reicht ihn unverändert weiter.
abstract class UserFacingFailure implements Exception {
  const UserFacingFailure();

  String get message;

  @override
  String toString() => message;
}

/// Ruft eine Callable Cloud Function auf und vereinheitlicht die Fehler.
///
/// Gemeinsamer Ablauf für `analyzeMeal` und `deleteAccount` (Refactoring
/// mit AI, siehe docs/ai-usage.md): Zeitlimit im SDK plus Sicherheitsnetz,
/// Firebase-Fehlercode -> [onError], Zeitüberschreitung -> `deadline-exceeded`,
/// alles Unerwartete wird protokolliert und als `internal` gemeldet.
/// [parse] läuft innerhalb des try, damit auch ein unerwartetes
/// Antwortformat als Fehler mit Meldung ankommt.
Future<T> callFunction<T>(
  FirebaseFunctions functions,
  String name,
  Object? data, {
  required Duration timeout,
  required T Function(Object? data) parse,
  required UserFacingFailure Function(String code) onError,
}) async {
  try {
    final response = await functions
        .httpsCallable(name, options: HttpsCallableOptions(timeout: timeout))
        .call<dynamic>(data)
        .timeout(timeout + const Duration(seconds: 2)); // falls das SDK nicht abbricht
    return parse(response.data);
  } on UserFacingFailure {
    rethrow;
  } on FirebaseFunctionsException catch (e) {
    throw onError(e.code);
  } on TimeoutException {
    throw onError('deadline-exceeded');
  } catch (e) {
    debugPrint('Unerwarteter Fehler bei $name: $e');
    throw onError('internal');
  }
}
