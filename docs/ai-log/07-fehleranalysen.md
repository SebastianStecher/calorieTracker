# AI-Einsatz 7: Fehleranalyse und -behebung

- **Zeitraum:** Dezember 2026
- **Modell:** Claude Opus 5.5 (Agent-Sitzung, dieselbe wie bei der Implementierung)
- **Zweck:** Fehler, die bei den Tests auftraten, eingrenzen und beheben. Dieser Log sammelt die lehrreichsten Fälle. Mehrere davon sind Fehler **im Code, den die AI selbst geschrieben hatte**.

## Fall 1: Endloser Ladekreis nach erneuter Anmeldung (Regression durch eine AI-Korrektur)

**Symptom.** Nach Paket 2 lief der E2E-Test von Paket 1 erneut. Nach Abmelden und erneutem Anmelden drehte sich der Ladekreis endlos.

**Analyse.** Die Ursache war eine Korrektur aus dem Review von Paket 1: Daten aus dem lokalen Zwischenspeicher (`isFromCache`) sollten nicht als „kein Profil“ gelten. Die AI hatte deshalb solche Snapshots herausgefiltert. Firestore meldet aber die Bestätigung durch den Server **nicht**, wenn sich am Ergebnis nichts ändert. Ohne `includeMetadataChanges: true` kam also nie ein Snapshot, der durch den Filter ging.

**Behebung.** `snapshots(includeMetadataChanges: true)` in beiden Repositories.

**Erkenntnis.** Die Korrektur war fachlich richtig, aber unvollständig. Gefunden hat den Fehler nur der Regressionstest. Seitdem laufen nach jedem Paket **alle** E2E-Tests.

## Fall 2: Eingabefeld verliert beim Tippen den Fokus

**Symptom.** Im Prüfdialog konnte man nur eine Ziffer tippen, dann verlor das Mengenfeld den Fokus.

**Analyse.** Der erste AI-Entwurf hatte jeder Zeile `ObjectKey(position)` gegeben. Bei jeder Mengenänderung entsteht ein neues `Position`-Objekt, also auch ein neuer Schlüssel. Flutter baut das Feld dann neu auf.

**Behebung.** Ein stabiler `UniqueKey` pro Zeile. Seit dem Refactoring hängt er an `_Row` ([06](06-code-reviews-und-refactoring.md)).

## Fall 3: Funktion liefert nur im optimierten Web-Build ein falsches Ergebnis (zweimal)

**Symptom (Paket 3).** Nach den Review-Korrekturen meldete der Barcode-Scan im Release-Build „Produkt nicht gefunden“, obwohl die Datenbank mit HTTP 200 und korrekten Daten antwortete.

**Analyse.** Die AI ist schrittweise vorgegangen:

1. **Unit-Test (Dart VM): korrekt.** Die Logik stimmt also.
2. **Profile-Build: korrekt.** Nur der optimierte Release-Build ist betroffen.
3. **Hypothese A: zu aggressive Optimierung (`-O4`).** Bei einem früheren Kamera-Problem war das schon vermutet und mit `-O2`/`-O3` widerlegt worden. Ursache damals: ein veralteter Build-Cache nach dem Hinzufügen eines Pakets, behoben mit `flutter clean`.
4. **Diagnose:** Mit einer zusätzlichen `debugPrint`-Zeile funktionierte der Release-Build plötzlich. Das Verhalten hing also davon ab, wie der Compiler den Code optimiert.
5. **Eingrenzung:** Betroffen war eine lokale `final`-Variable, die in einem `try`-Block nach `await` zugewiesen und danach außerhalb gelesen wurde.

**Behebung.** Der Abruf wurde in eine eigene Funktion verlegt, die ein Record zurückgibt. Danach war der Build stabil (13/13 in zwei Läufen).

**Wiederholung (Paket 4).** Bei der Bildauswahl kam dasselbe Symptom: Im Release-Build kam sofort „Kamera oder Galerie nicht verfügbar“. Diesmal hat die AI das Muster wiedererkannt (`final XFile? file;` im `try` nach `await`) und gleich auf eine Methode mit `return` im `try` umgebaut.

**Ehrliche Einschätzung.** Die genaue Ursache im Compiler ist nicht bewiesen, nur eingegrenzt. Wir haben uns mit einer stabilen Umgehung zufriedengegeben und das in [implementation.md](../implementation.md#5-bekannte-einschränkungen-und-offene-punkte) dokumentiert.

## Fall 4: Falsche Beschriftung beim Konto löschen

**Symptom.** Der E2E-Test von Paket 5 fand den Button „Konto endgültig löschen“ nicht mehr, nachdem er das Passwort leer gelassen hatte.

**Analyse.** Der AI-Code zeigte „Erneut versuchen“, sobald irgendeine Fehlermeldung da war, also auch bei „Bitte das Passwort eingeben“. Das ist für Nutzer:innen irreführend.

**Behebung.** „Erneut versuchen“ erscheint nur nach einem Fehler am Server. Das Review hat danach noch einen Sonderfall gefunden: Auch eine zu alte Anmeldung ist kein Serverfehler.

## Fall 5: Fehler im Test, nicht in der App

Nicht jeder rote Test war ein App-Fehler. Die AI hat in diesen Fällen zuerst Screenshots der App geprüft und erst dann den Test angepasst:

- Der Test wartete auf eine Überschrift, die der schnell erscheinende Dialog verdeckte (Paket 3).
- Flutter-Web legt das echte Eingabefeld erst bei Fokus an. `input_value()` war deshalb leer, obwohl die App 150 g anzeigte (Paket 4).
- Playwrights `fill()` kam bei Flutter-Textfeldern nicht immer an. Das Skript tippt jetzt wie ein Mensch (Klick, alles markieren, tippen).

Wir halten das fest, weil ein unkritisch „repariertes“ Testskript einen echten Fehler verdecken kann. Vor jeder Testanpassung wurde deshalb belegt, dass die App sich richtig verhält.

## Fall 6: Kleine Korrekturen am generierten Code

- **TypeScript:** `const numbers = []` wurde als `never[]` erkannt. Korrigiert zu `const numbers: string[] = []`.
- **Unit-Test der AI falsch:** Ein Test erwartete `fromUserText: true` ohne Nutzertext. Nach der Review-Regel (nur mit Beleg im Text) war der Test falsch, nicht der Code. Angepasst auf Text „150 g Reis“.
- **Navigation:** Im Barcode-Scanner verlor `pushReplacement` das Suchergebnis. Korrigiert zu `push`.
