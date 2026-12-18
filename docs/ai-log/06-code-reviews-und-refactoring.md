# AI-Einsatz 6: Code-Reviews und Refactoring

- **Zeitraum:** Dezember 2026
- **Modell:** Claude Opus 5.5, jeweils als **eigene Sitzung (Subagent)** ohne den Gesprächsverlauf der implementierenden Sitzung. Der Reviewer kennt also nicht die Überlegungen, die zum Code geführt haben, sondern nur den Code und die Anforderungen.
- **Zweck:** Den von AI geschriebenen Code nach jedem Paket unabhängig prüfen lassen und am Ende Refactoring-Kandidaten finden.

## Prompt (Aufbau)

Alle Reviews hatten denselben Aufbau. Hier das Review des Foto-Teils (Paket 4, App) wörtlich:

```
Code review (read-only, do NOT modify files) of a Flutter app commit in
/home/claude/calorietracker. Run `git show 9274fbe --stat` and `git show 9274fbe`
to see the diff. Context: a student calorie tracker (Flutter web+Android,
Firebase). This commit adds photo-based meal analysis: [...]
Look for: real bugs (state after async gaps, mounted checks, cancelled requests,
wrong parsing of the callable result incl. num/int types from JSON, error
mapping), UX problems against the requirements (users must be able to correct
every AI position; AI values marked as estimates; grams from user text kept
exactly), privacy (image must not be stored), and leftovers. Ignore style nits
and missing widget tests (planned for a later phase).
Report at most 10 findings, each with: severity HIGH/MEDIUM/LOW, file:line,
problem, concrete fix. Be concise, in German.
```

Wichtig waren drei Vorgaben: **nur lesen** (der Reviewer ändert nichts), **die relevanten Anforderungen nennen** (sonst findet er nur allgemeine Probleme) und **eine Obergrenze für Funde** (sonst kommen viele Kleinigkeiten).

## Ergebnisse und Entscheidungen

| Review | Funde | übernommen | teilweise | nicht übernommen |
|---|---|---|---|---|
| Paket 1 (Login, Ziel) | 11 | 9 | – | 2 |
| Paket 2 (Suche, Speichern, Bilanz) | 11 | 11 | – | – |
| Paket 3 (Barcode) | 8 | 6 | – | 2 |
| `analyzeMeal` nach Iteration 4 | 10 | 9 | 1 | – |
| Paket 4 (App, Foto) | 10 | 9 | – | 1 |
| Paket 5 (Konto löschen) | 6 | 4 | 1 | 1 |
| **Summe** | **56** | **48** | **2** | **6** |

### Die wichtigsten übernommenen Funde

- **Doppelte Einträge ohne Internet (Paket 2, hoch).** Das Firestore-SDK speichert offline zwischen und sendet später nach. Der AI-Code meldete nach einem Timeout „Fehler“. Speicherte die Person erneut, entstand nach dem Wiederverbinden ein doppelter Eintrag. Korrektur: Verbindung vorher prüfen, Dokument-ID einmal pro Prüfdialog erzeugen, mit `set()` speichern. Ein zweiter Versuch überschreibt dann denselben Eintrag.
- **Tageslimit mit vielen Konten umgehbar (`analyzeMeal`).** Ergänzt um ein Gesamtlimit aller Konten (Kostenbremse, NFR-03).
- **Bildformat erst am Server geprüft (Paket 4, hoch).** Ein HEIC- oder GIF-Foto führte zu einer irreführenden Meldung. Die App prüft jetzt selbst Format und Größe.
- **Konto löschen: Zeitlimits passten nicht zusammen (Paket 5).** Die App gab nach 60 s auf, der Server löschte bis zu 120 s weiter. Beim nächsten Versuch meldete die App dann „Passwort falsch“, weil das Konto schon weg war.

### Nicht übernommen, mit Begründung

| Review | Vorschlag | Warum nicht |
|---|---|---|
| P1 | Registrierung soll nicht verraten, ob die E-Mail existiert | ohne diese Meldung kann die Person nicht verstehen, warum es nicht klappt; beim Login ist es verhindert (US-01 AK3) |
| P1 | Rules- und Widget-Tests | gehören in Phase 4 (systematische Tests) |
| P3 | `zxing-wasm` nicht vom CDN laden | im Browser lädt das Paket es so; selbst hosten lohnt sich für den Prototyp nicht, dokumentiert |
| P3 | Widget-Tests für den Scanner | Phase 4 |
| `analyzeMeal` | E-Mail-Bestätigung verpflichtend machen (gegen Wegwerf-Konten) | neue Funktion außerhalb des MVP; das Gesamtlimit löst das Kostenproblem |
| P4 | Text bei „Manuell erfassen“ mitnehmen (über `push` statt `pushReplacement`) | würde den Rücksprung nach dem Speichern brechen; als Einschränkung dokumentiert |
| P5 | `analyzeMeal` soll vor jeder Analyse prüfen, ob das Konto noch existiert | zusätzlicher Aufruf bei jeder Analyse; stattdessen löscht `deleteAccount` nach dem Konto noch einmal die Daten |
| P5 | lokalen Firestore-Speicher nach dem Löschen leeren (`terminate`/`clearPersistence`) | macht die Firestore-Instanz für eine neue Anmeldung unbrauchbar und ist ohne Android-Gerät nicht testbar; Phase 4 |

## Refactoring

Nach Paket 5 haben wir den Reviewer zusätzlich nach den **drei lohnendsten Refactorings** im ganzen Code gefragt (Prompt-Auszug):

```
Part B – Refactoring candidates across the whole app/lib and functions/src:
find the 3 most worthwhile refactorings (duplicated code, overly long
widgets/methods, mixed responsibilities). [...] For each: what, why, a concrete
sketch of the target code (short), and risk. Keep behavior unchanged; no new
packages.
```

| Vorschlag der AI | Entscheidung | Unterschied zum Vorschlag |
|---|---|---|
| 1. Gemeinsamer Helfer für Cloud-Function-Aufrufe (`callFunction`) | **umgesetzt** | Die Skizze der AI fing die eigenen Fehlerklassen mit `if (e is MealAnalysisException \|\| e is AccountDeletionException) rethrow` ab. Dann müsste der Helfer jeden Service kennen. Wir haben stattdessen eine gemeinsame Basisklasse `UserFacingFailure` eingeführt; die AI hatte das selbst als „besser“ angemerkt, aber nicht skizziert. |
| 2. Prüfdialog: drei parallele Listen (Positionen, Schlüssel, ungültige Zeilen) zu einem Zeilenmodell `_Row` zusammenführen, Zeilen-Widget auslagern | **umgesetzt** | Die Skizze löschte Zeilen per Index (`removeAt(i)`). Wir löschen und ersetzen über das Zeilenobjekt selbst. So kann kein veralteter Index aus einer Closure die falsche Zeile treffen, wenn die Liste sich während der Suche ändert. |
| 3. Mixin für den Ablauf „beschäftigt / Fehler / absenden“ in allen Formularen | **nicht umgesetzt** | Von der AI selbst als „Risiko mittel“ eingestuft. Jedes Formular fängt andere Fehlerarten ab; ein gemeinsamer Ablauf hätte das vereinheitlicht und damit Verhalten geändert. Der Nutzen (je ca. 10 Zeilen) rechtfertigt das nicht. |
| (klein) Functions-Instanz mit Region an einer Stelle | **umgesetzt** | wie vorgeschlagen (`appFunctions`) |

Nach dem Refactoring liefen alle 29 Unit-Tests und alle 87 E2E-Prüfungen erneut erfolgreich. Damit ist belegt, dass sich das Verhalten nicht geändert hat.
