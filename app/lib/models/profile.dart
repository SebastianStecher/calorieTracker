/// Profil einer Person, gespeichert unter `users/{uid}` (architecture.md, 5.2).
class Profile {
  const Profile({required this.dailyGoalKcal});

  /// Tagesziel in kcal (US-02).
  final int dailyGoalKcal;

  /// Liest ein Profil aus einem Firestore-Dokument.
  /// Gibt `null` zurück, wenn kein gültiges Tagesziel gespeichert ist; dann
  /// fragt die App das Ziel einfach neu ab, statt abzustürzen.
  /// Firestore liefert Zahlen im Web teils als `double`, daher `num`.
  static Profile? fromMap(Map<String, dynamic> map) {
    final goal = map['dailyGoalKcal'];
    if (goal is! num) return null;
    return Profile(dailyGoalKcal: goal.toInt());
  }
}
