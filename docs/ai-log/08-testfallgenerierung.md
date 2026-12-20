# AI-Einsatz 8: Testfälle aus den Anforderungen generieren (Phase 4)

- **Datum:** 20.12.2026
- **Modell:** Claude Opus 5.5, als **eigene Sitzung (Subagent)** ohne den Gesprächsverlauf der implementierenden Sitzung
- **Zweck:** Testfälle für die Must-Stories des MVP und die automatisiert prüfbaren NFRs erzeugen. Dazu sollten Lücken und Unklarheiten in den Anforderungen sichtbar werden.
- **Besonderheit:** Die AI durfte **nur die Anforderungsdokumente lesen, keinen Code und keine vorhandenen Tests** (Black-Box). So sollte verhindert werden, dass die Tests dieselben Annahmen übernehmen wie der AI-generierte Code. Die Aufgabenstellung nennt das „Independent Validation“.

## Prompt (wörtlich)

```
Du bist Testdesigner (Black-Box). Projekt: Flutter-App "KI-Kalorientracker" mit Firebase (Auth, Firestore, Cloud Functions analyzeMeal und deleteAccount). Sprache der Ausgabe: Deutsch.

WICHTIG: Lies AUSSCHLIESSLICH diese Dateien und keinen Quellcode (kein app/lib, kein functions/src, keine Tests, keine firestore.rules), damit deine Testfälle unabhängig vom Code sind:
- docs/requirements.md
- docs/mvp.md
- docs/architecture.md (nur Abschnitte 5–7: Datenmodell, Schnittstellen, Sicherheit)
Ändere keine Dateien.

Aufgabe: Leite für alle 9 Must-Stories des MVP (US-01, 02, 03, 04, 06, 08, 09, 12, 22) und die NFRs, die automatisiert prüfbar sind (v. a. NFR-02 Sicherheit/Zugriff, NFR-03 Tageslimit), Testfälle ab. Gefordert sind positive Fälle, negative Fälle, Grenzwerte (Grenzwertanalyse, Äquivalenzklassen) und Fehlersituationen. Denke besonders an Sicherheitsfälle: Zugriff auf fremde Daten, manipulierte Eingaben, Umgehung von Limits, Felder, die ein Client nicht schreiben dürfen sollte.

Ausgabeformat: eine Markdown-Tabelle mit Spalten: ID (TF-xx) | Anforderung (US/AK oder NFR) | Art (positiv/negativ/Grenzwert/Sicherheit) | Vorbedingung | Eingabe/Aktion | Erwartetes Ergebnis | empfohlene Testebene (Unit / Integration mit Emulator / Widget / manuell). Ziel 40–60 Testfälle, keine Duplikate, jedes erwartete Ergebnis konkret und prüfbar (keine Formulierungen wie "funktioniert korrekt").

Danach ein kurzer Abschnitt "Unklarheiten in den Anforderungen": Stellen, an denen das erwartete Ergebnis aus den Dokumenten nicht eindeutig hervorgeht.
```

## Ergebnis in Zahlen

60 Testfälle (TF-01 bis TF-60) und 13 Unklarheiten. Die unveränderte Ausgabe steht unten unter „Rohausgabe“.

| Verwendung | Testfälle | Wo |
|---|---|---|
| automatisiert übernommen, Rules | TF-09, 11–13, 15–28 | `functions/test/integration/rules.int.test.ts` (IT-2) |
| automatisiert übernommen, Functions | TF-29, 30, 32, 37, 39, 42, 43, 58, 59 | `analyzeMeal.int.test.ts` (IT-1), `mvpFlow.int.test.ts` (IT-3) |
| durch vorhandene Unit-Tests schon abgedeckt | TF-03, 33, 34, 40, 60 sowie Teile von 05, 42, 43, 59 | `functions/src/**/*.test.ts`, `app/test/validators_test.dart`, `app/test/account_test.dart` |
| automatisiert übernommen, Widget | TF-12/13 (App-Teil), 31, 47–49, 51, 52 | `app/test/goal_screen_test.dart`, `app/test/entry_editor_test.dart` |
| im manuellen Systemtest geprüft | TF-01, 05–07, 10, 14, 50, 53–57 | docs/testing.md, Abschnitt 3.5 |
| nicht übernommen | TF-02 (Server-Teil), 04, 08, 35, 36, 41, 44, 45, 46 | Begründungen unten |

Eingeflossen ist der Großteil, aber selten unverändert: Erwartete Werte haben wir nachgerechnet, Testfälle an die tatsächliche Schnittstelle angepasst und mehrere Fälle zu einem Test zusammengefasst.

## Kritische Bewertung

### Was gut war

- **Sicherheitsfälle.** Die Testfälle zu den Security Rules (TF-09 bis TF-28) waren der wertvollste Teil. Darunter sind auch Fälle, die wir selbst kaum geschrieben hätten: Zusatzfelder wie `isAdmin: true` (TF-15), ein Zeitstempel vom Client statt der Serverzeit (TF-16 und TF-25) und das Zurücksetzen des eigenen KI-Zählers (TF-19). Bis Phase 3 gab es **keinen einzigen Test der Security Rules**.
- **Grenzwerte.** Die Grenzwerte waren durchgehend sauber gesetzt: 799/800 und 6000/6001, 0/1/50/51 Positionen, 500/501 Zeichen, 4:59/5:01 min.
- **Gleichzeitigkeit.** TF-39 (parallele Anfragen am Limit) hat einen eigenen Integrationstest ausgelöst (IT-1.8). Er zeigt, dass die Transaktion das Limit auch bei 6 gleichzeitigen Aufrufen hält.
- **Unklarheiten.** Mehrere waren berechtigt und decken sich mit dem Code-Review ([09](09-code-review-phase4.md)):
  - Nr. 6: Das Limit lässt sich mit mehreren Konten umgehen.
  - Nr. 3: Zeitzone des Tages beim Eintrag und beim Limit
  - Nr. 7: Suche erst ab 3 Zeichen oder auf Knopfdruck?

### Fehlerhafte und unbrauchbare Ergebnisse

1. **Rechenfehler in einem erwarteten Ergebnis (TF-48).** Die AI schreibt: „Die Summe des Eintrags wird sofort angepasst (z. B. 712 → 647 bei Hähnchen 120 g → 100 g mit 165 kcal/100 g: −33)“. Die Differenz von −33 kcal stimmt (20 g × 1,65), das Ergebnis aber nicht: 712 − 33 = **679**, nicht 647. Ein Test mit diesem Wert hätte korrekten Code als fehlerhaft gemeldet. Schlimmer wäre gewesen, den Code an den falschen Test anzupassen. Das ist genau der Fehler, vor dem die Aufgabenstellung warnt. Im Widget-Test (`entry_editor_test.dart`) rechnen wir deshalb mit eigenen Werten und haben das Ergebnis von Hand nachgerechnet: 150 g × 1,30 + 100 g × 1,65 = 360 kcal.
2. **Erfundene Implementierung (TF-44).** Die AI erwartet eine „Verkleinerungsfunktion“ mit genauen Ausgabegrößen (4000×3000 → 1024×768). Eine solche Funktion gibt es in unserem Code nicht. Die Verkleinerung übernimmt das Plugin `image_picker` mit `maxWidth`/`maxHeight`. Die AI hat aus der Anforderung „max. 1024 px“ eine Implementierung abgeleitet und dafür Tests geschrieben. Ohne Codekenntnis ist das verständlich, als Test aber unbrauchbar.
3. **Nicht geforderte Erwartung (TF-45).** Ein Bild mit 4000×3000 px soll am Server mit `invalid-argument` abgelehnt werden. Die Anforderungen schreiben das nicht vor, der Server prüft nur die Dateigröße (2 MB). Der Fall zeigt aber eine echte Lücke: Ein manipulierter Client kann größere Bilder schicken. Das hat auch das Code-Review gefunden (Fund 8). Wir haben es als offenen Punkt aufgenommen und keinen fehlschlagenden Test geschrieben.
4. **Falsche Faktenbehauptung (Unklarheit 12).** Die AI behauptet, die Angabe „`failed-precondition` (400)“ in architecture.md weiche vom Firebase-Standard ab. Das stimmt nicht: Firebase ordnet `failed-precondition` dem HTTP-Status 400 zu, genau wie in unserer Dokumentation.
5. **Beispieldaten als Testdaten (TF-55).** Der Testfall erwartet für den Barcode 9001234567890 das Produkt „Proteinjoghurt Natur“ mit 66 kcal. Das ist das **erfundene Beispiel aus architecture.md 6.5**, kein echtes Produkt. Gegen Open Food Facts würde der Test scheitern. Im Systemtest haben wir ein echtes Produkt verwendet (3017620422003).
6. **Sinnlose Varianten (TF-41).** „Aufruf mit 2 Bildern im Array“ und „App-Neuinstallation“ als Versuche, das Limit zu umgehen, passen nicht zur Schnittstelle. Das Schema erlaubt nur ein Bild, und das Limit hängt an der uid, nicht am Gerät.

7. **Falsche Selbstauskunft.** In der Einleitung schreibt die AI, die Tabelle enthalte 58 Testfälle. Tatsächlich sind es 60 (TF-01 bis TF-60). Das ist harmlos, zeigt aber: Auch Angaben der AI über ihre eigene Ausgabe müssen geprüft werden.

### Bewusst nicht übernommen

| Testfall | Grund |
|---|---|
| TF-02 (Server-Teil) | Der Auth-Emulator verlangt nur 6 Zeichen. Die Regel „mindestens 8 Zeichen“ prüft nur die App (`validators_test.dart`). Ein manipulierter Client könnte also kürzere Passwörter setzen. Der Testfall hat damit eine **echte Lücke** aufgedeckt. Im echten Firebase-Projekt lässt sie sich über die Passwort-Richtlinie schließen, wir haben sie als offenen Punkt aufgenommen (testing.md, Abschnitt 9). |
| TF-04 | Doppelte Registrierung verhindert Firebase Auth selbst. Wir testen kein Verhalten der Plattform. |
| TF-35, TF-36 | Das 30-s-Zeitlimit und der Abbruch der Analyse liegen im Firebase-SDK (`HttpsCallableOptions`). Ein Widget-Test bräuchte eine nachgebaute `FirebaseFunctions`-Klasse. Die Übersetzung der Fehlercodes in Meldungen ist per Unit-Test geprüft (`meal_analysis_test.dart`), der Abbruch im Systemtest. |
| TF-46 | Die Testserie nach FR-05 (5 Fälle × 10 Läufe) braucht die echte KI. Ohne Firebase-Projekt im Blaze-Tarif ist sie nicht möglich, deshalb offener Punkt seit Phase 3. |
| TF-08 | Die App hat keine benannten Routen und keine Deep Links. Beim Abmelden ersetzt `AuthGate` den ganzen Navigator; das hat das Code-Review gezielt geprüft ([09](09-code-review-phase4.md), „Geprüft, kein Problem gefunden“). |

## Erkenntnis

Die Black-Box-Vorgabe hat sich gelohnt: Die AI hat Sicherheitsfälle und Grenzwerte gefunden, die sich am Code orientierte Tests leicht sparen. Sie bringt aber Nachteile mit:
- **Code-Bezug:** Die AI erfindet Implementierungsdetails (TF-44) und hält Beispiele für echte Daten (TF-55).
- **Erwartete Werte:** Auch einfache Rechnungen können falsch sein (TF-48). Jeder erwartete Wert in einem Test muss deshalb von uns nachgerechnet werden, sonst testet der Test nur die Rechnung der AI.

---

## Rohausgabe (unverändert)

Ich habe nur die drei vorgegebenen Dokumente gelesen (requirements.md, mvp.md, architecture.md Abschnitte 5–7) und keine Datei geändert. Die Tabelle enthält 58 Testfälle zu allen 9 Must-Stories, zu NFR-02, NFR-03 und dazu die Funktionsanforderungen FR-04 bis FR-06. Grundlage der Sicherheitsfälle sind die vereinfachten Security Rules in architecture.md 6.4, nicht die Datei `firestore.rules`.

## Testfälle

| ID | Anforderung | Art | Vorbedingung | Eingabe/Aktion | Erwartetes Ergebnis | Testebene |
|---|---|---|---|---|---|---|
| TF-01 | US-01 AK1 | positiv | Die E-Mail ist noch nicht registriert | Registrierung mit `test1@example.com` und einem Passwort mit genau 8 Zeichen | Das Konto wird angelegt und der Nutzer ist angemeldet. Danach erscheint die Aufforderung zum Tagesziel (siehe TF-10). | Integration (Auth-Emulator) + Widget |
| TF-02 | US-01 AK1 | Grenzwert | – | Registrierung mit einem Passwort mit 7 Zeichen | Die Registrierung wird mit einem Hinweis zur Mindestlänge abgelehnt. In Auth wird kein Konto angelegt. | Widget (App-Prüfung) + Integration (Auth-Emulator, falls Passwortrichtlinie aktiv) |
| TF-03 | US-01 AK1 | negativ | – | Registrierung mit `test@` bzw. `testexample.com` | Die Registrierung wird mit einem Hinweis „ungültige E-Mail" abgelehnt. Es wird kein Konto angelegt. | Widget |
| TF-04 | US-01 AK1 | negativ | `test1@example.com` ist bereits registriert | Erneute Registrierung mit derselben E-Mail | Die Registrierung wird abgelehnt und es entsteht kein zweites Konto. | Integration (Auth-Emulator) |
| TF-05 | US-01 AK3 | Sicherheit | Konto A existiert | Login (a) mit der E-Mail von A und falschem Passwort, (b) mit einer nicht registrierten E-Mail | In beiden Fällen erscheint exakt dieselbe Meldung (Text identisch). Sie enthält keinen Hinweis wie „unbekannte E-Mail" und der Nutzer bleibt abgemeldet. | Widget + manuell (Enumeration Protection in der Konsole) |
| TF-06 | US-01 AK2 | positiv | A hat ein Tagesziel von 2200 kcal und 2 Einträge von heute. Gerät 1 ist abgemeldet. | Login als A auf Gerät 2 (bzw. in einer frischen App-Instanz ohne Cache) | Das Tagesziel 2200 und genau diese 2 Einträge werden angezeigt. | Integration (Emulator) / manuell |
| TF-07 | US-01 AK2 | positiv | A ist angemeldet | Abmelden | Der Login-Screen erscheint. Mit der Zurück-Navigation lässt sich die Tagesübersicht nicht mehr erreichen. | Widget |
| TF-08 | US-01 AK4 | Sicherheit | Nicht angemeldet | Direkter Aufruf der Routen zur Tagesübersicht, Kamera, Suche, Barcode und Einstellungen (Deep Link oder Navigation) | Jeder Aufruf leitet auf Login/Registrierung um und kein anderer Screen wird gerendert. | Widget |
| TF-09 | NFR-02 | Sicherheit | Nicht angemeldet (`request.auth == null`) | Lesen von `users/{A}`, von `users/{A}/entries` und Schreiben in `users/{A}` | Alle Operationen werden mit `permission-denied` abgelehnt. | Integration (Rules-Emulator) |
| TF-10 | US-02 AK2 | positiv | Neues Konto ohne `dailyGoalKcal` | Erster Login | Zuerst erscheint der Screen „Tagesziel festlegen". Die Tagesübersicht ist ohne gespeichertes Ziel nicht erreichbar. | Widget |
| TF-11 | US-02 AK1 | Grenzwert | A ist angemeldet | Ziel 800 bzw. 6000 speichern (je über die App und als direktes `set users/{A}`) | Beide Werte werden angenommen. `users/{A}.dailyGoalKcal` enthält den Wert. | Widget + Integration (Rules-Emulator) |
| TF-12 | US-02 AK1 | Grenzwert | A ist angemeldet | Ziel 799 bzw. 6001 eingeben | Die App zeigt einen Hinweis zum erlaubten Bereich 800–6000 und speichert nichts. Ein direktes `set` mit 799/6001 wird mit `permission-denied` abgelehnt. | Widget + Integration (Rules-Emulator) |
| TF-13 | US-02 AK1 | negativ | A ist angemeldet | Ziel `2200.5`, `abc`, leer oder `-2000` eingeben. Zusätzlich direktes `set` mit `dailyGoalKcal: "2200"` (String) und `2200.5` (Double) | Die App lehnt jede Eingabe mit Hinweis ab. Die Rules lehnen String und Double ab (`is int`). | Widget + Integration (Rules-Emulator) |
| TF-14 | US-02 AK3 / US-12 | positiv | Ziel 2200, heutige Summe 700, die Übersicht zeigt „1500 offen" | Ziel auf 2500 ändern und zur Übersicht zurückkehren | Die Übersicht zeigt ohne Neuladen „1800 offen" und das Ziel 2500. | Widget / Integration (Emulator) |
| TF-15 | NFR-02 / Rules Profil | Sicherheit | A ist angemeldet | `set users/{A}` mit Zusatzfeld, z. B. `{dailyGoalKcal: 2200, updatedAt: <Serverzeit>, isAdmin: true}` bzw. `aiLimit: 1000` | Wird mit `permission-denied` abgelehnt (`hasOnly`). | Integration (Rules-Emulator) |
| TF-16 | NFR-02 / Rules Profil | Sicherheit | A ist angemeldet | `set users/{A}` mit `updatedAt` = Client-Zeitstempel (z. B. 2020-01-01) statt Serverzeit | Wird mit `permission-denied` abgelehnt. | Integration (Rules-Emulator) |
| TF-17 | NFR-02 | Sicherheit | A und B existieren, A ist angemeldet | `get users/{B}`, Abfrage `users/{B}/entries`, `get users/{B}/aiUsage/{heute}` | Alle drei Zugriffe werden mit `permission-denied` abgelehnt. | Integration (Rules-Emulator) |
| TF-18 | NFR-02 | Sicherheit | A ist angemeldet | `set users/{B}` mit gültigem Ziel und `add users/{B}/entries` mit gültigem Eintrag | Beide Zugriffe werden abgelehnt und die Daten von B bleiben unverändert. | Integration (Rules-Emulator) |
| TF-19 | NFR-02 / NFR-03 | Sicherheit | A ist angemeldet, `aiUsage/{heute}.count = 30` | Die App schreibt `set`, `update` (`count: 0`) bzw. `delete` auf `users/{A}/aiUsage/{heute}` | Alle drei werden abgelehnt und `count` bleibt 30. | Integration (Rules-Emulator) |
| TF-20 | NFR-02 | Sicherheit | A ist angemeldet | Lesen/Schreiben von `aiUsageGlobal/{heute}` | Beides wird abgelehnt. | Integration (Rules-Emulator) |
| TF-21 | NFR-02 / US-22 | Sicherheit | A ist angemeldet | `delete users/{A}` direkt aus der App | Wird abgelehnt (Löschen nur über `deleteAccount`). | Integration (Rules-Emulator) |
| TF-22 | US-06 AK4 / FR-08 | positiv | A ist angemeldet | `add users/{A}/entries` mit `date: "2026-11-22"`, `createdAt` = Serverzeit, `totalKcal: 712` und 4 gültigen Positionen | Das Dokument wird angelegt und die Felder entsprechen der Eingabe. | Integration (Rules-Emulator) |
| TF-23 | US-06 AK5 | Grenzwert | A ist angemeldet | Eintrag mit `positions: []` bzw. 1, 50 und 51 Positionen anlegen | 0 → abgelehnt, 1 → angenommen, 50 → angenommen, 51 → abgelehnt. | Integration (Rules-Emulator) |
| TF-24 | Rules Eintrag | Sicherheit | A ist angemeldet | Eintrag mit Zusatzfeld (z. B. `uid: "B"`, `verified: true`) bzw. ohne Pflichtfeld `totalKcal` | Beide werden abgelehnt. | Integration (Rules-Emulator) |
| TF-25 | Rules Eintrag | Sicherheit | A ist angemeldet | Eintrag mit `createdAt` = Client-Zeitstempel 1 Stunde in der Vergangenheit | Wird abgelehnt (nur `request.time` ist erlaubt). | Integration (Rules-Emulator) |
| TF-26 | Rules Eintrag | Grenzwert/negativ | A ist angemeldet | Eintrag mit `totalKcal` = −1, 0, 712.5 bzw. `"712"` | −1 → abgelehnt, 0 → angenommen, 712.5 → abgelehnt, String → abgelehnt. | Integration (Rules-Emulator) |
| TF-27 | Rules Eintrag | negativ | A ist angemeldet | Eintrag mit `date` = `"22.11.2026"`, `"2026-1-5"`, `"2026-11-22T10:00"` bzw. `""` | Alle vier werden abgelehnt. `"2026-11-22"` wird angenommen. | Integration (Rules-Emulator) |
| TF-28 | Rules Eintrag (MVP) | Sicherheit | Eintrag `e1` von A existiert | A führt `update` (`totalKcal: 0`) bzw. `delete` auf `e1` aus | Beide werden abgelehnt (kein update/delete im MVP) und `e1` bleibt unverändert. | Integration (Rules-Emulator) |
| TF-29 | NFR-02 | Sicherheit | Kein Token | Aufruf der Callable `analyzeMeal` bzw. `deleteAccount` ohne ID-Token und mit manipuliertem/abgelaufenem Token | Fehlercode `unauthenticated` (HTTP 401). Kein KI-Aufruf, `aiUsage` bleibt unverändert und es werden keine Daten gelöscht. | Integration (Functions-Emulator) |
| TF-30 | US-03 AK2 / FR-04 | positiv | A ist angemeldet, `count = 0`, KI liefert gültiges JSON (gemockt) | `analyzeMeal` mit gültigem JPEG und ohne Text | Die Antwort enthält `positions[]` mit `name`, `grams`, `kcalPer100g`, `proteinPer100g`, `carbsPer100g`, `fatPer100g` und `fromUserText`. `remainingToday = 29` und `aiUsage/{heute}.count = 1`. | Integration (Functions-Emulator, KI gemockt) |
| TF-31 | US-03 AK2 / NFR-06 | positiv | Gemockte Analyse liefert 3 Positionen | Foto aufnehmen bzw. aus der Galerie wählen und Analyse starten | Die Liste zeigt 3 Zeilen mit Name, g und kcal (kcal = grams × kcalPer100g / 100) und einem sichtbaren Label „KI-Schätzung". | Widget |
| TF-32 | US-03 AK3 / FR-04 | negativ | KI-Mock liefert `[]` (leer) | Analyse starten | Function: `not-found`/`NO_FOOD_DETECTED`. Die App zeigt „Keine Lebensmittel erkannt" und einen Button zur manuellen Suche. Es entsteht kein Eintrag in `entries`. | Integration (Functions-Emulator) + Widget |
| TF-33 | FR-04 | negativ | KI-Mock liefert ungültiges JSON (fehlendes `grams`, `grams: "viel"`, zusätzlicher Freitext) | Analyse starten | Jede Variante wird als `NO_FOOD_DETECTED` beantwortet und die App zeigt „Keine Lebensmittel erkannt". | Integration (Functions-Emulator) |
| TF-34 | US-03 AK3 | Fehlersituation | KI-Mock nicht erreichbar | Analyse starten | Function: `unavailable`. Die App zeigt „Analyse derzeit nicht möglich" und die manuelle Suche. `aiUsage.count` ist danach gleich wie vorher (Zähler wieder um 1 verringert). | Integration (Functions-Emulator) + Widget |
| TF-35 | US-03 AK3 / NFR-04 | Grenzwert | Backend-Mock antwortet nach 31 s bzw. 29 s | Analyse starten (fake clock) | Bei 31 s bricht die App bei 30 s ab und zeigt „Analyse derzeit nicht möglich" mit der manuellen Suche. Bei 29 s wird das Ergebnis angezeigt. | Widget (fake async) |
| TF-36 | US-03 AK4 | positiv | Backend-Mock antwortet verzögert | Analyse starten, dann „Abbrechen" | Während der Analyse ist ein Ladeindikator sichtbar. Nach dem Abbrechen verschwindet er und es wird keine Ergebnisliste und kein Eintrag erzeugt. Eine verspätet eintreffende Antwort wird nicht angezeigt. | Widget |
| TF-37 | NFR-03 | Grenzwert | `aiUsage/{heute}.count = 29` | `analyzeMeal` zweimal aufrufen (30. und 31. Anfrage) | Die 30. Anfrage ist erfolgreich (`remainingToday = 0`, `count = 30`). Die 31. Anfrage liefert `resource-exhausted` ohne KI-Aufruf und `count` bleibt 30. | Integration (Functions-Emulator) |
| TF-38 | NFR-03 / US-03 AK3 | positiv | `count = 30` | Analyse in der App starten | Die App zeigt „Tageslimit erreicht, morgen wieder verfügbar" und bietet die manuelle Suche an. | Widget |
| TF-39 | NFR-03 | Sicherheit | `count = 29` | 5 parallele `analyzeMeal`-Aufrufe | Genau 1 Aufruf ist erfolgreich, 4 liefern `resource-exhausted`. Der Endstand von `count` ist 30 (nicht höher). | Integration (Functions-Emulator) |
| TF-40 | NFR-03 (Zeitzone) | Grenzwert | Für den Vortag gilt `count = 30`. Serverzeit 23:30 UTC = 00:30 Europe/Vienna (Winterzeit) | `analyzeMeal` aufrufen | Die Anfrage ist erfolgreich und wird im Dokument `aiUsage/{neuer Tag laut Vienna}` mit `count = 1` gezählt. | Unit (Datumsfunktion mit fixer Uhr) + Integration |
| TF-41 | NFR-03 | Sicherheit | Limit erreicht | Andere Grenzen testen: Text-only-Aufruf ohne Bild, Aufruf mit 2 Bildern im Array, erneuter Login, App-Neuinstallation | Jeder Aufruf mit gültiger Eingabe liefert weiter `resource-exhausted`, weil der Zähler an die uid gebunden ist. Ungültige Eingaben liefern `invalid-argument` und erzeugen keinen KI-Aufruf. | Integration (Functions-Emulator) |
| TF-42 | US-04 AK1 / FR-03 | Grenzwert | A ist angemeldet, `count < 30` | `analyzeMeal` mit `text` von 500 bzw. 501 Zeichen | 500 → wird akzeptiert. 501 → `invalid-argument` und der Zähler wird nicht erhöht. In der App ist keine Eingabe über 500 Zeichen möglich (Zähler bzw. Sperre). | Integration (Functions-Emulator) + Widget |
| TF-43 | FR-03 | negativ | A ist angemeldet | `analyzeMeal` ohne `imageBase64`, mit ungültigem Base64, mit `mimeType: "text/html"` bzw. mit `text` als Zahl/Objekt | Jeweils `invalid-argument`, kein KI-Aufruf und `count` unverändert. | Integration (Functions-Emulator) |
| TF-44 | NFR-03 (Bildgröße) | Grenzwert | – | Verkleinerungsfunktion mit Bildern 4000×3000, 3000×4000, 1024×768 und 800×600 | Ergebnis: 1024×768, 768×1024, 1024×768 (unverändert), 800×600 (nicht vergrößert). Die Ausgabe ist JPEG. | Unit |
| TF-45 | NFR-03 (Bildgröße) | Sicherheit | Manipulierter Client | `analyzeMeal` mit Bild 4000×3000 bzw. mehreren MB Base64 | `invalid-argument` und kein KI-Aufruf. | Integration (Functions-Emulator) |
| TF-46 | US-04 AK2–4 / FR-05 | positiv | 5 Testfälle (Foto + Text) des Teams, echter KI-Dienst | Jeder Testfall wird 10× ausgeführt, z. B. Reis-Bowl mit „150 g Reis gewogen, + 1 EL Olivenöl" | Pro Testfall gilt in ≥ 9/10 Läufen: „Reis" hat `grams = 150` und `fromUserText = true`, „Olivenöl" ist mit 5–20 g vorhanden. | manuell / halbautomatisch (Testserie) |
| TF-47 | US-04 AK4 | positiv | Gemockte Antwort mit 1 Position `fromUserText: true` und 1 Position `false` | Ergebnis anzeigen | Nur die erste Zeile zeigt das Label „vom Nutzer angegeben". | Widget |
| TF-48 | US-06 AK3 / FR-06 | positiv | – | Berechnung: Position mit 150 g und 130 kcal/100 g, 2.7 g Protein/100 g. Danach Menge auf 100 g ändern | 150 g → 195 kcal und 4.05 g Protein. 100 g → 130 kcal. Die Summe des Eintrags wird sofort angepasst (z. B. 712 → 647 bei Hähnchen 120 g → 100 g mit 165 kcal/100 g: −33). | Unit + Widget |
| TF-49 | US-06 AK3 | Grenzwert | Prüfdialog mit Position | Menge 0, −5, leer, `abc` bzw. 1 eingeben | 1 wird akzeptiert. 0, negativ, leer und Text werden mit Hinweis abgelehnt und „Speichern" bleibt gesperrt, solange die Eingabe ungültig ist (Datenmodell: grams > 0). | Widget |
| TF-50 | US-06 AK2 | positiv | KI-Position „Joghurt" mit 200 g | Über die Suche durch das Produkt mit EAN 9001234567890 ersetzen | Die Menge bleibt 200 g. Die Nährwerte pro 100 g kommen aus der Datenbank, `source = "database"` und `foodId = "9001234567890"`. Das Label „KI-Schätzung" entfällt für diese Zeile. | Widget |
| TF-51 | US-06 AK1/AK5 | negativ | Prüfdialog mit 2 Positionen | Beide Positionen löschen | „Speichern" ist deaktiviert bzw. führt zu einem Hinweis und es wird nichts in Firestore geschrieben. | Widget |
| TF-52 | US-06 AK4 | positiv | Prüfdialog mit geänderten Mengen | „Abbrechen" | Der Dialog schließt. In `entries` entsteht kein neues Dokument und beim erneuten Öffnen ist kein Rest des Vorschlags vorhanden. | Widget / Integration (Emulator) |
| TF-53 | US-08 AK1/4 | Grenzwert | OFF-API gemockt | Suchbegriff mit 2 Zeichen („Ha") bzw. 3 Zeichen („Haf"). Danach ein Suchbegriff ohne Treffer | 2 Zeichen → kein Request an OFF. 3 Zeichen → Request und Trefferliste. Bei 0 Treffern wird „Keine Treffer" angezeigt. | Widget (HTTP-Mock) |
| TF-54 | US-08 AK2/3 | positiv | Mock-Treffer „Haferflocken" mit 370 kcal/100 g | Treffer auswählen und 50 g eingeben | Die Liste zeigt Name und „370 kcal/100 g". Die übernommene Position hat 185 kcal und Makros = Menge × Wert/100. `source = "database"` mit `foodId`. | Widget |
| TF-55 | US-09 AK2/3 | positiv | Kamera-/Scanner-Mock liefert EAN-13 `9001234567890` bzw. einen gültigen EAN-8, OFF liefert `status: 1` | Scannen und 200 g eingeben | Es werden „Proteinjoghurt Natur" und 66 kcal/100 g angezeigt. Die Position hat 132 kcal, `foodId` gesetzt und `source = "database"`. Der Scanner ist auch aus dem Prüfdialog erreichbar (AK1). | Widget + manuell (5 reale AT-Produkte) |
| TF-56 | US-09 AK4 | negativ | OFF liefert (a) `status: 0`, (b) `status: 1` ohne `energy-kcal_100g`, (c) einen Netzwerkfehler | Barcode scannen | (a) und (b): „Produkt nicht gefunden" und das Angebot zur manuellen Suche, es wird keine Position mit leeren Werten erzeugt. (c): Hinweis statt Absturz (NFR-08). | Widget (HTTP-Mock) |
| TF-57 | US-12 AK1–3 | positiv/Grenzwert | Ziel 2200. Einträge: heute 12:41 mit 712 kcal und 18:05 mit 1608 kcal, gestern 500 kcal, außerdem ein heutiger Eintrag von Nutzer B | Übersicht öffnen, danach einen weiteren Eintrag speichern | Summe 2320, Anzeige „120 kcal über Ziel". Die Liste zeigt genau 2 Einträge mit Uhrzeit 12:41/18:05 und kcal. Der gestrige Eintrag und der Eintrag von B fehlen. Ein neuer Eintrag erscheint ohne Pull-to-Refresh. Grenzfall: Summe = 2200 → „0 kcal offen" (keine Überschreitung). | Widget + Integration (Emulator) |
| TF-58 | US-22 AK1–3 / FR-13 | positiv | A hat Profil, 3 Einträge und `aiUsage` und hat sich vor weniger als 5 min neu angemeldet | In den Einstellungen „Konto löschen", Passwort eingeben (falsches Passwort → Fehlermeldung, keine Löschung), dann richtiges Passwort | `deleteAccount` liefert `{deleted: true}`. Die Abfrage unter `users/{A}` inklusive Unterkollektionen liefert 0 Dokumente und der Auth-User A existiert nicht mehr. Die App zeigt den Login, ein Login mit den alten Daten schlägt fehl und eine Neuregistrierung mit derselben E-Mail gelingt (neue uid, keine Altdaten). Daten von B bleiben unverändert. | Integration (Emulator) + Widget |
| TF-59 | US-22 / Sicherheit | Grenzwert/Sicherheit | Letzte Anmeldung (`auth_time`) liegt 4:59 bzw. 5:01 min zurück | `deleteAccount` aufrufen. Zusätzlich manipuliert: `{data: {uid: "B"}}` | 4:59 → Löschung. 5:01 → `failed-precondition` und es wird nichts gelöscht. Der Parameter `uid: "B"` wird ignoriert, gelöscht wird nur der Aufrufer, B bleibt vollständig erhalten. | Integration (Functions-Emulator) |
| TF-60 | US-22 (Wiederaufnahme) | Fehlersituation | Firestore-Daten von A wurden bereits gelöscht, der Auth-User existiert noch (simulierter Abbruch) | `deleteAccount` erneut aufrufen | Ergebnis `{deleted: true}` ohne Fehler und der Auth-User ist entfernt. Bei einem Fehler zeigt die App „Erneut versuchen". | Integration (Functions-Emulator) + Widget |

Zusätzlich manuell zu NFR-02 (bewusst nicht als eigene Zeile gezählt): APK/AAB nach API-Schlüsseln durchsuchen (`strings`/`grep` nach „AIza", „key", „secret"). Erwartet wird kein KI- oder Dienstkonto-Schlüssel; die öffentliche Firebase-Konfiguration ist erlaubt. Alle Endpunkt-URLs verwenden `https://`.

## Unklarheiten in den Anforderungen

1. **`totalKcal` und Positionen werden serverseitig nicht geprüft.** Die Rules prüfen weder, ob `totalKcal` der Summe der Positionen entspricht, noch Felder innerhalb einer Position (`grams > 0`, `source` ∈ {ai, database}, `foodId` nur bei `database`, Zusatzfelder). Laut Architektur ist das ein bewusst akzeptiertes Risiko. Für Testfälle zu manipulierten Positionen gibt es damit kein festgelegtes erwartetes Ergebnis.
2. **Das Datum eines Eintrags ist frei wählbar.** Die Rules prüfen nur das Format `JJJJ-MM-TT`. Ob ein Client im MVP Einträge für vergangene oder künftige Tage schreiben darf (US-13 ist nur Should), ist nicht festgelegt.
3. **Die Zeitzonen widersprechen sich.** Für den „Tag" eines Eintrags gilt die Gerätezeitzone, für das KI-Tageslimit fest Europe/Vienna. Bei Geräten außerhalb dieser Zeitzone fallen Tagesübersicht und Limit-Tag auseinander. Was dann erwartet wird, ist offen.
4. **„Bild zu groß" ist nicht beziffert.** `invalid-argument` gilt für „zu groß", ein Grenzwert in Pixeln oder Bytes fehlt. Bei 1025 px kann man das erwartete Ergebnis daher nicht festlegen. Ebenso offen: Werden 500 Zeichen als UTF-16-Einheiten oder als Grapheme gezählt (Emojis)?
5. **Zähler bei Abbruch, Timeout und ungültiger Eingabe.** Gezählt werden „Versuche", zurückgesetzt nur bei `unavailable`. Offen ist, ob `deadline-exceeded` (KI zu langsam) und ein Abbruch durch den Nutzer (US-03 AK4) zählen. Die Reihenfolge „Eingaben prüfen → Zähler erhöhen" spricht dafür, dass `invalid-argument` nicht zählt; ausdrücklich steht das aber nirgends.
6. **`aiUsageGlobal` ist ohne Anforderung.** Der Gesamtzähler wird erwähnt, aber Grenze, Verhalten bei Überschreitung und Fehlermeldung fehlen. Dazu kommt eine Umgehung des Limits pro Nutzer: Konto löschen und neu registrieren (bzw. mehrere Konten anlegen) liefert jeweils frische 30 Anfragen.
7. **Suchauslösung.** US-08 AK1 sagt „ab 3 eingegebenen Zeichen", die Architektur sucht erst auf Knopfdruck. Was bei einem Knopfdruck mit 2 Zeichen passiert (Hinweis oder deaktivierter Button), ist offen. Zudem gibt es kein Verhalten für das OFF-Limit von 10 Suchen pro Minute (Fehlermeldung?) und keine Regel für Treffer ohne kcal-Angabe in der Suche (US-09 AK4 regelt das nur für Barcodes).
8. **Rundung.** `grams` ist eine ganze Zahl, `totalKcal` eine ganze Zahl in den Rules, die Positionswerte sind Dezimalzahlen. Die Rundungsregel für kcal und Makros in der Anzeige und für `totalKcal` fehlt. Ob Dezimal-Grammangaben (z. B. 12,5 g) zulässig sind, steht nicht fest.
9. **Obergrenzen fehlen bzw. sind nur technisch gesetzt.** Eine Höchstmenge pro Position (z. B. 100 000 g) ist nicht definiert. Die Grenze von 50 Positionen steht nur in den Rules, nicht in den Anforderungen; was die App ab der 51. Position zeigt, ist offen.
10. **Barcode-Typen.** Unterstützt werden EAN-13 und EAN-8. Ob andere Codes (UPC-A, QR) ignoriert werden oder eine Meldung erhalten, ist nicht festgelegt.
11. **US-22 AK2 nennt „eigene Lebensmittel",** die es im MVP nicht gibt (US-10 ist Should). Unklar ist außerdem, ob „Abfrage nach der Nutzer-ID liefert keine Datensätze" auch `aiUsageGlobal` und Firebase-Auth-Backups einschließt (bis zu 180 Tage).
12. **Fehlercode `failed-precondition`.** In der Tabelle zu `deleteAccount` steht dafür HTTP 400; das Firebase-Standard-Mapping weicht davon ab. Prüfbar ist also nur der Code-Name, nicht der HTTP-Status. NFR-02 verlangt „HTTP 401", die Architektur prüft auf `unauthenticated`, was dem entspricht.
13. **US-01 AK2 „auf einem anderen Gerät"** ist automatisiert nur als frische App-Instanz testbar. Ob dabei der lokale Firestore-Cache des ersten Geräts eine Rolle spielt, ist nicht spezifiziert.
