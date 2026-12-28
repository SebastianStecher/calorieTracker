# KI-Kalorientracker (Arbeitstitel)

Projekt im Rahmen der LV *Principles of AI-based Software Engineering*, FH Technikum Wien.
Team: 3 Personen · Plattform: Mobile App (Flutter) · Stand: Phase 5 – Evaluation und Abschlusspräsentation

## Projektidee

Eine Kalorien-Tracking-App für Menschen, die bereits regelmäßig tracken und dabei Zeit sparen wollen, ohne an Genauigkeit zu verlieren. Die App kombiniert zwei KI-Funktionen:

1. **KI-gestützte Erfassung:** Nutzer fotografieren ihre Mahlzeit und können zusätzlich Text eingeben, z. B. „150 g Reis gewogen, 1 EL Olivenöl". Die KI erkennt die Lebensmittel, schätzt Mengen und Nährwerte und berücksichtigt dabei die Textangaben. Das Ergebnis wird vor dem Speichern angezeigt und kann korrigiert werden.
2. **KI-Mahlzeitvorschlag für das Restbudget:** Nutzer fragen z. B. am Abend „Ich habe noch 700 kcal offen – was kann ich kochen?". Die App schlägt eine Mahlzeit vor, die zum offenen Budget passt. Grundlage sind Lebensmittel, die der Nutzer häufig isst, oder Lebensmittel, die er gerade zu Hause hat.

Die Nährwertdaten stammen aus einer externen Lebensmitteldatenbank. Nutzer können sie um eigene Lebensmittel (mit oder ohne Barcode) erweitern, die sie entweder privat oder für alle Nutzer sichtbar anlegen.

## Problemstellung

Bestehende Tracking-Apps (z. B. MyFitnessPal, Yazio) setzen auf manuelle Suche in einer Datenbank. Für regelmäßige Nutzer entstehen dabei zwei wiederkehrende Probleme:

- **Hoher Erfassungsaufwand:** Jede Zutat muss einzeln gesucht, der passende Eintrag gewählt und die Menge eingegeben werden. Bei zusammengesetzten Gerichten (z. B. Bowl, Pfanne, Restaurantessen) dauert das mehrere Minuten pro Mahlzeit. Reine Foto-Erkennung ist zwar schneller, aber ungenau, und gewogene Mengen lassen sich meist nicht einbringen.
- **Planung mit dem Restbudget:** Gegen Ende des Tages ist oft unklar, welche Mahlzeit noch in das verbleibende Kalorienbudget passt. Nutzer probieren dann Kombinationen im Kopf oder in der App durch, was aufwendig ist und oft zu Über- oder Unterschreitung des Ziels führt.

## Zielgruppe

**Primär:** Personen, die bereits Kalorien tracken bzw. Erfahrung damit haben, z. B. Kraftsportler in Diät- oder Aufbauphasen oder gesundheitsbewusste Personen mit einem festen Kalorienziel.

Typische Eigenschaften und Bedürfnisse:
- kennen Kalorien- und Makronährstoffziele und tracken täglich
- wiegen Lebensmittel teilweise ab und erwarten, dass diese Angaben exakt übernommen werden
- wollen schnell erfassen, aber die Kontrolle über die Werte behalten
- essen häufig ähnliche Lebensmittel und planen Mahlzeiten rund um ihr Tagesziel

**Nicht Zielgruppe:** Tracking-Einsteiger, die erst an Kalorienzählen herangeführt werden müssen, sowie Personen, die medizinische Ernährungsberatung benötigen.

## Wichtigste Anwendungsfälle

| # | Anwendungsfall | Ablauf (kurz) | Im MVP |
|---|---|---|---|
| UC-1 | **Mahlzeit per Foto und Text erfassen** | Foto aufnehmen, gewogene Mengen als Text ergänzen, KI-Ergebnis prüfen und korrigieren, speichern | ja (Kern) |
| UC-2 | **Tagesbilanz prüfen** | verbrauchte und offene kcal des Tages ansehen | ja |
| UC-3 | **Lebensmittel manuell oder per Barcode erfassen** | Lebensmittel suchen oder Barcode einer Packung scannen, Menge eingeben, hinzufügen; Ausweg, wenn die KI etwas nicht oder falsch erkennt | ja |
| UC-4 | **Mahlzeit für das Restbudget finden** | Vorschlag aus häufig gegessenen Lebensmitteln anfordern, übernehmen | Ausbaustufe (Should) |
| UC-5 | **Fehlendes Lebensmittel anlegen** | eigenes Lebensmittel mit Nährwerten anlegen, privat oder öffentlich | Ausbaustufe (Should/Could) |

## Projektziel

Bis zum Ende der LV entsteht ein **funktionsfähiger Prototyp** als Flutter-App, der mindestens einen vollständigen Anwendungsfall demonstrierbar abdeckt: Eine Mahlzeit wird per Foto und Text mit KI erfasst, geprüft, gespeichert und in der Tagesbilanz angezeigt (UC-1 bis UC-3). Der KI-Mahlzeitvorschlag (UC-4) ist die erste Ausbaustufe nach dem MVP; die Begründung steht in [docs/mvp.md](docs/mvp.md#entscheidung-mahlzeitvorschlag).

## Rahmenbedingungen und Abhängigkeiten

- **Team:** 3 Personen, Umsetzung innerhalb eines Semesters
- **Plattform:** Mobile App mit Flutter
- **Externe Dienste:**
  - Lebensmitteldatenbank (z. B. Open Food Facts, kostenlos)
  - KI-Modell mit Bildverarbeitung (kostenpflichtig pro Anfrage)
- **Backend:** Wird für Benutzerkonten, öffentlich geteilte Lebensmittel und die sichere Anbindung des KI-Dienstes benötigt. Der API-Schlüssel darf nicht in der App liegen.
- **Abgrenzung:** Die App ist kein Medizinprodukt und gibt keine Ernährungs- oder Gesundheitsberatung. KI-Werte sind Schätzungen und werden als solche gekennzeichnet.

## Setup und Start

Die App läuft lokal mit der **Firebase Emulator Suite**: Login, Datenbank und Cloud Functions laufen auf dem eigenen Rechner. Dafür ist **kein Google-Konto und kein Firebase-Projekt nötig**. Verwendet wird das Demo-Projekt `demo-kalorientracker`, das nur lokal existiert.

### Voraussetzungen

| Werkzeug | Version | Prüfen mit |
|---|---|---|
| Flutter SDK (inkl. Dart) | 3.38 oder neuer (wegen image_picker) | `flutter --version` |
| Google Chrome | aktuell | – |
| Node.js | 22 | `node -v` |
| Java (für die Emulatoren) | 25 oder neuer (verlangt von firebase-tools ab Version 16) | `java -version` |
| Firebase CLI | aktuell | `firebase --version` |
| VS Code mit Erweiterung „Flutter" | – | – |

Firebase CLI installieren: `npm install -g firebase-tools`

### Einmalige Installation

```bash
git clone https://github.com/SebastianStecher/calorietracker.git
cd calorietracker

# Abhängigkeiten der Cloud Functions installieren und bauen
cd functions
npm install
npm run build
cd ..

# Abhängigkeiten der App installieren
cd app
flutter pub get
cd ..
```

### Starten

**1. Terminal – Emulatoren starten** (im Projektordner):

```bash
firebase emulators:start
```

**Windows:** Meldet der Start `functions: Failed to load function definition ... Timeout after 10000`, braucht das erste Laden der Functions länger als die 10 s, die der Emulator wartet. Dann vorher die Wartezeit erhöhen (einmalig dauerhaft mit `setx FUNCTIONS_DISCOVERY_TIMEOUT 60`, danach neues Terminal öffnen) oder nur für das aktuelle PowerShell-Fenster mit `$env:FUNCTIONS_DISCOVERY_TIMEOUT = 60`. In Windows PowerShell 5 funktioniert `&&` nicht; die Befehle dort einzeln ausführen.

Die Emulator-Oberfläche ist danach unter http://localhost:4000 erreichbar. Dort sieht man angelegte Konten (Authentication) und gespeicherte Daten (Firestore).

**2. App starten:** In VS Code unter „Ausführen und Debuggen" die Konfiguration **„App (Chrome, lokale Emulatoren)"** wählen und starten. Alternativ im Terminal:

```bash
cd app
flutter run -d chrome --web-port 5500
```

**Nach einem `git pull`:** Wenn sich etwas in `functions/` geändert hat, dort `npm install` und `npm run build` ausführen und die Emulatoren neu starten. Wenn sich `app/pubspec.yaml` geändert hat, in `app/` `flutter pub get` ausführen.

**Auf einem Android-Emulator** statt in Chrome: Der Android-Emulator erreicht den eigenen Rechner unter `10.0.2.2`:

```bash
flutter run -d emulator-5554 --dart-define=EMULATOR_HOST=10.0.2.2
```

### Ausprobieren (Kernanwendungsfall)

1. **Registrieren** (beliebige E-Mail, Passwort mit mindestens 8 Zeichen) und ein **Tagesziel** eingeben, z. B. 2000.
2. **Mahlzeit erfassen → Foto analysieren:** ein beliebiges Foto aus der Galerie wählen und als Zusatzangabe z. B. `150 g Reis gewogen, 1 EL Olivenöl` eingeben → **Analysieren**.
3. Im **Prüfdialog** Mengen ändern, Positionen löschen oder über ⇄ durch ein Lebensmittel aus der Datenbank ersetzen → **Speichern**.
4. Die **Tagesbilanz** zeigt gegessene und offene kcal.
5. Weitere Wege: **Lebensmittel suchen** (Open Food Facts, z. B. „haferflocken“) und **Barcode scannen** (Kamera oder Barcode eintippen, z. B. `3017620422003`).
6. **Einstellungen** (Zahnrad) → **Konto löschen** mit Passwort-Bestätigung.

Lokal läuft die KI im **Demo-Modus**: Das Foto wird nicht wirklich erkannt, Grammangaben aus dem Text werden aber ausgewertet. Die App weist im Prüfdialog darauf hin. Details: [docs/implementation.md, 3.2](docs/implementation.md#32-demo-modus-der-ki).

### Tests

```bash
cd functions
npm test                     # Unit-Tests der Cloud Functions (vitest)
npm run test:coverage        # dasselbe mit Testabdeckung (Bericht in functions/coverage/)
npm run test:integration     # Integrationstests: startet die Emulatoren, testet, beendet sie
node test/mutation-check.mjs # Mutationstest: prüft, ob die Tests eingebaute Fehler finden (ca. 5 min)

cd app
flutter test                 # Unit- und Widget-Tests der App
flutter test --coverage      # mit Testabdeckung (app/coverage/lcov.info)
```

Für `npm run test:integration` dürfen keine Emulatoren laufen (Ports belegt). Teststrategie, Ergebnisse und Qualitätsmetriken: [docs/testing.md](docs/testing.md).

### Konfiguration

Im Code stehen keine Zugangsdaten. Alle Werte werden beim Start über `--dart-define` übergeben; ohne Angabe gelten die Standardwerte für den lokalen Betrieb.

| Variable | Standard | Bedeutung |
|---|---|---|
| `USE_EMULATORS` | `true` | mit lokalen Emulatoren verbinden |
| `EMULATOR_HOST` | `localhost` | Rechner, auf dem die Emulatoren laufen |
| `FIREBASE_PROJECT_ID` | `demo-kalorientracker` | Firebase-Projekt |
| `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID` | Demo-Werte | nur für ein echtes Firebase-Projekt nötig |
| `FOOD_DATABASE_URL` | `https://world.openfoodfacts.org` | Adresse der Lebensmitteldatenbank (für Tests austauschbar) |

Die Cloud Functions lesen ihre Konfiguration aus `functions/.env` (Vorlage: [`functions/.env.example`](functions/.env.example)). Diese Datei wird nicht committet. Ohne `.env` läuft im Emulator der Demo-Modus.

| Variable | Standard | Bedeutung |
|---|---|---|
| `AI_MODE` | `demo` (im Emulator) | `demo` = Beispielwerte, `vertex` = Gemini über Vertex AI (nur mit echtem Projekt) |
| `AI_LOCATION` | `europe-west3` | Region der KI-Verarbeitung (NFR-01) |
| `AI_MODEL` | `gemini-2.5-flash` | Gemini-Modell |

### Projektstruktur

```
app/                  Flutter-App (Android und Web)
  lib/config/         Konfiguration (--dart-define)
  lib/domain/         reine Logik (Validierung, Tag, Bildprüfung)
  lib/models/         Datenmodelle
  lib/repositories/   Firestore-Zugriffe
  lib/services/       Auth, Open Food Facts, Cloud Functions
  lib/screens/        Bildschirme
  lib/widgets/        AuthGate und kleine Bausteine
  test/               Unit-Tests
functions/            Cloud Functions (TypeScript): analyzeMeal, deleteAccount
  src/meal/           KI-Analyse: Prüfung, Prompt, Tageslimit, Vertex AI
  src/account/        Konto löschen
firestore.rules       Zugriffsregeln der Datenbank
firebase.json         Firebase- und Emulator-Konfiguration
docs/                 Dokumentation aller Phasen
```

Aufbau, Vorgehen und Abweichungen von der Architektur: [docs/implementation.md](docs/implementation.md).

## Dokumentation

| Dokument | Inhalt |
|---|---|
| [docs/requirements.md](docs/requirements.md) | User Stories, funktionale und nichtfunktionale Anforderungen, Priorisierung, Akzeptanzkriterien |
| [docs/mvp.md](docs/mvp.md) | MVP-Scope, enthaltene und ausgeschlossene Funktionen |
| [docs/architecture.md](docs/architecture.md) | Architekturvarianten, gewählte Architektur (C4-Diagramme), Technologien, Datenmodell, API-Design, kritische Prüfung |
| [docs/hosting.md](docs/hosting.md) | Vergleich von vier Hosting-Lösungen mit Kosten und Empfehlung |
| [docs/adr/](docs/adr/) | Architecture Decision Records (Plattform, KI-Anbindung, Lebensmitteldatenbank) |
| [docs/implementation.md](docs/implementation.md) | Prototyp: Umfang, Code-Aufbau, Vorgehen in Paketen, iterative Entwicklung von `analyzeMeal`, Abweichungen von der Architektur |
| [docs/testing.md](docs/testing.md) | Teststrategie, Unit-, Widget- und Integrationstests, Ergebnisse, Testabdeckung und Mutationstest, gefundene Fehler, AI-Code-Review |
| [docs/evaluation.md](docs/evaluation.md) | Bewertung von Projektergebnis und AI-Einsatz über alle Phasen: MVP-Umfang, AI-Werkzeuge, vier analysierte AI-Interaktionen, Produktivität, Qualität, Risiken, Lessons Learned (Phase 5) |
| [docs/demo.md](docs/demo.md) | Drehbuch der Live-Demo mit Vorbereitung, Ablauf und Plan B |
| [docs/diagrams/](docs/diagrams/) | Architektur- und Ablaufdiagramme als Mermaid-Quellen und SVG |
| [docs/ai-usage.md](docs/ai-usage.md) | Einsatz von KI in Requirements Engineering (Phase 1), Architektur (Phase 2), Implementierung (Phase 3) und Test (Phase 4), Prompts, Ergebnisse, kritische Bewertung |
| [docs/ai-log/](docs/ai-log/) | Vollständige Prompts und unveränderte AI-Ausgaben mit Bewertung durch das Team |
