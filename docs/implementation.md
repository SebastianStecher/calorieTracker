# Implementierung (Phase 3)

Dieses Dokument beschreibt den Prototyp: was umgesetzt ist, wie der Code aufgebaut ist, wie wir vorgegangen sind und wo wir von der Architektur aus Phase 2 abweichen. Wie die App gestartet wird, steht im [README](../README.md#setup-und-start). Wie AI bei der Umsetzung eingesetzt wurde, steht in [ai-usage.md](ai-usage.md#phase-3-implementierung).

## 1. Umfang des Prototyps

Alle Must-Stories aus [mvp.md](mvp.md) sind umgesetzt. Der Kernanwendungsfall (Mahlzeit per Foto und Text erfassen, prüfen, speichern, in der Tagesbilanz sehen) lässt sich vollständig vorführen.

| Story | Inhalt | Umsetzung (Auswahl) | Geprüft durch |
|---|---|---|---|
| US-01 | Registrieren, anmelden, abmelden | `screens/auth/`, `services/auth_service.dart` | E2E P1 |
| US-02 | Kalorienziel festlegen und ändern | `screens/goal_screen.dart`, `repositories/profile_repository.dart`, `firestore.rules` | E2E P1, Unit-Tests |
| US-03 | Mahlzeit per Foto erfassen | `screens/photo_capture_screen.dart`, `services/meal_analysis_service.dart`, Function `analyzeMeal` | E2E P4, 35 Function-Tests |
| US-04 | Freitext zum Foto, Grammangaben exakt übernehmen | Function `analyzeMeal` (`checkUserText`, Prompt), Tag „vom Nutzer angegeben“ | E2E P4, Function-Tests |
| US-06 | KI-Ergebnis prüfen und korrigieren | `screens/entry_editor_screen.dart` | E2E P2, P4 |
| US-08 | Lebensmittel in der Datenbank suchen | `screens/food_search_screen.dart`, `services/food_database_service.dart` | E2E P2, Unit-Tests |
| US-09 | Barcode scannen | `screens/barcode_scan_screen.dart` | E2E P3 (mit simulierter Kamera) |
| US-12 | Tagesbilanz | `screens/home_screen.dart`, `domain/day.dart` | E2E P2, Unit-Tests |
| US-22 | Konto löschen | `screens/delete_account_screen.dart`, Function `deleteAccount` | E2E P5, 7 Function-Tests |

Die Tests in dieser Phase sind Entwicklertests: Unit-Tests (27 in der App, 42 in den Functions) und Ende-zu-Ende-Skripte, die die gebaute Web-App im Browser bedienen (P1–P5 mit zusammen 87 Prüfungen). Die systematische Teststrategie mit Testfällen zu allen Akzeptanzkriterien folgt in Phase 4.

## 2. Aufbau des Codes

```
app/lib/
  config/         AppConfig: alle Einstellungen über --dart-define
  domain/         reine Logik ohne Flutter/Firebase: Validierung, Tag, Bildprüfung
  models/         Profile, Entry, Position, FoodProduct (+ toMap/fromMap)
  repositories/   Firestore-Zugriffe (ProfileRepository, EntryRepository)
  services/       Auth, Open Food Facts, Cloud Functions (MealAnalysis, Account)
  screens/        Bildschirme
  widgets/        AuthGate (Weiche Login/Ziel/Startseite), kleine Bausteine
functions/src/
  analyzeMeal.ts         Einstieg der Function, wählt KI (Vertex oder Demo)
  meal/                  Kernlogik, Schemas (zod), Prompt, Tageslimit, Vertex-Anbindung
  deleteAccount.ts       Einstieg der Function
  account/               Kernlogik Konto löschen
firestore.rules          Zugriffsregeln
```

Die Schichten entsprechen [architecture.md, Abschnitt 3.4](architecture.md): Bildschirme sprechen nur mit Services und Repositories, Firebase-Code steht nur dort. Services und Repositories werden einmal in `main.dart` erzeugt und über `Provider` weitergegeben.

In den Cloud Functions ist die Logik jeweils in eine **Kernfunktion ohne Firebase-Abhängigkeiten** ausgelagert (`analyzeMealCore`, `deleteAccountCore`). KI, Zähler und Datenbank kommen als Schnittstellen herein. Dadurch lassen sich alle Fälle (Limit erreicht, KI liefert Unsinn, Abbruch zwischen zwei Löschschritten) mit schnellen Unit-Tests prüfen, ohne Emulator und ohne echte KI.

## 3. Vorgehen

Wir haben in **Arbeitspaketen** gearbeitet. Jedes Paket wurde fertig implementiert, getestet und als eigener Commit gepusht. Danach kam ein Code-Review durch eine zweite, unabhängige AI-Sitzung. Die Korrekturen daraus haben wir eingearbeitet und erneut getestet, meist als eigenen Commit.

| Paket | Inhalt | Commits |
|---|---|---|
| 0 | Projektstruktur, Emulatoren, App-Grundgerüst | `b6b41e5` |
| 1 | Registrierung, Login, Kalorienziel | `c223f68` |
| 2 | Suche, Eintrag speichern, Tagesbilanz | `3f6edf8` |
| 3 | Barcode-Scan | `f80c4e9` |
| 4 | `analyzeMeal` in 5 Iterationen, Foto-Erfassung in der App, Review-Fixes | `863731a` … `3aafde3`, `9274fbe`, `67381c6` |
| 5 | Konto löschen (Function und App), Review-Fixes | `1e6c522`, `2108412`, `3fcab1e` |
| 6 | Refactoring mit AI, Android-Berechtigungen, Dokumentation | `2bb80ea`, `bf10964` und folgende |

Nach jedem Paket liefen **alle** bisherigen E2E-Tests erneut (Regressionstest). Dabei wurde zweimal ein Fehler gefunden, den eine Korrektur an anderer Stelle verursacht hatte (siehe [ai-usage.md](ai-usage.md#phase-3-implementierung)).

### 3.1 Iterativ entwickelte Funktion: `analyzeMeal`

`analyzeMeal` ist die komplexeste Funktion des Projekts. Sie prüft die Eingabe, bucht das Tageslimit, ruft die KI auf und prüft deren Antwort. Wir haben sie mit AI in fünf Schritten entwickelt. Jeder Schritt hatte eigene Tests und wurde im Emulator geprüft, bevor der nächste begann.

| Iteration | Ziel | Ergebnis |
|---|---|---|
| 1 `863731a` | Grundgerüst: Login prüfen, Eingabe prüfen (zod), Demo-KI | 401 ohne Login, 400 bei falscher Eingabe, Grammangaben aus dem Text |
| 2 `5b5df8d` | KI-Antwort gegen ein Schema prüfen (FR-04) | unplausible Werte werden verworfen statt angezeigt |
| 3 `6a45311` | Tageslimit 30 Anfragen pro Person (NFR-03) | Zähler in einer Firestore-Transaktion, Tag in Wiener Zeit; 31. Aufruf → 429 |
| 4 `fa81892` | echte KI: Gemini über Vertex AI in Frankfurt (ADR-002) | Prompt mit Regeln, JSON-Schema an das Modell, Demo-Modus bleibt für lokal |
| 5 `3aafde3` | Härtung nach AI-Code-Review (10 Funde) | Gesamtlimit, Zeitlimit 20 s, Dateisignatur, Fehlerarten, `fromUserText` nur mit Beleg im Text |

Der Ablauf der Function entspricht [architecture.md, Abschnitt 6.2](architecture.md). Was die AI vorgeschlagen hat und was wir geändert haben, steht in [ai-usage.md](ai-usage.md#phase-3-implementierung).

### 3.2 Demo-Modus der KI

Lokal gibt es kein Google-Cloud-Projekt und damit keine echte KI. Damit der Kernanwendungsfall trotzdem vorführbar und testbar ist, hat `analyzeMeal` einen **Demo-Modus** (`functions/src/meal/analyzer.ts`). Er erkennt kein Bild, liefert aber nachvollziehbare Werte. Grammangaben aus dem Text („150 g Reis“, „1 EL Olivenöl“) werden ausgewertet wie bei der echten KI, ohne Text kommt eine feste Beispielmahlzeit. Die App zeigt im Prüfdialog deutlich „Demo-Modus: Beispielwerte ohne echte KI“.

Welche KI genutzt wird, steuert `AI_MODE` in `functions/.env`:

| Umgebung | `AI_MODE` | Verhalten |
|---|---|---|
| Emulator / Demo-Projekt | leer, `demo` oder `vertex` | Demo-Modus (bei `vertex` mit Warnung im Log) |
| echtes Projekt | `vertex` | Gemini über Vertex AI, `europe-west3` |
| echtes Projekt | `demo` | Demo-Modus, z. B. für eine Vorführung ohne Kosten |
| echtes Projekt | nicht gesetzt | Fehler: Ein Tippfehler soll nicht still Beispielwerte liefern |

Die Anbindung an Vertex AI ist implementiert und mit einem simulierten Client getestet (`vertexAnalyzer.test.ts`). Ein Lauf gegen das echte Modell steht aus, weil das Firebase-Projekt noch nicht angelegt ist (siehe 5.).

### 3.3 Refactoring

Nach Paket 5 hat eine unabhängige AI-Sitzung den ganzen Code nach Refactoring-Kandidaten durchsucht. Umgesetzt wurden:

- `services/callable.dart`: ein gemeinsamer Ablauf für alle Aufrufe von Cloud Functions (Zeitlimit, Fehlercodes, unerwartete Fehler); vorher doppelt in zwei Services,
- `_Row` im Prüfdialog statt drei parallel gepflegter Listen, Zeilen-Widget nach `widgets/position_tile.dart` ausgelagert,
- `appFunctions` in `firebase_bootstrap.dart`: Region und Emulator der Functions an einer Stelle.

Ein Mixin für alle Formulare haben wir verworfen. Alle Unit- und E2E-Tests liefen danach unverändert grün. Details: [ai-log/06](ai-log/06-code-reviews-und-refactoring.md#refactoring).

## 4. Abweichungen von der Architektur

| # | Architektur (Phase 2) | Umsetzung | Grund |
|---|---|---|---|
| 1 | Zielplattform Android (NFR-07) | entwickelt und getestet als **Web-App in Chrome**; Android-Projekt mit Berechtigungen (Internet, Kamera) ist eingerichtet, aber noch nicht auf einem Gerät getestet | schneller Entwicklungszyklus, automatische Tests im Browser; Gerätetest folgt in Phase 4 |
| 2 | echtes Firebase-Projekt (Blaze) | **Firebase Emulator Suite** mit Demo-Projekt `demo-kalorientracker` | kein Google-Konto nötig, keine Kosten, jedes Teammitglied kann sofort starten; Wechsel nur über Konfiguration (README) |
| 3 | `analyzeMeal` ruft immer Gemini auf | zusätzlich **Demo-Modus** (3.2) | ohne Cloud-Projekt sonst nicht vorführbar |
| 4 | Tageslimit 30 pro Person | zusätzlich **Gesamtlimit 300 pro Tag** für alle Konten (`aiUsageGlobal/{Tag}`) | Review-Fund: mit vielen Wegwerf-Konten ließe sich das Limit pro Person umgehen (Kosten, NFR-03) |
| 5 | Zähler ohne Ablauf | Zähler haben ein Feld `expireAt` (7 Tage) | alte Zähler sollen nicht ewig liegen bleiben; im echten Projekt muss dafür eine **TTL-Policy** auf `expireAt` angelegt werden |
| 6 | Eintrag mit `add()` speichern | Dokument-ID wird in der App vorab erzeugt, Speichern mit `set()`; davor kurzer Lesezugriff auf den Server | ohne Verbindung meldet die App sofort „Keine Verbindung“ (NFR-08), und ein zweiter Speicherversuch erzeugt keinen doppelten Eintrag |
| 7 | Security Rules wie in 6.4 | strenger: nur erlaubte Felder (`hasOnly`), `createdAt`/`updatedAt` = Serverzeit, Datumsformat, max. 50 Positionen | Review-Funde Paket 1 und 2; [architecture.md 6.4](architecture.md) wurde angepasst |
| 8 | `User-Agent` bei Open Food Facts | nur in der Android-App gesetzt | Browser erlauben keinen eigenen `User-Agent`; Open Food Facts akzeptiert Web-Anfragen trotzdem (CORS offen) |
| 9 | – | Barcode-Scan im **Browser** lädt die Bibliothek `zxing-wasm` von einem CDN (jsDelivr) | so liefert es das Paket `mobile_scanner` aus; dabei sieht das CDN die IP-Adresse. In der Android-App betrifft das nicht. Selbst hosten wäre möglich, lohnt sich für den Prototyp aber nicht |
| 10 | – | Hinweisbalken der Firebase-Emulatoren per CSS ausgeblendet (`app/web/index.html`) | er verdeckte den Speichern-Button; betrifft nur den lokalen Betrieb |
| 11 | Einstellungen nicht näher beschrieben | eigener Bildschirm „Einstellungen“ (E-Mail, Tagesziel, Abmelden, Konto löschen) | US-22 AK1 verlangt „Konto löschen“ in den Einstellungen |
| 12 | Foto wird nicht gespeichert (NFR-01) | zusätzlich: App prüft Format und Größe vor dem Senden und löscht die Zwischenkopie von `image_picker` auf Android/iOS | Review-Fund Paket 4 |

## 5. Bekannte Einschränkungen und offene Punkte

- **Echte KI noch nicht im Einsatz.** Es braucht ein Firebase-Projekt im Blaze-Tarif, Vertex AI aktiviert, `AI_MODE=vertex`, Deployment (`firebase deploy`), Budgetwarnung und die TTL-Policy (4., Punkt 5). Danach steht der Genauigkeitstest nach FR-05 an (Phase 4).
- **Ein abgebrochener Analyseversuch zählt zum Tageslimit.** Der Server hat den Versuch schon gebucht, die App sagt das beim Abbrechen. Vorübergehende Fehler (Netz, Überlastung der KI) werden zurückgebucht.
- **Text geht bei „Manuell erfassen“ verloren.** Wenn die Analyse scheitert und die Person zur manuellen Suche wechselt, wird der eingegebene Text nicht mitgenommen (Review-Fund Paket 4, bewusst zurückgestellt).
- **Web-Release-Build:** Zweimal (Barcode, Bildauswahl) lieferte im optimierten Web-Build eine Funktion ein falsches Ergebnis, im Debug-Build und in Unit-Tests aber nicht. Beide Male war eine `final`-Variable betroffen, die in einem `try`-Block nach `await` zugewiesen wurde. Umgebaut auf eine eigene Methode mit `return` im `try`, danach stabil. Die genaue Ursache im Compiler ist nicht bewiesen.
- **Nach dem Löschen eines Kontos** bleiben auf Android Daten im lokalen Firestore-Zwischenspeicher des Geräts, bis die App sie überschreibt. Außerdem gilt ein bereits ausgestelltes Login-Token noch bis zu einer Stunde. `deleteAccount` löscht deshalb nach dem Konto noch einmal die Daten. Ein zweites, gleichzeitig angemeldetes Gerät könnte danach aber theoretisch noch schreiben (Review-Fund Paket 5, Phase 4).
- **Keine Widget- und Rules-Tests.** Die Rules sind über die E2E-Tests indirekt geprüft (z. B. darf die App den KI-Zähler nicht ändern). Eigene automatisierte Tests dafür folgen in Phase 4.
- **Registrierung verrät, ob eine E-Mail schon registriert ist.** Beim Login ist das verhindert (US-01 AK3), bei der Registrierung bewusst nicht, weil sonst keine verständliche Meldung möglich wäre.

## 6. Zugangsdaten und Konfiguration

Im Repository stehen keine Zugangsdaten:

- Die App bekommt Projekt-ID, API-Key usw. über `--dart-define`. Im Code stehen nur Platzhalter für das Demo-Projekt, das außerhalb der Emulatoren nicht existiert.
- Die Functions lesen `functions/.env`, das per `.gitignore` ausgeschlossen ist. Eingecheckt ist nur die Vorlage `.env.example`.
- Vertex AI braucht keinen API-Schlüssel. Die Function meldet sich mit dem Dienstkonto des Projekts an (Application Default Credentials).
- Lokale Konfigurationsdateien mit echten Werten (`app/config/*.local.json`) sind ebenfalls ausgeschlossen.
