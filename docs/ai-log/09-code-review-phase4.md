# AI-Einsatz 9: Systematischer Code-Review (Phase 4)

- **Datum:** 20.12.2026
- **Modell:** Claude Opus 5.5, als **eigene Sitzung (Subagent)** ohne den Gesprächsverlauf der Sitzung, die den Code geschrieben und die Tests ergänzt hat
- **Zweck:** Systematischer Review des gesamten Codes nach den fünf Kategorien der Aufgabenstellung: Bugs und Logikfehler, Fehlerbehandlung und Eingabevalidierung, Sicherheit, Codequalität und Wartbarkeit, unnötige Komplexität und Duplikationen
- **Umfang:** `functions/src` (ohne Tests), `firestore.rules`, `app/lib` (insgesamt rund 4 000 Zeilen)

## Prompt (wörtlich)

```
Du bist ein kritischer Senior-Reviewer und führst einen systematischen Code-Review durch. Projekt: Flutter-App "KI-Kalorientracker" mit Firebase (Auth, Firestore, Cloud Functions in TypeScript). Repository: [Pfad] (nur lesen, NICHTS ändern). Sprache der Ausgabe: Deutsch.

Zu prüfender Code:
- functions/src/**/*.ts (ohne *.test.ts)
- firestore.rules
- app/lib/**/*.dart
Kontext (zum Abgleich, was gefordert ist): docs/requirements.md, docs/architecture.md (Abschnitte 6–7), docs/implementation.md (Abschnitt 5 listet bereits bekannte Einschränkungen – diese nicht erneut als neue Funde melden, höchstens ergänzen).

Prüfe systematisch diese fünf Kategorien und gehe jede Datei durch:
1. Potenzielle Bugs und Logikfehler (inkl. Zusammenspiel App ↔ Security Rules ↔ Functions, z. B. ob jeder Schreibzugriff der App von den Rules erlaubt wird, auch bei Wiederholungen)
2. Fehlerbehandlung und Eingabevalidierung
3. Sicherheitsprobleme (Zugriffskontrolle, Manipulation durch einen bösartigen Client, Kosten-/Limit-Umgehung, Datenschutz)
4. Codequalität und Wartbarkeit
5. Unnötige Komplexität und Duplikationen

Regeln:
- Erfinde keine Probleme. Melde nur, was du am Code belegen kannst. Wenn du dir unsicher bist, kennzeichne den Fund als "Vermutung".
- Jeder Fund braucht: Nummer, Kategorie (1–5), Schweregrad (kritisch/hoch/mittel/niedrig), Datei:Zeile, Beschreibung, konkretes Fehlerszenario (Eingabe/Zustand → falsches Ergebnis), Vorschlag zur Behebung.
- Sortiere nach Schweregrad.
- Am Ende: kurze Gesamteinschätzung (3–5 Sätze) und eine Liste "Geprüft, kein Problem gefunden" mit den Stellen, die du gezielt untersucht und für korrekt befunden hast.
```

Drei Vorgaben haben wir aus den Reviews in Phase 3 übernommen, weil sie sich bewährt haben ([06](06-code-reviews-und-refactoring.md)):
- **Nur lesen:** Der Reviewer ändert nichts.
- **Bekannte Einschränkungen nennen:** Sonst meldet er sie erneut.
- **„Erfinde keine Probleme“ und „Vermutung“ kennzeichnen.**

Neu ist der Hinweis auf das **Zusammenspiel App ↔ Rules ↔ Functions**. Die schwersten Fehler aus Phase 3 lagen genau an solchen Schnittstellen.

## Bewertung der Funde

Jeden Fund haben wir einzeln geprüft: Lässt sich der beschriebene Fehler am Code oder mit einem Test nachvollziehen? Wo möglich, haben wir **zuerst einen Test geschrieben, der den Fehler zeigt (rot)**, und erst danach korrigiert.

| Fund | Schwere | Kurz | Prüfung durch uns | Entscheidung |
|---|---|---|---|---|
| 1 | hoch | Zweiter Speicherversuch eines Eintrags wird von den Rules abgelehnt | **bestätigt** durch einen roten Integrationstest: `PERMISSION_DENIED` | **behoben (B-1)**, aber anders als vorgeschlagen, siehe unten |
| 2 | mittel | Gesamtlimit sperrbar durch Wegwerf-Konten; `remainingToday` ignoriert das Gesamtlimit | Szenario nachvollziehbar; Anzeige-Teil per Test bestätigt | **teilweise:** Anzeige behoben (B-4). Sperre durch viele Konten als Risiko dokumentiert; Gegenmittel (E-Mail-Bestätigung) erst mit echtem Projekt |
| 3 | mittel | Offline endloser Ladekreis statt Hinweis (NFR-08) | plausibel; deckt sich mit dem Muster aus [07](07-fehleranalysen.md), Fall 1. Offline lässt sich mit den Emulatoren nicht automatisiert testen | **nicht behoben**, offener Punkt mit hoher Priorität (testing.md, Abschnitt 9) |
| 4 | mittel | Timeout bricht den Schreibvorgang nicht ab; „Keine Verbindung“ obwohl später gespeichert | plausibel (Firestore puffert Schreibvorgänge) | **teilweise:** Folge „doppelter Eintrag / Fehler bei Wiederholung“ ist durch B-1 entschärft. Der Rest ist ein offener Punkt |
| 5 | mittel | Rules begrenzen Größe der Positionen und Anzahl der Einträge nicht (Kosten) | richtig | **nicht behoben:** Prototyp mit Testpersonen, Budgetwarnung laut hosting.md. Als Risiko dokumentiert |
| 6 | mittel | Hinweis „keine Ernährungsberatung“ (NFR-06) fehlt | **bestätigt** (kein Treffer im Code) | **behoben (B-5)**, mit Widget-Test |
| 7 | niedrig, *Vermutung* | Nach verlorener Antwort beim Löschen evtl. falsche Meldung, wenn Enumeration Protection aktiv ist | im Emulator nicht prüfbar | **nicht behoben**, offener Punkt für das echte Projekt |
| 8 | niedrig | Pixelgröße wird nur in der App begrenzt, nicht am Server | richtig; relevant erst mit echter KI (Kosten pro Token) | **nicht behoben**, offener Punkt |
| 9 | niedrig | „Abbrechen“ während des Speicherns schließt den Dialog, gespeichert wird trotzdem | **bestätigt** am Code | **behoben (B-7)**, mit Widget-Test |
| 10 | niedrig | Unplausible Makros aus Open Food Facts werden übernommen | **bestätigt** am Code | **behoben (B-6)**, mit Unit-Tests |
| 11 | niedrig | Server rechnet Bildgröße mit Base64-Füllzeichen; ein Bild mit genau 2 MB wird abgelehnt | **bestätigt** durch einen roten Grenzwert-Test | **behoben (B-3)** |
| 12 | niedrig | Position wird an zwei Stellen fast gleich gelesen; Grammgrenzen doppelt | richtig | **nicht übernommen:** Refactoring ohne Fehlerwirkung, kurz vor der Abgabe zu riskant |
| 13 | niedrig | `totalKcal` gespeichert, aber nicht gelesen | richtig; die App rechnet die Summe aus den Positionen | **nicht übernommen:** Das Feld ist laut Architektur für spätere Auswertungen (US-13) vorgesehen |
| 14 | niedrig | `USE_EMULATORS` ist standardmäßig `true` | richtig | **nicht übernommen:** bewusst so, damit die App für jedes Teammitglied lokal ohne Konfiguration startet (README). Vor einem Release-Build umstellen |

**Bilanz:** 14 Funde. Davon wurden 5 behoben (1, 6, 9, 10, 11) und 2 teilweise behoben (2, 4). 4 stehen als offene Punkte oder Risiken in testing.md (3, 5, 7, 8), 3 haben wir begründet nicht übernommen (12, 13, 14). Unberechtigt war keiner. Ein Fund (7) war als Vermutung gekennzeichnet und ließ sich nicht prüfen.

### Fund 1: anderer Lösungsweg als vorgeschlagen

Der Reviewer schlug vor, das Speichern in der App als Transaktion umzubauen. Eine Erweiterung der Rules hat er abgelehnt, weil das „US-21 vorwegnimmt“ (Bearbeiten von Einträgen). Wir haben trotzdem die Rules angepasst, aber **eng begrenzt**: Ein erneutes Speichern ist nur erlaubt, wenn sich außer dem Zeitstempel nichts ändert (`affectedKeys().hasOnly(['createdAt'])`). Inhaltliches Bearbeiten bleibt verboten. Das prüfen eigene Testfälle und ein Mutant (M14).

Die Gründe:
- Der Fehler liegt in der Abstimmung zwischen App und Rules, nicht in der App allein. Behoben wird er dort, wo er automatisiert testbar ist (Rules-Emulator).
- Die Änderung ist eine einzige Regel statt eines Umbaus des Speicherns kurz vor der Abgabe.
- Das Argument des Reviewers trifft nur auf eine *allgemeine* Update-Regel zu, nicht auf diese.

Der Vorschlag mit der Transaktion bleibt sinnvoll für Fund 4 und steht in den offenen Punkten.

### Was der Review nicht gefunden hat

Ein Review ist kein Qualitätsnachweis. Drei Probleme hat der Reviewer übersehen, gefunden haben sie andere Prüfungen:

- **Ein Unit-Test aus Phase 3 prüfte seinen Grenzwert nicht wirklich.** Der Test für „Anmeldung höchstens 5 Minuten alt“ rechnete mit der Konstante aus dem Code statt mit dem Wert aus der Anforderung. Hätte jemand die Konstante falsch gesetzt, wäre der Test mitgewandert und grün geblieben. Gefunden hat das erst der Mutationstest (testing.md, Abschnitt 6.3, M6). Der Review hat die Tests ausdrücklich nicht geprüft; dieselbe Schwäche hatte auch der neue Integrationstest zum Tageslimit.
- **Mindestlänge des Passworts nur in der App.** Gefunden hat das die Testfallgenerierung ([08](08-testfallgenerierung.md), TF-02).
- **Fehler 503 von Open Food Facts.** Gefunden im manuellen Systemtest (B-2). Dass die Suche nur eine Meldung mit Statuscode zeigt, hat der Reviewer unter „Geprüft, kein Problem gefunden“ als korrekt eingestuft. Technisch stimmt das, für Nutzerinnen und Nutzer ist es unpraktisch.

### Erkenntnis

Der Review hat wie in Phase 3 die meisten echten Fehler gefunden, besonders an der Schnittstelle zwischen App und Rules (Fund 1). Die Liste „Geprüft, kein Problem gefunden“ war nützlich: Sie zeigt, welche Stellen der Reviewer tatsächlich angesehen hat. Sie ist aber kein Beweis für Fehlerfreiheit, wie die drei übersehenen Probleme zeigen. Erst die Kombination aus Review, Black-Box-Testfällen, Integrationstests und Mutationstest hat das Bild vollständig gemacht.

---

## Rohausgabe (unverändert)

# Code-Review KI-Kalorientracker: Functions, Firestore-Rules und Flutter-App

Ich habe nur gelesen und nichts im Repository geändert. Bereits bekannte Einschränkungen aus `docs/implementation.md` Abschnitt 5 melde ich nicht erneut als Fund. Das betrifft TTL-Policy, das Schreiben durch ein Zweitgerät nach dem Löschen, fehlende Rules-Tests, ungeprüfte Einzelpositionen und Enumeration bei der Registrierung.

## Funde (nach Schweregrad sortiert)

### Fund 1 – Kategorie 1 – **hoch**
**Wo:** `app/lib/repositories/entry_repository.dart:44-47, 55-63`, `app/lib/screens/entry_editor_screen.dart:52-54`, `firestore.rules:44-45`

**Beschreibung:** Die App vergibt die Eintrags-ID vorab und speichert mit `set()`. Laut Kommentar soll ein zweiter Speicherversuch „denselben Eintrag überschreiben“ (so auch implementation.md §4 Nr. 6). Die Rules erlauben für `entries` aber nur `create`. Existiert das Dokument schon, ist ein zweites `set()` ein **update** und wird mit `permission-denied` abgelehnt. Der Wiederholungsweg, für den die feste ID eingeführt wurde, funktioniert also nie.

**Szenario:** Langsames Netz. `set()` braucht länger als 10 s, dann kommt `TimeoutException` und die Meldung „Keine Verbindung“. Der Schreibvorgang bleibt im SDK aber gepuffert und wird danach angelegt. Die Person tippt erneut auf „Speichern“. Das ist jetzt ein update, die Rules lehnen ab, und es erscheint „Speichern fehlgeschlagen. Bitte erneut versuchen.“ Das wiederholt sich endlos. Gleichzeitig steht der Eintrag schon in der Tagesübersicht. Die Person bricht ab und erfasst die Mahlzeit neu, das ergibt einen doppelten Eintrag. Die E2E-Tests fangen das nicht, weil es keine Rules-Tests gibt.

**Behebung:** Speichern als Transaktion: `tx.get(doc)`; existiert es schon, gilt das als Erfolg, sonst `tx.set(...)`. Transaktionen laufen nur mit Server und werden offline nicht gepuffert, damit ist auch Fund 4 erledigt. Die Alternative wäre, `permission-denied` abzufangen und mit `get(Source.server)` zu prüfen, ob das Dokument existiert. Die Rules um ein allgemeines `update` zu erweitern würde ich nicht empfehlen, weil das US-21 vorwegnimmt.

---

### Fund 2 – Kategorie 3 – **mittel**
**Wo:** `functions/src/meal/usageLimit.ts:17, 76-84`, `functions/src/meal/analyzeMealCore.ts:46`, `app/lib/services/meal_analysis_service.dart:61-62`

**Beschreibung:** Das Gesamtlimit von 300 pro Tag ist eine Kostenbremse, aber man kann damit den Dienst für alle sperren. Die Registrierung ist offen und hat keine E-Mail-Bestätigung (`auth_service.dart:18-19`, `analyzeMeal` prüft nur `request.auth`). Zehn Wegwerf-Konten mit je 30 Analysen sperren die KI-Analyse für **alle** Personen bis Mitternacht. Außerdem kennt `remainingToday` nur das Limit pro Person. Ist das Gesamtlimit erreicht, zeigt die App „Heute noch 25 Analysen möglich“ und beim nächsten Versuch „Tageslimit erreicht“.

**Szenario:** Ein Skript legt 10 Konten an und ruft je 30-mal `analyzeMeal` mit einem gültigen 1-px-JPEG auf. Danach bekommt jede Person `resource-exhausted`.

**Behebung:** Das als bekannte Einschränkung dokumentieren und mindestens eines davon umsetzen:
- E-Mail-Bestätigung vor der Analyse verlangen (`request.auth.token.email_verified`)
- ein kleineres Limit für neue Konten
- `remaining = min(persönlich, global)` zurückgeben und beim Gesamtlimit einen eigenen `reason` (z. B. `GLOBAL_LIMIT`) mit passender Meldung senden

---

### Fund 3 – Kategorie 1/2 – **mittel**
**Wo:** `app/lib/repositories/entry_repository.dart:30`, `app/lib/repositories/profile_repository.dart:31`, `app/lib/screens/home_screen.dart:143`, `app/lib/widgets/auth_gate.dart:93`

**Beschreibung:** Beide Streams verwerfen leere Ergebnisse aus dem Zwischenspeicher und warten auf eine Bestätigung vom Server. Ohne Verbindung kommt die nie. Die Oberfläche zeigt dann **endlos einen Ladekreis**, ohne Hinweis und ohne Zeitlimit. Das widerspricht NFR-08 („Ohne Verbindung zeigt die App einen Hinweis“).

**Szenario:** Die App wird morgens im Flugmodus geöffnet, heute gibt es noch keinen Eintrag. `watchDay` meldet nur „leer, aus dem Cache“, der Filter wirft das weg, und `HomeScreen` zeigt dauerhaft den Spinner. Dasselbe passiert in `ProfileGate`, wenn auf einem neuen Gerät offline angemeldet wird.

**Behebung:** Nach einer Wartezeit (z. B. 10 s) mit `isFromCache == true` einen Hinweis „Keine Verbindung“ zeigen, mit „Erneut versuchen“. Alternativ das leere Cache-Ergebnis anzeigen und deutlich als „offline/unbestätigt“ kennzeichnen.

---

### Fund 4 – Kategorie 1 – **mittel**
**Wo:** `app/lib/repositories/entry_repository.dart:58-63`, `app/lib/repositories/profile_repository.dart:41-46`, `app/lib/widgets/save_error.dart:12-13`, `app/lib/screens/goal_screen.dart:46-52`, `app/lib/screens/entry_editor_screen.dart:113-127`

**Beschreibung:** `.timeout()` bricht nur das Warten ab, nicht den Schreibvorgang. Das SDK hält ihn weiter in der Warteschlange und sendet ihn später. Die Meldung „Keine Verbindung“ ist dann falsch, denn die Daten werden später doch gespeichert („Offline-Erfassung durch die Hintertür“, architecture.md 6.4). Beim Profil zeigt das SDK den Wert schon lokal an.

**Szenarien:**
- **Eintrag:** Die Verbindungsprüfung klappt, danach bricht das Netz ab. Nach 10 s Timeout erscheint die Fehlermeldung, die Person tippt auf „Abbrechen“ (US-06 AK4: „verwirft vollständig“). Wenn die Verbindung zurückkommt, ist der Eintrag trotzdem gespeichert.
- **Ersteinrichtung offline:** `GoalScreen` zeigt nach 10 s „Keine Verbindung“. Der lokale Schreibvorgang liefert aber sofort ein Profil-Dokument (`exists == true`), also wechselt `ProfileGate` gleich zur Startseite, obwohl am Server nichts gespeichert ist.

**Behebung:**
- Einträge: Transaktion wie in Fund 1.
- Profil: Entweder ebenfalls eine Transaktion oder vor dem Schreiben dieselbe Serverprüfung wie bei Einträgen. Dazu in `watchProfile` Ergebnisse mit `hasPendingWrites && isFromCache` nicht als gespeichertes Profil werten.

---

### Fund 5 – Kategorie 3 – **mittel**
**Wo:** `firestore.rules:22-35, 44`

**Beschreibung:** Bekannt ist nur, dass eine manipulierte App die **eigene Bilanz** verfälschen kann. Unerwähnt ist die **Kostenseite**. Die Rules begrenzen weder die Größe einer Position (beliebig lange Strings und beliebige Felder in den bis zu 50 Maps, also bis knapp 1 MiB pro Dokument) noch die Anzahl der Einträge.

**Szenario:** Ein Skript mit gültigem Token legt in einer Schleife unter `users/{uid}/entries` Einträge mit je ~1 MiB an. Speicher und Schreibvorgänge kosten Geld, und mit beliebig vielen Konten gibt es keine Obergrenze. Das untergräbt die Kostenbremse aus NFR-03.

**Behebung:** Mindestens den Typ und die Länge der Felder einer Position prüfen. Das geht ohne Schleife, z. B. mit einer Hilfsfunktion für `positions[0..n]` über eine feste Obergrenze, oder mit einer kleineren Höchstzahl an Positionen. Zusätzlich die Budgetwarnung aktivieren (hosting.md) und die Kostenseite als Einschränkung dokumentieren.

---

### Fund 6 – Kategorie 1 (Anforderung) – **mittel**
**Wo:** `app/lib/**` (kein Treffer für „Beratung“ oder „Gesundheit“)

**Beschreibung:** NFR-06, Teil 2 verlangt: „Die App enthält einen Hinweis, dass sie keine Ernährungs- oder Gesundheitsberatung ist.“ Diesen Hinweis gibt es nirgends in der App. Implementation.md §1 erklärt die Anforderungen trotzdem für umgesetzt.

**Szenario:** Bei der Sichtprüfung nach NFR-06 findet sich kein Hinweis, die Prüfung schlägt fehl.

**Behebung:** Einen Hinweis in den Einstellungen und/oder bei der Ersteinrichtung (`GoalScreen`, `isFirstSetup`) ergänzen.

---

### Fund 7 – Kategorie 1/2 – **niedrig** (Vermutung)
**Wo:** `app/lib/screens/delete_account_screen.dart:47-53`, `app/lib/services/auth_service.dart:38-42, 72`

**Beschreibung:** „Erneut versuchen“ nach verlorener Antwort beruht darauf, dass `reauthenticate` für ein schon gelöschtes Konto `user-not-found` liefert (`accountGone`). Architecture.md 7 verlangt aber **Email Enumeration Protection**. Ist sie aktiv, gibt Firebase meines Wissens stattdessen `invalid-credential` bzw. `invalid-login-credentials` zurück. Am Emulator ist das nicht überprüfbar.

**Szenario:** `deleteAccount` löscht am Server vollständig, aber die Antwort geht verloren (75-s-Timeout). Die App zeigt „Erneut versuchen“. Die Person gibt das richtige Passwort ein und sieht „Das Passwort ist falsch.“ Sie bleibt lokal angemeldet und glaubt, das Konto bestehe noch.

**Behebung:** Bei `invalid-credential` im Wiederholungsfall `user.reload()` aufrufen. `user-not-found` oder `user-token-expired` gilt dann als `accountGone`. Alternativ vor der erneuten Anmeldung die Function direkt mit dem noch gültigen Token aufrufen. Den Ablauf mit echtem Projekt und aktivem Schutz testen.

---

### Fund 8 – Kategorie 3 – **niedrig**
**Wo:** `functions/src/meal/schemas.ts:9-10`, `functions/src/meal/analyzeMealCore.ts:88-92`, `functions/src/meal/vertexAnalyzer.ts:57-67`

**Beschreibung:** NFR-03 (max. 1024 px) wird nur in der App durchgesetzt (`photo_capture_screen.dart:64-65`). Der Server prüft nur 2 MB, nicht die Pixelmaße. Bei Gemini steigt die Zahl der Bild-Tokens mit der Auflösung.

**Szenario:** Ein manipulierter Client schickt 2-MB-JPEGs mit 4000×3000 px. Jede Analyse kostet dann ein Vielfaches an Tokens, obwohl nur 30 Aufrufe pro Person erlaubt sind.

**Behebung:** Die Abmessungen serverseitig aus dem Bildkopf lesen (z. B. `image-size`) und Bilder über 1024 px ablehnen. Alternativ `mediaResolution` in der Gemini-Config begrenzen.

---

### Fund 9 – Kategorie 1 – **niedrig**
**Wo:** `app/lib/screens/entry_editor_screen.dart:135-139` (in Verbindung mit 113-127)

**Beschreibung:** „Abbrechen“ (X) und die Zurück-Taste funktionieren auch während `_busy`. Ein laufendes `save()` läuft weiter.

**Szenario:** Die Person tippt auf Speichern und gleich danach auf X. Der Bildschirm schließt sich, der Eintrag wird trotzdem gespeichert. Das widerspricht US-06 AK4 („Abbrechen verwirft vollständig“).

**Behebung:** Während `_busy` das X deaktivieren und `PopScope(canPop: !_busy)` setzen. Es geht nur um die laufende Anfrage des Buttons, keine künstliche Verzögerung.

---

### Fund 10 – Kategorie 2 – **niedrig**
**Wo:** `app/lib/models/food_product.dart:58, 65-67`

**Beschreibung:** Bei den kcal wird ein Datenfehler aus Open Food Facts abgefangen (0–900), bei den Makros nicht. Negative oder unplausible Werte werden übernommen. Der Server hat für KI-Werte genau diese Prüfung (`schemas.ts:30-37`).

**Szenario:** Ein Produkt hat `proteins_100g: 250` (z. B. mg statt g). Bei 100 g Menge zeigt der Prüfdialog „E 250 g“, und das wird gespeichert.

**Behebung:** Jede Makro-Angabe auf 0–100 und die Summe auf ≤ 105 prüfen. Ungültige Werte auf `null` bzw. 0 setzen oder das Produkt verwerfen.

---

### Fund 11 – Kategorie 2 – **niedrig** (praktisch kaum relevant)
**Wo:** `functions/src/meal/analyzeMealCore.ts:89` und `app/lib/domain/image_check.dart:33`

**Beschreibung:** Der Server berechnet die Größe aus der Base64-Länge inklusive Padding und überschätzt sie um bis zu 2 Byte. Die App prüft die echten Bytes.

**Szenario:** Ein Bild mit 2 097 151 oder 2 097 152 Byte besteht die Prüfung in der App. Der Server berechnet 2 097 153 Byte und meldet `invalid-argument`, die App zeigt „Foto oder Text konnte nicht verarbeitet werden“.

**Behebung:** Das Padding abziehen: `size = len*3/4 - (endsWith('==') ? 2 : endsWith('=') ? 1 : 0)`. Alternativ `Buffer.byteLength(b64, 'base64')` verwenden.

---

### Fund 12 – Kategorie 5 – **niedrig**
**Wo:** `app/lib/services/meal_analysis_service.dart:75-88` gegenüber `app/lib/models/position.dart:66-76`. Mengengrenzen: `widgets/position_tile.dart:77`, `screens/food_search_screen.dart:143`, `functions/src/meal/schemas.ts:28`

**Beschreibung:**
- Positionen werden aus einer Map an zwei Stellen fast gleich gelesen (gleiche Defaults, gleiche Casts).
- Der Gramm-Bereich 1–5000 steht als Zahl an zwei Stellen in der App, ohne gemeinsame Konstante. Die Fehlertexte `'1–5000'` und „1 bis 5000 g“ sind ebenfalls doppelt.

**Szenario:** Wird die Obergrenze auf dem Server geändert, z. B. auf 3000, akzeptiert der Prüfdialog weiter 5000. Wird ein Feld umbenannt, muss man zwei Parser anpassen.

**Behebung:** `parseAnalysisResult` sollte `Position.fromMap({...p, 'source': 'ai'})` nutzen. Dazu `minGrams` und `maxGrams` in `domain/validators.dart` mit einer Funktion `validateGrams`.

---

### Fund 13 – Kategorie 4/5 – **niedrig**
**Wo:** `app/lib/repositories/entry_repository.dart:61`, `app/lib/models/entry.dart:18`, `app/lib/screens/home_screen.dart:145`, `firestore.rules:30-31`

**Beschreibung:** `totalKcal` wird gespeichert und von den Rules geprüft, aber nirgends gelesen. Die App rechnet die Summe immer aus den Positionen neu. Laut architecture.md 6.4 summiert die App dagegen `totalKcal`. Das Feld ist redundant, und es ist nicht festgelegt, welcher Wert gilt.

**Szenario:** Ein manipulierter Client speichert `totalKcal: 0` mit Positionen über 2000 kcal. Die App zeigt 2000, eine spätere Auswertung über `totalKcal` (z. B. US-13) würde 0 zeigen.

**Behebung:** Das Feld weglassen (aus den Rules und dem Schreibcode entfernen) oder ausdrücklich als einzige Quelle festlegen und die Dokumentation angleichen.

---

### Fund 14 – Kategorie 4 – **niedrig**
**Wo:** `app/lib/config/app_config.dart:40-43`, `app/lib/firebase_bootstrap.dart:22-27`

**Beschreibung:** `USE_EMULATORS` steht standardmäßig auf `true`. Ein Release-Build ohne `--dart-define` verbindet sich still mit `localhost:8080/9099/5001`.

**Szenario:** Jemand baut eine APK für Testpersonen und vergisst ein Flag. Die App startet zwar, aber Login und Speichern schlagen auf dem Gerät mit Netzwerkfehlern fehl, ohne erkennbare Ursache.

**Behebung:** Der Standard sollte `!kReleaseMode` sein. Alternativ im Release-Modus mit Demo-Projekt-ID beim Start eine klare Fehlermeldung zeigen oder `assert` verwenden.

---

## Gesamteinschätzung

Der Code ist für einen Prototyp sauber aufgebaut. Die Kernlogik ist von Firebase getrennt und testbar, die Fehlerbehandlung ist durchdacht, und viele frühere Review-Funde sind nachvollziehbar eingearbeitet und kommentiert. Die serverseitigen Grundlagen sind solide: Authentifizierung, Prüfung der KI-Antwort, Transaktion für das Tageslimit, wiederholbares Löschen.

Die größte Schwäche liegt im Zusammenspiel von App, Rules und Firestore-Offline-Verhalten. Der Mechanismus, der doppelte Einträge verhindern soll, wird von den Rules abgelehnt (Fund 1). Timeouts brechen Schreibvorgänge nicht ab, und offline drehen Ladekreise ohne Ende (Fund 3, 4). Alle drei lassen sich mit Transaktionen und einem Offline-Hinweis mit wenig Aufwand beheben, sollten aber vor Tests mit echten Personen erledigt sein.

Auf der Sicherheits- und Kostenseite fehlt vor allem die Einsicht, dass das Gesamtlimit mit wenigen Konten zur Sperre für alle wird, und dass die Rules unbegrenzt Speicher zulassen. Außerdem fehlt der Hinweis aus NFR-06.

## Geprüft, kein Problem gefunden

**analyzeMeal**
- `analyzeMeal.ts:50`: Die Anmeldeprüfung kommt vor allem anderen.
- `createAnalyzer`: Eine fehlerhafte Konfiguration bricht ab, statt still Demo-Werte zu liefern. Bei einem Fehler wird nichts gezählt.
- `analyzeMealCore.ts:26-28`: Erst wird die Eingabe geprüft, dann gezählt. Ungültige Anfragen verbrauchen kein Kontingent.
- `usageLimit.ts:76-84`: Zähler pro Person und gesamt in einer Transaktion, damit ohne Race Condition. `todayInVienna` liefert über `en-CA` korrekt JJJJ-MM-TT.
- `release` erfolgt nur bei vorübergehenden Fehlern. `HttpsError` (deadline) wird nicht zurückgebucht, wie in architecture.md 6.2 festgelegt.
- KI-Antwort: `safeParse` gegen das zod-Schema, leere oder ungültige Liste ergibt `not-found`/`NO_FOOD_DETECTED`. Das Makro-Refine ist plausibel. `grams` wird vor `checkUserText` gerundet, der Abgleich mit `String(p.grams)` stimmt also.
- `matchesImageType`: 24 Base64-Zeichen ergeben 18 Bytes, das reicht für die WebP-Signatur an Offset 8–12. Data-URLs werden von `z.base64()` abgelehnt.
- Prompt: Der Nutzertext ist abgegrenzt, `<>` werden entfernt, die Regeln stehen in der Systemanweisung. Die Logs enthalten weder Nutzertext noch Bild.
- `vertexAnalyzer.ts`: Der Timer wird in `finally` aufgeräumt. Ein Abbruch wird zu `deadline-exceeded`, ungültiges JSON landet bei der Schema-Prüfung.

**deleteAccount**
- `auth_time` fehlt oder ist zu alt (inklusive Toleranz für Uhrabweichung, `!(age <= MAX)` fängt auch `NaN`/`undefined` ab) ergibt `failed-precondition`.
- Reihenfolge Daten → Konto → Daten. `recursiveDelete` erfasst `entries` und `aiUsage`, `auth/user-not-found` wird toleriert, der Ablauf ist wiederholbar. Geloggt wird nur die uid.

**Rules**
- `aiUsage` ist für die App nur lesbar, `aiUsageGlobal` gar nicht erreichbar. Löschen ist aus der App gesperrt.
- Profil: `hasOnly`, Typ `int`, Bereich 800–6000, `updatedAt == request.time`. `set()` ohne merge passt für create und update, Wiederholungen sind also erlaubt.
- `createdAt == request.time` funktioniert mit `FieldValue.serverTimestamp()`, auch wenn die Schreiboperation gepuffert und später gesendet wird.
- `Entry.sumKcal` und das Tagesziel sind Dart-`int`. Das JS-SDK kodiert sichere Ganzzahlen als integerValue, `is int` greift also auch im Web.

**App**
- `AuthGate` räumt beim Abmelden den Navigator ab (US-01 AK4). `ProfileGate` zeigt beim Löschen über das `deleting`-Flag einen Ladebildschirm statt der Ersteinrichtung.
- `callFunction`: Fehlercodes werden einheitlich übersetzt, mit zweitem Timeout als Sicherheitsnetz. Die Meldungen in `analysisErrorMessage` und `deletionErrorMessage` entsprechen US-03 AK3 bzw. architecture.md 6.3.
- Bildprüfung in der App ist identisch mit dem Server (Typ und 2 MB, Ausnahme siehe Fund 11). Die Textlänge wird in UTF-16 gezählt, `maxLength` im TextField zählt dagegen Grapheme. `deleteTempFile` entfernt die Kopie von image_picker.
- `PhotoCaptureScreen`: Die Anfragenummer verwirft Ergebnisse abgebrochener Analysen.
- Prüfdialog: `_Row` hat einen stabilen Key. Beim Ersetzen entsteht ein neuer Key, das Mengenfeld zeigt den neuen Wert. Eine ungültige Menge sperrt „Speichern“, eine leere Liste ebenso (US-06 AK5).
- `BarcodeScanScreen`: Lifecycle, `_busy`-Sperre und Neustart nach Abbruch sind korrekt. Bei manueller Eingabe wird die Länge 8/13 geprüft.
- `GramsDialog`: Bereich 1–5000, die Vorbelegung ist markiert.
- `FoodDatabaseService`: Timeout, `ClientException`, 404, 429, andere Statuscodes und ungültiges JSON werden alle in Meldungen übersetzt. Der Barcode wird URL-kodiert.
- Validatoren: Für das Tagesziel sind nur Ziffern erlaubt (kein `+2200` oder `0x…`). Beim Login lautet die Meldung bei unbekannter E-Mail und falschem Passwort gleich (US-01 AK3).
- `HomeScreen`: Der Mitternachts-Timer abonniert den neuen Tag. Ein negatives Budget wird als „über Ziel“ angezeigt (US-12 AK1). Eine Zieländerung wirkt sofort über das neu gebaute `ProfileGate` (US-02 AK3).
