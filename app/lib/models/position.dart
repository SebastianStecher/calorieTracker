/// Herkunft einer Position (FR-08): von der KI geschätzt oder aus der Datenbank.
enum PositionSource { ai, database }

/// Ein Lebensmittel innerhalb eines Eintrags (Begriff "Position", requirements.md).
///
/// Nährwerte werden immer **pro 100 g** gespeichert. Die Werte für die
/// tatsächliche Menge rechnet die App aus (FR-06). So ändert eine Mengen-
/// korrektur nur [grams], und alles andere stimmt automatisch.
class Position {
  const Position({
    required this.name,
    required this.grams,
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    required this.source,
    this.fromUserText = false,
    this.foodId,
  });

  final String name;
  final int grams;
  final double kcalPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final PositionSource source;

  /// true, wenn die Grammangabe aus dem Freitext stammt (US-04 AK4).
  final bool fromUserText;

  /// Barcode bei Open Food Facts; nur bei [PositionSource.database] gesetzt.
  final String? foodId;

  /// FR-06: Wert = Menge × Wert pro 100 g / 100.
  double get kcal => grams * kcalPer100g / 100;
  double get protein => grams * proteinPer100g / 100;
  double get carbs => grams * carbsPer100g / 100;
  double get fat => grams * fatPer100g / 100;

  Position copyWith({int? grams, bool? fromUserText}) => Position(
        name: name,
        grams: grams ?? this.grams,
        kcalPer100g: kcalPer100g,
        proteinPer100g: proteinPer100g,
        carbsPer100g: carbsPer100g,
        fatPer100g: fatPer100g,
        source: source,
        fromUserText: fromUserText ?? this.fromUserText,
        foodId: foodId,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'grams': grams,
        'kcalPer100g': kcalPer100g,
        'proteinPer100g': proteinPer100g,
        'carbsPer100g': carbsPer100g,
        'fatPer100g': fatPer100g,
        'source': source.name,
        'fromUserText': fromUserText,
        if (foodId != null) 'foodId': foodId,
      };

  factory Position.fromMap(Map<String, dynamic> map) => Position(
        name: map['name'] as String? ?? '?',
        grams: (map['grams'] as num? ?? 0).toInt(),
        kcalPer100g: (map['kcalPer100g'] as num? ?? 0).toDouble(),
        proteinPer100g: (map['proteinPer100g'] as num? ?? 0).toDouble(),
        carbsPer100g: (map['carbsPer100g'] as num? ?? 0).toDouble(),
        fatPer100g: (map['fatPer100g'] as num? ?? 0).toDouble(),
        source: map['source'] == 'ai' ? PositionSource.ai : PositionSource.database,
        fromUserText: map['fromUserText'] as bool? ?? false,
        foodId: map['foodId'] as String?,
      );
}
