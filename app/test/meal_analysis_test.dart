import 'package:flutter_test/flutter_test.dart';
import 'package:kalorientracker/models/position.dart';
import 'package:kalorientracker/services/meal_analysis_service.dart';

void main() {
  test('Antwort der Function wird zu KI-Positionen', () {
    final r = parseAnalysisResult({
      'mode': 'demo',
      'remainingToday': 29,
      'positions': [
        {'name': 'Reis, gekocht', 'grams': 150, 'kcalPer100g': 130, 'proteinPer100g': 2.7, 'carbsPer100g': 28.2, 'fatPer100g': 0.3, 'fromUserText': true},
      ],
    });
    expect(r.isDemo, isTrue);
    expect(r.remainingToday, 29);
    expect(r.positions.single.source, PositionSource.ai);
    expect(r.positions.single.fromUserText, isTrue);
    expect(r.positions.single.kcal, 195);
  });

  test('Fehlercodes ergeben die Meldungen aus US-03 AK3', () {
    expect(analysisErrorMessage('not-found'), 'Keine Lebensmittel erkannt.');
    expect(analysisErrorMessage('resource-exhausted'), contains('Tageslimit'));
    expect(analysisErrorMessage('deadline-exceeded'), 'Analyse derzeit nicht möglich.');
    expect(analysisErrorMessage('unavailable'), 'Analyse derzeit nicht möglich.');
  });

  test('leere Antwort gilt als nichts erkannt', () {
    expect(() => parseAnalysisResult({'positions': []}), throwsA(isA<MealAnalysisException>()));
  });
}
