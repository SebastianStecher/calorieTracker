import 'package:flutter_test/flutter_test.dart';
import 'package:kalorientracker/domain/day.dart';
import 'package:kalorientracker/models/entry.dart';
import 'package:kalorientracker/models/food_product.dart';
import 'package:kalorientracker/models/position.dart';

Position pos(String name, int grams, double kcal100) => Position(
      name: name,
      grams: grams,
      kcalPer100g: kcal100,
      proteinPer100g: 10,
      carbsPer100g: 50,
      fatPer100g: 5,
      source: PositionSource.database,
    );

void main() {
  group('Position (FR-06)', () {
    test('rechnet Werte aus Menge und Wert pro 100 g', () {
      final p = pos('Haferflocken', 80, 372);
      expect(p.kcal, closeTo(297.6, 0.001));
      expect(p.protein, closeTo(8, 0.001));
    });
    test('Mengenänderung ändert nur die Menge', () {
      final p = pos('Reis', 150, 130).copyWith(grams: 100);
      expect(p.grams, 100);
      expect(p.kcal, 130);
    });
    test('toMap/fromMap ergibt dieselbe Position', () {
      final p = pos('Milch', 200, 64);
      final back = Position.fromMap(p.toMap());
      expect(back.name, 'Milch');
      expect(back.grams, 200);
      expect(back.kcal, p.kcal);
      expect(back.source, PositionSource.database);
    });
  });

  test('Entry.totalKcal summiert und rundet', () {
    final e = Entry(date: '2026-12-17', createdAt: DateTime(2026), positions: [pos('A', 80, 372), pos('B', 200, 64)]);
    expect(e.totalKcal, 426); // 297,6 + 128 = 425,6
  });

  group('Tagesbilanz (US-12 AK1)', () {
    test('offenes Budget und Überschreitung', () {
      expect(openBudgetLabel(openBudget(2000, 1500)), '500 kcal offen');
      expect(openBudgetLabel(openBudget(2000, 2120)), '120 kcal über Ziel');
    });
    test('dateKey im Format JJJJ-MM-TT', () {
      expect(dateKey(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
    });
  });

  group('FoodProduct.fromOpenFoodFacts', () {
    test('liest Name, Marke und Nährwerte', () {
      final p = FoodProduct.fromOpenFoodFacts({
        'code': '9001234567890',
        'product_name': 'Rolled oats',
        'product_name_de': 'Haferflocken',
        'brands': 'Ja! Natürlich, Rewe',
        'nutriments': {'energy-kcal_100g': 372, 'proteins_100g': 13.5, 'carbohydrates_100g': '58,7', 'fat_100g': 7},
      })!;
      expect(p.name, 'Haferflocken');
      expect(p.displayName, 'Haferflocken (Ja! Natürlich)');
      expect(p.kcalPer100g, 372);
      expect(p.carbsPer100g, 58.7);
    });
    test('rechnet kJ in kcal um, wenn kcal fehlt', () {
      final p = FoodProduct.fromOpenFoodFacts({'product_name': 'X', 'nutriments': {'energy_100g': 418.4}})!;
      expect(p.kcalPer100g, closeTo(100, 0.01));
    });
    test('verwirft unplausible Werte über 900 kcal pro 100 g', () {
      expect(FoodProduct.fromOpenFoodFacts({'product_name': 'X', 'nutriments': {'energy-kcal_100g': 1560}}), isNull);
    });
    test('verwirft Produkte ohne Name oder ohne Energieangabe', () {
      expect(FoodProduct.fromOpenFoodFacts({'product_name': 'X', 'nutriments': {}}), isNull);
      expect(FoodProduct.fromOpenFoodFacts({'nutriments': {'energy-kcal_100g': 100}}), isNull);
    });
    group('Makros (Fehler B-6)', () {
      FoodProduct? withMacros(Object protein, Object carbs, Object fat) => FoodProduct.fromOpenFoodFacts({
            'product_name': 'X',
            'nutriments': {'energy-kcal_100g': 300, 'proteins_100g': protein, 'carbohydrates_100g': carbs, 'fat_100g': fat},
          });
      test('Grenzwerte 0 und 100 g sowie Summe 105 g werden angenommen', () {
        expect(withMacros(0, 0, 0), isNotNull);
        expect(withMacros(100, 0, 0), isNotNull);
        expect(withMacros(35, 35, 35), isNotNull);
      });
      test('negativ, über 100 g oder Summe über 105 g wird verworfen', () {
        expect(withMacros(-1, 0, 0), isNull);
        expect(withMacros(250, 0, 0), isNull); // mg statt g
        expect(withMacros(0, 100.5, 0), isNull);
        expect(withMacros(40, 40, 26), isNull);
      });
      test('Kommazahl als Text wird gelesen ("12,5")', () {
        expect(withMacros('12,5', 0, 0)?.proteinPer100g, 12.5);
      });
    });
  });
}
