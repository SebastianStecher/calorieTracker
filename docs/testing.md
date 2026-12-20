# Testen und Qualitätssicherung (Phase 4)

Dieses Dokument beschreibt, wie der Prototyp geprüft wird und mit welchem Ergebnis. Es umfasst Teststrategie, Testumfang, Werkzeuge, Ergebnisse und Qualitätsmetriken, die gefundenen Fehler mit ihren Ursachen sowie den AI-Code-Review. Die Prompts und unveränderten AI-Ausgaben stehen in [ai-log/08](ai-log/08-testfallgenerierung.md) (Testfallgenerierung) und [ai-log/09](ai-log/09-code-review-phase4.md) (Code-Review).

## Kurzfassung

| | Ergebnis |
|---|---|
| Automatisierte Tests | **114** Tests, alle bestanden: 43 Unit-Tests Functions, 47 Unit- und Widget-Tests App, 24 Integrationstests gegen die Firebase-Emulatoren |
| Vollständiger MVP-Anwendungsfall | automatisiert über alle Backend-Komponenten (IT-3) und manuell in der App (Systemtest, Abschnitt 3.5) |
| Testabdeckung (Zeilen) | Functions 62 % nur durch Unit-Tests; die restlichen Dateien decken die Integrationstests ab. App 48 % der von Tests geladenen Dateien, geschätzt 25–30 % der ganzen App (Abschnitt 6.2) |
| Mutationstest | 15 von 15 absichtlich eingebauten Fehlern werden von den Tests erkannt; vorher 13 von 14 |
| Gefundene Fehler | 7 Fehler im Code (B-1 bis B-7) und 1 Mangel in einem Test (B-8), alle behoben und mit Test abgesichert |
| AI-Code-Review | 14 Funde: 5 behoben, 2 teilweise, 4 als offene Punkte, 3 begründet nicht übernommen |

## 1. Teststrategie

### 1.1 Grundsätze

1. **Anforderungsbasiert.** Jeder Test nennt die Anforderung, die er prüft (US-xx AKy, NFR-xx, FR-xx), im Testnamen oder Kommentar. Abschnitt 4 zeigt die Zuordnung pro Must-Story. Erwartete Werte kommen aus der Anforderung, nicht aus dem Code. Steht in der Anforderung „30 Analysen pro Tag“, prüft der Test die Zahl 30 und nicht die Konstante `DAILY_LIMIT` (warum, zeigt B-8).
2. **Positiv, negativ, Grenzwert.** Zu jedem geprüften Verhalten gehören erlaubte Fälle, verbotene Fälle und die Grenzen auf beiden Seiten, z. B. 799/800 und 6000/6001 kcal, 0/1/50/51 Positionen, 500/501 Zeichen, 300/301 s.
3. **Unabhängige Prüfung der AI.** Code und Tests aus Phase 3 hat großteils dieselbe AI geschrieben. Damit Tests nicht dieselben falschen Annahmen wiederholen wie der Code, haben wir drei Gegenmittel eingesetzt:
   - Die AI-Testfälle wurden **ohne Codekenntnis** aus den Anforderungen erzeugt (Black-Box, [ai-log/08](ai-log/08-testfallgenerierung.md)).
   - Der Code-Review lief in einer **eigenen Sitzung** ([ai-log/09](ai-log/09-code-review-phase4.md)).
   - Der **Mutationstest** prüft die Tests selbst (Abschnitt 6.3).
4. **Erst rot, dann grün.** Wird ein Fehler gefunden, schreiben wir zuerst einen Test, der ihn zeigt, und korrigieren dann den Code. Den Test passen wir nie an den Code an, nur an die Anforderung (B-8 ist ein Testfehler und als solcher dokumentiert).
5. **Reproduzierbar ohne Konto.** Alle automatisierten Tests laufen ohne Google-Konto, ohne Internet zu Firebase und ohne Rechnerabhängigkeiten. Integrationstests starten und beenden die Emulatoren selbst (`emulators:exec`) und legen für jeden Test eigene, zufällige Konten an.

### 1.2 Testebenen

| Ebene | Was wird geprüft | Werkzeug | Abhängigkeiten |
|---|---|---|---|
| **Unit (Functions)** | Kernlogik von `analyzeMeal` und `deleteAccount`: Eingabeprüfung, Prüfung der KI-Antwort, Tageslimit-Logik, Demo-KI, Prompt, Fehlerzuordnung | vitest | keine; Firebase und KI durch Attrappen ersetzt |
| **Unit (App)** | Berechnung (FR-06), Validierung, Bildprüfung, Auswertung von Open Food Facts, Fehlermeldungen | flutter_test, `MockClient` aus `package:http` | keine |
| **Widget (App)** | Prüfdialog (US-06) und Ersteinrichtung (US-02): Anzeige, Neuberechnung, Sperren von „Speichern“, Abbrechen | flutter_test | Firestore durch Attrappe (`implements EntryRepository`) ersetzt |
| **Integration** | Zusammenspiel der echten Firebase-Teile: App-SDK → Functions → Firestore, Security Rules, Auth | vitest, Firebase JS SDK, `@firebase/rules-unit-testing`, Firebase Emulator Suite | Emulatoren (Java 25) |
| **System (manuell)** | Kompletter Ablauf in der laufenden App im Browser, inkl. echter Open-Food-Facts-API | Checkliste | Emulatoren, Internet |

**Warum diese Aufteilung.** Die Logik, in der Fehler am teuersten sind (Limit, Prüfung der KI-Antwort, Löschen), liegt in Kernfunktionen ohne Firebase. Diese decken schnelle Unit-Tests vollständig ab. Was Unit-Tests grundsätzlich nicht zeigen können, ist, ob die echten Teile zusammenpassen. Prüft die Function wirklich die Anmeldung? Erlauben die Rules, was die App schreibt, und verbieten sie, was ein manipulierter Client versucht? Hält die Transaktion bei gleichzeitigen Aufrufen? Das prüfen die Integrationstests. Der schwerste Fehler dieser Phase (B-1) lag genau dort.

### 1.3 Was bewusst nicht automatisiert getestet wird

| Bereich | Grund | Ersatz |
|---|---|---|
| Echte KI (Gemini), Testserie FR-05 | kein Firebase-Projekt im Blaze-Tarif (implementation.md, Abschnitt 5) | Demo-KI mit derselben Schnittstelle; `VertexAnalyzer` mit simuliertem Client per Unit-Test |
| Kamera und Barcode-Erkennung | braucht Gerät bzw. Kamera | Systemtest mit eingetipptem Barcode; Auswertung per Unit-Test |
| Open Food Facts live | externer Dienst, Ergebnisse ändern sich, Rate-Limit | `MockClient` im Unit-Test, live nur im Systemtest |
| Offline-Verhalten (NFR-08) | lässt sich mit den Emulatoren nicht zuverlässig simulieren | offener Punkt (Abschnitt 9) |
| Android-Gerät (NFR-07) | kein Testgerät eingebunden | offener Punkt |

## 2. Werkzeuge

| Werkzeug | Version | Zweck |
|---|---|---|
| vitest | 5.1 | Unit- und Integrationstests der Functions |
| @vitest/coverage-v8 | 5.1 | Testabdeckung der Functions |
| Firebase Emulator Suite (firebase-tools) | 16.0 | Auth-, Firestore- und Functions-Emulator für die Integrationstests |
| @firebase/rules-unit-testing | 6.0 | Tests der Security Rules |
| firebase (JS SDK) | 13.5 | Integrationstests rufen Firestore und Functions so auf wie die App |
| flutter_test, `flutter analyze` | Flutter 3.50 (Dart 3.14) | Unit- und Widget-Tests der App, statische Analyse |
| eigenes Skript `functions/test/mutation-check.mjs` | – | Mutationstest (Abschnitt 6.3) |

Für den Mutationstest haben wir zuerst das verbreitete Werkzeug Stryker probiert. Es meldete mit vitest 5 unplausible Ergebnisse (0 % erkannte Mutanten für `analyzeMealCore.ts`, obwohl ein von Hand eingebauter Fehler dort sofort zwei Tests rot machte). Deshalb haben wir einen kleinen, nachvollziehbaren Mutationstest selbst geschrieben.

## 3. Testumfang

### 3.1 Unit-Tests Functions (43)

Liegen neben dem Code in `functions/src/**/*.test.ts`. Die 42 Tests aus Phase 3 haben wir übernommen und einen Grenzwert-Test ergänzt (B-3). Einen Test haben wir korrigiert (B-8). Schwerpunkte:
- **Eingabeprüfung:** fehlendes Bild, Data-URL, falsches Format, über 2 MB, Text über 500 Zeichen
- **Prüfung der KI-Antwort (FR-04):** kein Objekt, falsche Typen, unplausible Werte, über 20 Positionen, Makros über 100 g
- **Tageslimit:** 31. Anfrage, ungültige Anfrage zählt nicht, Ausfall wird zurückgebucht, Konfigurationsfehler nicht
- **Zeitzone:** `todayInVienna`
- **Demo-KI und Prompt:** Text als Daten abgegrenzt
- **`VertexAnalyzer`:** Zeitlimit, ungültiges JSON
- **`deleteAccountCore`:** Reihenfolge, Wiederholbarkeit, 5-Minuten-Grenze

### 3.2 Unit- und Widget-Tests App (47)

Liegen in `app/test/`. Neu in Phase 4:

| Datei | Tests | Prüft |
|---|---|---|
| `entry_editor_test.dart` (neu) | 7 | **Prüfdialog (US-06):** Kennzeichnung „KI-Schätzung“ und „vom Nutzer angegeben“; Summe; Neuberechnung bei Mengenänderung; ungültige Mengen 0, leer, 5001 sowie Grenzen 1 und 5000; leerer Eintrag nicht speicherbar; „Abbrechen“ speichert nichts; „Speichern“ speichert genau einmal die korrigierten Werte; Abbrechen während des Speicherns gesperrt (B-7) |
| `goal_screen_test.dart` (neu) | 3 | **Ersteinrichtung (US-02):** Grenzwerte 799/800/6000/6001 in der Oberfläche, Hinweis NFR-06 (B-5) |
| `food_database_service_test.dart` | +5 | Überlastung von Open Food Facts (B-2): 503 → zweiter Versuch, zweimal 503 → verständliche Meldung, 502/504 auch beim Barcode, 429 und 500 ohne Wiederholung |
| `nutrition_test.dart` | +3 | Plausibilität der Makros aus Open Food Facts (B-6) inkl. Grenzwerte 0, 100 und Summe 105 g |

Aus Phase 3 kommen 29 Tests zu Berechnung (FR-06), Tagesbilanz, Validierung, Bildprüfung, Fehlermeldungen und der Auswertung von Open Food Facts.

### 3.3 Integrationstests (24)

Liegen in `functions/test/integration/` und laufen gegen die Firebase-Emulatoren mit dem Demo-Projekt. Gestartet werden sie mit `npm run test:integration` (Abschnitt 5).

Die Browser-E2E-Skripte, die in Phase 3 bei der Entwicklung liefen (implementation.md, Abschnitt 1), wurden nicht ins Repository übernommen und sind damit nicht reproduzierbar. Ihre Aufgabe übernehmen jetzt IT-3 (vollständiger Ablauf über alle Backend-Komponenten), die Widget-Tests (Oberfläche) und der manuelle Systemtest (Abschnitt 3.5).

**IT-1 `analyzeMeal`: App-SDK → Functions → Firestore** (`analyzeMeal.int.test.ts`, 8 Tests)

| Test | Anforderung | Art |
|---|---|---|
| IT-1.1 Ohne Anmeldung: `unauthenticated`, Zähler unverändert | NFR-02 | negativ |
| IT-1.2 Foto + „150 g Reis gewogen, 1 EL Olivenöl“: Reis genau 150 g und „vom Nutzer angegeben“, Öl 5–20 g als Schätzung, `remainingToday` 29, Zähler pro Person und gesamt +1, Ablaufdatum 7 Tage | US-04 AK2–AK4, NFR-03 | positiv |
| IT-1.3 Ungültige Eingaben (kein Bild, PNG als JPEG ausgegeben, 501 Zeichen): `invalid-argument`, kein Kontingent verbraucht | US-04 AK1, FR-03 | negativ, Grenzwert |
| IT-1.4 Nichts erkannt: `not-found` mit Grund `NO_FOOD_DETECTED`, Versuch zählt | US-03 AK3, NFR-03 | negativ |
| IT-1.5 Zähler auf 29: 30. Anfrage geht (`remainingToday` 0), 31. → `resource-exhausted`, Zähler bleibt 30 | NFR-03 | Grenzwert |
| IT-1.6 Gesamtlimit erreicht: auch ein neues Konto wird abgelehnt | NFR-03 | Sicherheit |
| IT-1.7 `remainingToday` berücksichtigt das Gesamtlimit | NFR-03 | Grenzwert (B-4) |
| IT-1.8 6 gleichzeitige Anfragen bei 3 freien: genau 3 erfolgreich, Zähler genau 30 | NFR-03 | Sicherheit |

**IT-2 Security Rules** (`rules.int.test.ts`, 13 Tests)
- **Profil:**
  - Grenzwerte 800/6000 erlaubt, 799/6001, Kommazahl und Text verboten
  - Zusatzfeld `isAdmin` und Zeitstempel vom Client verboten
  - fremdes Profil weder lesbar noch schreibbar, ohne Anmeldung gar nichts
  - Löschen nur über die Function
- **Einträge:**
  - gültiger Eintrag erlaubt
  - 0 und 51 Positionen verboten, 1 und 50 erlaubt
  - falsches Datumsformat, negatives oder nicht ganzzahliges `totalKcal`, alter Zeitstempel und Zusatzfeld verboten
  - fremde Einträge gesperrt
  - Ändern und Löschen verboten
  - erneutes Speichern mit unverändertem Inhalt erlaubt, mit geändertem Inhalt verboten (B-1)
- **KI-Zähler:**
  - eigener Zähler lesbar, aber nicht schreib-, rücksetz- oder löschbar
  - fremder Zähler und Gesamtzähler gesperrt

**IT-3 Vollständiger MVP-Anwendungsfall** (`mvpFlow.int.test.ts`, 3 Tests). Der Test spielt das Demo-Szenario aus [mvp.md](mvp.md) mit denselben SDK-Aufrufen wie die App durch:
1. registrieren
2. Tagesziel 2200
3. Foto + Text analysieren
4. Hähnchen von 120 auf 100 g korrigieren
5. speichern
6. Tagesbilanz abfragen: 476 kcal gegessen, **1724 kcal offen**, von Hand nachgerechnet
7. Konto löschen
8. prüfen, dass keine Daten unter `users/{uid}` übrig sind und die alte Anmeldung scheitert
9. dieselbe E-Mail neu registrieren

Dazu kommen zwei Tests:
- `deleteAccount` mit fremder uid im Aufruf löscht nur den Aufrufer.
- Ohne Anmeldung: `unauthenticated`.

### 3.4 Herkunft der Testfälle

Die AI hat 60 Testfälle aus den Anforderungen erzeugt ([ai-log/08](ai-log/08-testfallgenerierung.md)). Die Rules-Tests (IT-2) und große Teile von IT-1 und IT-3 gehen darauf zurück. Jeder übernommene Fall wurde geprüft und angepasst, mehrere erwartete Werte haben wir neu berechnet. Sieben Ergebnisse der AI waren fehlerhaft oder unbrauchbar, darunter ein Rechenfehler in einem erwarteten Ergebnis. Die Details stehen im Log.

### 3.5 Manueller Systemtest

Am 20.12.2026 lief ein manueller Systemtest der laufenden App: Chrome, lokale Emulatoren, echtes Open Food Facts. Grundlage war eine Checkliste mit allen Akzeptanzkriterien der 9 Must-Stories:
- Registrierung und Ziel
- Foto + Text → Prüfdialog → Korrektur und Ersetzen → Speichern → Tagesbilanz inkl. Überschreitung
- Suche
- Barcode, gültig und erfunden
- Konto löschen mit erneuter Registrierung

**Ergebnis:** Alle Punkte erfüllt, mit einer Abweichung. Die Suche meldete beim ersten Versuch „Die Lebensmitteldatenbank meldet einen Fehler (503)“, der zweite Versuch lieferte Treffer. Das wurde als Fehler B-2 aufgenommen und behoben.

Außerdem gab es Probleme beim Einrichten unter Windows, die ins README eingeflossen sind: Java 25 für firebase-tools 16 und das Zeitlimit beim Laden der Functions.

## 4. Rückverfolgbarkeit: Anforderung → Tests

| Anforderung | Unit (Functions) | Unit/Widget (App) | Integration | System |
|---|---|---|---|---|
| US-01 Registrierung/Login | – | `validators_test` (E-Mail, ≥ 8 Zeichen), `account_test` (gleiche Meldung bei unbekannter E-Mail und falschem Passwort) | IT-3 (Registrierung, Anmeldung nach Löschen scheitert) | ✔ |
| US-02 Tagesziel | – | `validators_test`, `goal_screen_test` (799/800/6000/6001) | IT-2 Profil (Grenzwerte in den Rules), IT-3 | ✔ |
| US-03 Foto erfassen | `analyzeMealCore.test` (Eingabe, FR-04, Fehlerfälle) | `meal_analysis_test` (Meldungen AK3), `image_check_test` | IT-1.2, IT-1.4 | ✔ |
| US-04 Text zum Foto | `analyzeMealCore.test` (Gramm exakt, EL, `fromUserText` nur mit Zahl im Text) | `entry_editor_test` (Kennzeichnung) | IT-1.2, IT-1.3 (501 Zeichen) | ✔ |
| US-06 Prüfen und korrigieren | – | `entry_editor_test` (7 Tests), `nutrition_test` (FR-06) | IT-2 Einträge (≥ 1 Position, B-1), IT-3 | ✔ |
| US-08 Suche | – | `food_database_service_test`, `nutrition_test` | – (externer Dienst) | ✔ |
| US-09 Barcode | – | `food_database_service_test` (404, 503), `nutrition_test` | – (externer Dienst, Kamera) | ✔ (eingetippt) |
| US-12 Tagesübersicht | – | `nutrition_test` (offenes Budget, „über Ziel“) | IT-3 (Abfrage des Tages, Bilanz) | ✔ |
| US-22 Konto löschen | `deleteAccountCore.test` (5-min-Grenze, Reihenfolge, Wiederholbarkeit) | `account_test` | IT-3 (alle Daten weg, nur Aufrufer, ohne Anmeldung) | ✔ |
| NFR-02 Zugriffsschutz | – | – | IT-1.1, IT-2 (fremde Daten, Zusatzfelder), IT-3 | – |
| NFR-03 Tageslimit/Kosten | `analyzeMealCore.test`, `todayInVienna` | – | IT-1.2 bis IT-1.8, IT-2 Zähler | – |
| NFR-06 Kennzeichnung/Hinweis | – | `entry_editor_test`, `goal_screen_test` | – | ✔ |
| NFR-08 ohne Verbindung | – | `food_database_service_test` (keine Verbindung) | – | offen (Abschnitt 9) |

## 5. Tests ausführen

Voraussetzungen wie im [README](../README.md#voraussetzungen): Node 22, Java 25, Firebase CLI, Flutter 3.38.

```bash
cd functions
npm install
npm test                     # 43 Unit-Tests, ca. 2 s
npm run test:coverage        # mit Testabdeckung → functions/coverage/index.html
npm run test:integration     # baut die Functions, startet die Emulatoren, 24 Tests, beendet die Emulatoren (ca. 30 s)
node test/mutation-check.mjs # Mutationstest, ca. 5 min (startet die Emulatoren mehrmals)

cd ../app
flutter test                 # Unit- und Widget-Tests
flutter test --coverage      # → app/coverage/lcov.info
```

Hinweise:
- Für `test:integration` und den Mutationstest dürfen **keine Emulatoren laufen**, sonst sind die Ports belegt.
- Die Integrationstests setzen das Zeitlimit beim Laden der Functions selbst auf 60 s (`cross-env FUNCTIONS_DISCOVERY_TIMEOUT=60`). Das macht sie auch unter Windows stabil.
- Jeder Testlauf legt eigene, zufällige Konten an. Die Tests hängen nicht von einer Reihenfolge oder von Daten früherer Läufe ab.

## 6. Ergebnisse und Qualitätsmetriken

### 6.1 Testergebnisse

| Testart | Anzahl | Ergebnis | Laufzeit |
|---|---|---|---|
| Unit Functions | 43 | 43 bestanden | ca. 2 s |
| Unit/Widget App | 47 | 47 bestanden | ca. 12 s |
| Integration | 24 | 24 bestanden | ca. 14 s (plus Start der Emulatoren) |
| Mutationstest | 15 Mutanten | 15 erkannt | ca. 5 min |

### 6.2 Testabdeckung

**Functions (nur Unit-Tests, `npm run test:coverage`):**

| Datei | Zeilen | Zweige | Anmerkung |
|---|---|---|---|
| `meal/analyzeMealCore.ts` | 100 % | 100 % | Kernlogik vollständig |
| `account/deleteAccountCore.ts` | 100 % | 100 % | |
| `meal/prompt.ts` | 100 % | 100 % | |
| `meal/analyzer.ts` (Demo-KI) | 100 % | 63 % | nicht abgedeckt: „kein essen“ (prüft IT-1.4) und Text mit unbekannten Lebensmitteln |
| `meal/vertexAnalyzer.ts` | 94 % | 63 % | nicht abgedeckt: Erstellen des echten Google-Clients (nur mit Cloud-Projekt) und eine Antwort ganz ohne Text |
| `meal/schemas.ts` | 73 % | 44 % | nicht abgedeckt: PNG- und WebP-Erkennung am Server |
| `meal/usageLimit.ts` | 17 % | 6 % | `FirestoreUsageCounter` braucht Firestore → **IT-1.2 bis IT-1.8** |
| `analyzeMeal.ts`, `deleteAccount.ts`, `index.ts` | 0 % | 0 % | Firebase-Anbindung → **IT-1, IT-3** |
| **gesamt** | **62 %** | **49 %** | |

**App (`flutter test --coverage`):**

| Bereich | Zeilen | Anmerkung |
|---|---|---|
| `domain/` (Berechnung, Validierung, Bildprüfung) | 89 % | |
| `widgets/` (u. a. `position_tile.dart` 100 %, `disclaimer.dart` 100 %) | 89 % | |
| `models/` (`position.dart` 97 %, `food_product.dart` 77 %) | 75 % | |
| `services/` (`food_database_service.dart` 83 %, `meal_analysis_service.dart` 74 %) | 50 % | `auth_service.dart` und `callable.dart` rufen direkt Firebase auf |
| `screens/` (`goal_screen.dart` 93 %, `entry_editor_screen.dart` 74 %) | 34 % | Suche und Barcode-Scanner nur geladen, nicht geöffnet |
| `repositories/` | 0 % | reine Firestore-Aufrufe; im Widget-Test durch eine Attrappe ersetzt, ihre Wirkung prüfen IT-2 und IT-3 |
| **gesamt (von Tests geladene Dateien)** | **48 %** (327 von 677 Zeilen) | |

Flutter zählt nur Dateien, die mindestens ein Test lädt. 12 Dateien kommen in der Zahl gar nicht vor:
- Startseite, Foto-Aufnahme, Login, Registrierung, Konto löschen, Einstellungen, `AuthGate`
- Start- und Hilfsdateien wie `main.dart` und `firebase_bootstrap.dart`

Bezogen auf die ganze App liegt die Zeilenabdeckung deshalb grob bei **25–30 %** (Schätzung über die Zeilenzahl dieser Dateien). Diese Bildschirme hängen direkt an Firebase Auth, Firestore-Streams oder Kamera und Bildauswahl. Geprüft wurden sie im manuellen Systemtest; ihre Backend-Seite decken IT-1 bis IT-3 ab.

**Statische Analyse (`flutter analyze`):** 0 Fehler und 0 Warnungen. Es gibt 17 Hinweise, alle von derselben Art: Seit Flutter 3.47 ist der Import `package:flutter/material.dart` als veraltet markiert (Nachfolger `material_ui`). Das betrifft den ganzen bestehenden Code und ist kein Fehler; die Umstellung haben wir bewusst nicht kurz vor der Abgabe gemacht.

### 6.3 Mutationstest: prüfen die Tests wirklich etwas?

Testabdeckung sagt nur, welcher Code *ausgeführt* wurde, nicht, ob ein Fehler dort *bemerkt* würde. Ein Test ohne sinnvolle Prüfung (`expect`) erreicht dieselbe Abdeckung wie ein guter. Deshalb haben wir zusätzlich einen Mutationstest gemacht. Das Skript `functions/test/mutation-check.mjs` baut nacheinander 15 typische Fehler in Code und Rules ein und prüft jeweils, ob mindestens ein Test rot wird:

| Mutant | Eingebauter Fehler | Gefunden durch |
|---|---|---|
| M1 | leere KI-Antwort nicht als „nichts erkannt“ gemeldet | Unit |
| M2 | „vom Nutzer angegeben“ ungeprüft vom Modell übernommen | Unit |
| M3 | erst zählen, dann prüfen | Unit |
| M4 | Ausfall der KI wird nicht zurückgebucht | Unit |
| M5 | Freitext-Grenze 501 statt 500 | Unit |
| M6 | „frisch angemeldet“ 301 statt 300 s | Unit (**erst nach Korrektur B-8**) |
| M7 | Tageswechsel in UTC statt Wiener Zeit | Unit |
| M8 | Off-by-one: `>` statt `>=` beim Limit | Integration IT-1.5 |
| M9 | Gesamtlimit fehlt | Integration IT-1.6 |
| M10 | `analyzeMeal` ohne Anmeldungsprüfung | Integration IT-1.1 |
| M11 | Rules: jede angemeldete Person sieht fremde Daten | Integration IT-2 |
| M12 | Rules: Eintrag ohne Positionen erlaubt | Integration IT-2 |
| M13 | Rules: App darf ihren KI-Zähler schreiben | Integration IT-2 |
| M14 | Rules: Wiederholung darf Inhalt ändern (Fix B-1 zu weit) | Integration IT-2 |
| M15 | Tageslimit-Konstante 31 statt 30 | Integration IT-1.2/IT-1.5 (**erst nach Korrektur B-8**) |

**Ergebnis:**
- Im ersten Lauf hat **M6 überlebt**: Der Test aus Phase 3 rechnete mit der Konstante des Codes. Das wurde Fehler B-8.
- Nach der Korrektur und mit dem neuen Mutanten M15 wurden **15 von 15** erkannt.
- **M8 bis M14 finden nur die Integrationstests.** Ohne sie wären der Off-by-one-Fehler beim Limit, eine fehlende Anmeldungsprüfung und offene Security Rules unbemerkt geblieben, obwohl die Unit-Tests die Kernlogik zu 100 % abdecken.

### 6.4 Interpretation

- **Abdeckung ist nicht Qualität.** `analyzeMealCore.ts` hatte schon in Phase 3 100 % Zeilenabdeckung. Trotzdem steckte darin der Grenzwertfehler B-3, weil kein Test die Grenze genau traf. Umgekehrt hat `usageLimit.ts` nur 17 % Unit-Abdeckung, ist aber durch sieben Integrationstests und drei Mutanten (M8, M9, M15) gut geprüft. Eine einzelne Prozentzahl hätte beides falsch dargestellt.
- **Die wichtigsten Fehler lagen zwischen den Komponenten.** B-1 (App ↔ Rules) und B-4 (Function ↔ App-Anzeige) zeigen sich erst im Zusammenspiel. Dass die Security Rules in Phase 3 gar nicht getestet waren, war die größte Lücke der bisherigen Teststrategie.
- **Grenzen der Aussagekraft.** Die Mutanten haben wir selbst ausgewählt, und zwar nach den Anforderungen, die uns am wichtigsten sind. 100 % heißt also: Die Tests finden diese 15 Fehlerarten. Es heißt nicht, dass sie jeden Fehler finden. Die echte KI, Android und das Offline-Verhalten sind gar nicht automatisiert geprüft (Abschnitt 1.3).

## 7. Gefundene Fehler und Behebung

| Nr. | Fehler | Gefunden durch | Ursache | Behebung | Absicherung |
|---|---|---|---|---|---|
| **B-1** (hoch) | Zweiter Speicherversuch desselben Eintrags (z. B. nach „Keine Verbindung“, obwohl der erste angekommen ist) wird mit `permission-denied` abgelehnt; die Person sieht endlos „Speichern fehlgeschlagen“ und legt den Eintrag womöglich doppelt an | AI-Code-Review, Fund 1; bestätigt durch roten Integrationstest | In Phase 3 bekam die App eine feste Eintrags-ID, damit eine Wiederholung „denselben Eintrag überschreibt“. Die Rules aus Phase 2 erlaubten aber nur `create`. Beide Seiten waren für sich korrekt, und es gab keinen Test des Zusammenspiels. | Rules: `update` erlaubt, wenn sich außer `createdAt` nichts ändert | IT-2 „erneutes Speichern …“ (rot → grün), Mutant M14 |
| **B-2** | Suche/Barcode zeigt bei kurzzeitiger Überlastung von Open Food Facts „meldet einen Fehler (503)“; der zweite Versuch klappt | manueller Systemtest | Der Dienst ist kostenlos und zeitweise überlastet. Der Code behandelte 503 wie jeden anderen Fehler. | Bei 502/503/504 einmal automatisch nach 1 s wiederholen (429 bewusst nicht), danach verständliche Meldung „gerade überlastet“ | 5 Unit-Tests mit `MockClient` |
| **B-3** | Ein Bild mit genau 2 MB wird vom Server abgelehnt, obwohl die App es erlaubt („Foto oder Text konnte nicht verarbeitet werden“) | AI-Code-Review, Fund 11; bestätigt durch roten Grenzwert-Test | Die Größe wurde als `Base64-Länge × 3/4` geschätzt; die Füllzeichen `=` zählten mit. App und Server prüften dieselbe Regel unterschiedlich. | `Buffer.byteLength(…, "base64")` liefert die echte Byte-Zahl | Unit-Test „genau 2 MB / 1 Byte mehr“ |
| **B-4** | App zeigt „Heute noch 25 Analysen möglich“, obwohl das Gesamtlimit aller Konten schon fast erreicht ist | AI-Code-Review, Fund 2 | `remainingToday` rechnete nur mit dem persönlichen Limit | Minimum aus persönlichem und gesamtem Rest | IT-1.7 |
| **B-5** | Hinweis „keine Ernährungs- oder Gesundheitsberatung“ (NFR-06) fehlt in der App | AI-Code-Review, Fund 6 | NFR-06 hat zwei Teile. Phase 3 hat nur den ersten umgesetzt (Kennzeichnung der KI-Werte) und die Anforderung trotzdem als erfüllt gemeldet. | Hinweis bei der Ersteinrichtung und in den Einstellungen | `goal_screen_test` |
| **B-6** | Unplausible Makros aus Open Food Facts (z. B. 250 g Protein pro 100 g, mg statt g) landen im Tagebuch | AI-Code-Review, Fund 10 | Die Plausibilitätsprüfung gab es nur für kcal; für KI-Werte prüfte der Server die Makros, für Datenbankwerte die App nicht | Gleiche Regel wie am Server: je 0–100 g, Summe ≤ 105 g, sonst wird das Produkt verworfen | 3 Unit-Tests mit Grenzwerten |
| **B-7** | „Abbrechen“ während des Speicherns schließt den Dialog, der Eintrag wird trotzdem gespeichert (widerspricht US-06 AK4) | AI-Code-Review, Fund 9 | Abbrechen-Knopf und Zurück-Taste waren während der laufenden Anfrage aktiv | Während des Speicherns gesperrt (`PopScope`, Knopf deaktiviert) | Widget-Test inkl. System-Zurück-Taste |
| **B-8** (Test) | Der Test „akzeptiert genau 5 Minuten“ hätte einen falschen Grenzwert im Code nicht bemerkt; dasselbe galt für den neuen Integrationstest zum Tageslimit | Mutationstest (M6) | Der von der AI in Phase 3 geschriebene Test berechnete die Grenze aus derselben Konstante wie der Code. Test und Code teilten sich also die Annahme, statt die Anforderung (300 s, 30 Analysen) zu prüfen. Genau davor warnt die Aufgabenstellung („Independent Validation“). | Tests prüfen jetzt die Zahlen aus der Anforderung | Mutanten M6 und M15 werden erkannt |

## 8. AI-Code-Review

Der Review wurde in einer eigenen AI-Sitzung durchgeführt, mit allen fünf Kategorien der Aufgabenstellung. Er umfasste `functions/src`, `firestore.rules` und `app/lib`. Prompt, vollständige Ausgabe und die Bewertung jedes einzelnen Fundes stehen in [ai-log/09](ai-log/09-code-review-phase4.md).

| Kategorie | Funde | davon behoben |
|---|---|---|
| 1 Bugs und Logikfehler | 1 (hoch), 3, 4, 6, 9, 13 | 1, 6, 9, teilweise 4 |
| 2 Fehlerbehandlung und Eingabevalidierung | 3, 7, 10, 11 | 10, 11 |
| 3 Sicherheit (inkl. Kosten) | 2, 5, 8 | teilweise 2 |
| 4 Codequalität und Wartbarkeit | 13, 14 | – (begründet) |
| 5 Komplexität und Duplikation | 12 | – (begründet) |

Einige Funde gehören zu zwei Kategorien. **Unsere Bewertung in einem Satz:** Alle 14 Funde waren berechtigt, keiner war erfunden. Der wichtigste (B-1) war ein echter Fehler, den weder Unit-Tests noch die vorherigen Reviews gefunden hatten. Der Review hat aber auch drei Probleme übersehen, die andere Prüfungen gefunden haben (B-2, B-8, Passwortlänge). Als alleiniger Qualitätsnachweis hätte er also nicht gereicht.

## 9. Bekannte Einschränkungen und offene Punkte

Zusätzlich zu [implementation.md, Abschnitt 5](implementation.md#5-bekannte-einschränkungen-und-offene-punkte):

| Punkt | Quelle | Bewertung |
|---|---|---|
| Ohne Verbindung zeigt die Startseite einen endlosen Ladekreis statt eines Hinweises (NFR-08) | Review, Fund 3 | **höchste Priorität:** Verstößt gegen NFR-08; braucht einen Test im Flugmodus auf einem Gerät |
| Nach einem Timeout beim Speichern meldet die App „Keine Verbindung“, Firestore speichert aber später trotzdem | Review, Fund 4 | durch B-1 entschärft (keine Fehlermeldung bei Wiederholung, kein Doppeleintrag); sauber lösbar mit einer Transaktion beim Speichern |
| Mit vielen Wegwerf-Konten lässt sich das Gesamtlimit aufbrauchen; dann ist die KI für alle bis Mitternacht gesperrt | Review, Fund 2; Testfälle, Unklarheit 6 | für einen Prototyp mit Testpersonen akzeptiert; im echten Projekt E-Mail-Bestätigung vor der Analyse |
| Die Rules begrenzen die Größe der Positionen und die Zahl der Einträge nicht (Speicherkosten) | Review, Fund 5 | Budgetwarnung laut hosting.md; Feldprüfung pro Position als Verbesserung |
| Mindestlänge des Passworts (8 Zeichen, US-01 AK1) prüft nur die App, nicht Firebase | Testfälle, TF-02 | im echten Projekt Passwort-Richtlinie in Firebase Auth auf 8 Zeichen setzen |
| Pixelgröße des Bildes wird nur in der App begrenzt | Review, Fund 8; TF-45 | relevant erst mit echter KI; serverseitige Prüfung der Abmessungen |
| Verhalten von „Erneut versuchen“ beim Konto löschen mit Enumeration Protection | Review, Fund 7 (Vermutung) | nur im echten Projekt testbar |
| Testserie FR-05 mit echter KI, Test auf Android-Gerät | seit Phase 3 | braucht Firebase-Projekt bzw. Testgerät |

## 10. AI-Einsatz in dieser Phase

| Einsatz | Log | Ergebnis |
|---|---|---|
| Testfälle aus Anforderungen generieren (Black-Box, eigene Sitzung) | [08](ai-log/08-testfallgenerierung.md) | 60 Testfälle; Großteil übernommen und angepasst; 7 fehlerhafte oder unbrauchbare Ergebnisse identifiziert; 1 echte Lücke (Passwortlänge) |
| Systematischer Code-Review (eigene Sitzung) | [09](ai-log/09-code-review-phase4.md) | 14 Funde, 5 behoben, 2 teilweise; 3 übersehene Probleme |
| Testcode schreiben, Fehler analysieren und beheben, diese Dokumentation entwerfen | – | Claude Opus 5.5 in der Arbeitssitzung; jede Korrektur erst mit rotem Test, alle Zahlen in diesem Dokument aus echten Testläufen |

Die Reflexion dazu steht in [ai-usage.md](ai-usage.md#phase-4-testen-und-qualitätssicherung).
