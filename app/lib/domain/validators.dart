/// Eingabeprüfungen für Formulare.
///
/// Jede Funktion gibt `null` zurück, wenn die Eingabe gültig ist, sonst eine
/// Fehlermeldung auf Deutsch. Dieses Format erwartet Flutter direkt im
/// `validator` eines `TextFormField`.
library;

/// Gültiger Bereich für das Tagesziel (US-02 AK1).
const int minDailyGoalKcal = 800;
const int maxDailyGoalKcal = 6000;

/// Mindestlänge des Passworts (US-01 AK1).
const int minPasswordLength = 8;

// Bewusst einfache Prüfung: genau ein @, etwas davor, ein Punkt in der Domain.
// Ob die Adresse wirklich existiert, kann nur eine Bestätigungs-Mail zeigen.
final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Bitte E-Mail-Adresse eingeben.';
  if (!_emailPattern.hasMatch(email)) return 'Bitte eine gültige E-Mail-Adresse eingeben.';
  return null;
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Bitte Passwort eingeben.';
  if (password.length < minPasswordLength) {
    return 'Das Passwort muss mindestens $minPasswordLength Zeichen haben.';
  }
  return null;
}

/// Prüft das Tagesziel. Erlaubt sind nur ganze Zahlen von 800 bis 6000.
String? validateDailyGoal(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Bitte ein Tagesziel eingeben.';
  // Nur Ziffern: int.tryParse allein würde auch "+2200" oder "0x7D0" annehmen.
  if (!RegExp(r'^\d+$').hasMatch(text)) return 'Bitte eine ganze Zahl eingeben.';
  final kcal = int.parse(text);
  if (kcal < minDailyGoalKcal || kcal > maxDailyGoalKcal) {
    return 'Das Tagesziel muss zwischen $minDailyGoalKcal und $maxDailyGoalKcal kcal liegen.';
  }
  return null;
}
