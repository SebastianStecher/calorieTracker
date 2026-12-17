/// Hilfsfunktionen rund um den Begriff "Tag" und die Tagesbilanz.
library;

/// Kalendertag als Text JJJJ-MM-TT in der Zeitzone des Geräts (Begriff "Tag").
String dateKey(DateTime time) {
  final local = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)}';
}

/// Uhrzeit als HH:MM.
String timeOfDay(DateTime time) {
  final local = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}

/// Offenes Budget = Tagesziel − gegessene kcal (Begriff "Offenes Budget").
int openBudget(int goalKcal, int consumedKcal) => goalKcal - consumedKcal;

/// Text für das offene Budget; ein negativer Wert wird als Überschreitung
/// dargestellt (US-12 AK1).
String openBudgetLabel(int open) => open >= 0 ? '$open kcal offen' : '${-open} kcal über Ziel';
