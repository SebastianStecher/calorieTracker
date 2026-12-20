import 'position.dart';

/// Ein Produkt aus der Lebensmitteldatenbank (Open Food Facts).
class FoodProduct {
  const FoodProduct({
    required this.code,
    required this.name,
    this.brand,
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
  });

  final String code;
  final String name;
  final String? brand;
  final double kcalPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;

  /// Name mit Marke für die Anzeige, z. B. "Haferflocken (Ja! Natürlich)".
  String get displayName => brand == null || brand!.isEmpty ? name : '$name ($brand)';

  Position toPosition(int grams) => Position(
        name: displayName,
        grams: grams,
        kcalPer100g: kcalPer100g,
        proteinPer100g: proteinPer100g,
        carbsPer100g: carbsPer100g,
        fatPer100g: fatPer100g,
        source: PositionSource.database,
        foodId: code,
      );

  /// Liest ein Produkt aus der Open-Food-Facts-Antwort.
  ///
  /// Gibt `null` zurück, wenn Name oder kcal fehlen. Solche Produkte sind für
  /// uns unbrauchbar (US-08 AK2: Treffer zeigt kcal pro 100 g; US-09 AK4).
  static FoodProduct? fromOpenFoodFacts(Map<String, dynamic> json) {
    final nutriments = json['nutriments'];
    if (nutriments is! Map) return null;
    final name = _firstNonEmpty([json['product_name_de'], json['product_name']]);
    if (name == null) return null;

    double? number(String key) {
      final v = nutriments[key];
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v.replaceAll(',', '.'));
      return null;
    }

    // Manche Produkte haben nur kJ; 1 kcal = 4,184 kJ.
    final kcal = number('energy-kcal_100g') ?? _kjToKcal(number('energy-kj_100g') ?? number('energy_100g'));
    // Mehr als 900 kcal pro 100 g ist unmöglich (reines Fett hat ca. 900).
    // Solche Werte sind Datenfehler in Open Food Facts, z. B. kJ statt kcal.
    if (kcal == null || kcal < 0 || kcal > maxKcalPer100g) return null;

    final protein = number('proteins_100g') ?? 0;
    final carbs = number('carbohydrates_100g') ?? 0;
    final fat = number('fat_100g') ?? 0;
    // Gleiche Plausibilitätsprüfung wie in der Cloud Function für KI-Werte
    // (schemas.ts): je 0–100 g und zusammen höchstens 105 g pro 100 g.
    // Sonst landen Datenfehler wie mg statt g im Tagebuch (Fehler B-6).
    bool plausible(double v) => v >= 0 && v <= 100;
    if (!plausible(protein) || !plausible(carbs) || !plausible(fat) || protein + carbs + fat > maxMacrosPer100g) {
      return null;
    }

    return FoodProduct(
      code: (json['code'] ?? '').toString(),
      name: name,
      brand: _firstNonEmpty([json['brands']?.toString().split(',').first]),
      kcalPer100g: kcal,
      proteinPer100g: protein,
      carbsPer100g: carbs,
      fatPer100g: fat,
    );
  }

  static const double maxKcalPer100g = 900;

  /// 100 g Lebensmittel enthalten höchstens 100 g Makros (+5 g Rundungstoleranz).
  static const double maxMacrosPer100g = 105;

  static double? _kjToKcal(double? kj) => kj == null ? null : kj / 4.184;

  static String? _firstNonEmpty(List<dynamic> values) {
    for (final v in values) {
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }
}
