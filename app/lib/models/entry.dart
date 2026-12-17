import 'position.dart';

/// Eine gespeicherte Mahlzeit (Begriff "Eintrag", requirements.md).
class Entry {
  const Entry({this.id, required this.date, required this.createdAt, required this.positions});

  final String? id;

  /// Kalendertag im Format JJJJ-MM-TT in der Zeitzone des Geräts.
  final String date;

  /// Zeitpunkt des Speicherns (Anzeige der Uhrzeit, US-12 AK2).
  final DateTime createdAt;

  final List<Position> positions;

  /// Summe der kcal aller Positionen, gerundet.
  int get totalKcal => sumKcal(positions);

  /// Einzige Stelle, an der die Summe eines Eintrags gerundet wird.
  static int sumKcal(List<Position> positions) => positions.fold<double>(0, (sum, p) => sum + p.kcal).round();

  factory Entry.fromMap(String id, Map<String, dynamic> map) {
    return Entry(
      id: id,
      date: map['date'] as String? ?? '',
      // Direkt nach dem Speichern ist der Serverzeitstempel lokal noch leer.
      createdAt: map['createdAt'] as DateTime? ?? DateTime.now(),
      positions: (map['positions'] as List<dynamic>? ?? [])
          .map((p) => Position.fromMap(Map<String, dynamic>.from(p as Map)))
          .toList(),
    );
  }
}
