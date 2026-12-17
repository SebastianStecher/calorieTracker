import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../models/position.dart';

/// Ergebnis der KI-Analyse.
class MealAnalysisResult {
  const MealAnalysisResult({required this.positions, required this.isDemo, this.remainingToday});

  final List<Position> positions;

  /// true = Demo-Modus der Cloud Function (feste Beispielwerte, keine echte KI).
  final bool isDemo;
  final int? remainingToday;
}

/// Fehler der KI-Analyse mit Meldung laut US-03 AK3.
class MealAnalysisException implements Exception {
  const MealAnalysisException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Ruft die Cloud Function `analyzeMeal` auf (FR-03, architecture.md 6.2).
///
/// Das Foto wird direkt im Aufruf mitgeschickt und nirgends gespeichert
/// (NFR-01). Das Login-Token hängt das Firebase SDK automatisch an.
class MealAnalysisService {
  MealAnalysisService(this._functions);

  final FirebaseFunctions _functions;

  /// US-03 AK3: Nach 30 s wird abgebrochen.
  static const timeout = Duration(seconds: 30);

  Future<MealAnalysisResult> analyze({required Uint8List image, required String mimeType, String? text}) async {
    final callable = _functions.httpsCallable('analyzeMeal', options: HttpsCallableOptions(timeout: timeout));
    try {
      final response = await callable.call<dynamic>({
        'imageBase64': base64Encode(image),
        'mimeType': mimeType,
        if (text != null && text.trim().isNotEmpty) 'text': text.trim(),
      }).timeout(timeout + const Duration(seconds: 2)); // Sicherheitsnetz, falls das SDK nicht abbricht
      return parseAnalysisResult(response.data);
    } on MealAnalysisException {
      rethrow;
    } on FirebaseFunctionsException catch (e) {
      throw MealAnalysisException(analysisErrorMessage(e.code));
    } on TimeoutException {
      throw MealAnalysisException(analysisErrorMessage('deadline-exceeded'));
    } catch (e) {
      // Alles andere (z. B. unerwartetes Antwortformat) nicht verschlucken:
      // protokollieren und neutral melden (Review Paket 4, Fund 2).
      debugPrint('Unerwarteter Fehler bei der Analyse: $e');
      throw MealAnalysisException(analysisErrorMessage('internal'));
    }
  }
}

/// Meldungen für die Fehlerfälle aus US-03 AK3.
String analysisErrorMessage(String code) {
  switch (code) {
    case 'not-found':
      return 'Keine Lebensmittel erkannt.';
    case 'resource-exhausted':
      return 'Tageslimit erreicht, morgen wieder verfügbar.';
    case 'unauthenticated':
      return 'Bitte erneut anmelden.';
    case 'invalid-argument':
      return 'Foto oder Text konnte nicht verarbeitet werden.';
    default: // deadline-exceeded, unavailable, internal, ...
      return 'Analyse derzeit nicht möglich.';
  }
}

/// Wandelt die Antwort der Cloud Function in Positionen um (Herkunft: KI).
MealAnalysisResult parseAnalysisResult(Object? data) {
  if (data is! Map) throw const MealAnalysisException('Analyse derzeit nicht möglich.');
  final positions = (data['positions'] as List? ?? const [])
      .whereType<Map>()
      .map((p) => Position(
            name: p['name'] as String? ?? '?',
            grams: (p['grams'] as num? ?? 0).round(),
            kcalPer100g: (p['kcalPer100g'] as num? ?? 0).toDouble(),
            proteinPer100g: (p['proteinPer100g'] as num? ?? 0).toDouble(),
            carbsPer100g: (p['carbsPer100g'] as num? ?? 0).toDouble(),
            fatPer100g: (p['fatPer100g'] as num? ?? 0).toDouble(),
            source: PositionSource.ai,
            fromUserText: p['fromUserText'] == true,
          ))
      .where((p) => p.grams > 0)
      .toList();
  if (positions.isEmpty) throw MealAnalysisException(analysisErrorMessage('not-found'));
  return MealAnalysisResult(
    positions: positions,
    isDemo: data['mode'] == 'demo',
    remainingToday: (data['remainingToday'] as num?)?.toInt(),
  );
}
