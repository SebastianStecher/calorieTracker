# Softwarearchitektur

Dieses Dokument beschreibt, **wie** der KI-Kalorientracker technisch aufgebaut wird. Grundlage sind die Anforderungen aus Phase 1 ([requirements.md](requirements.md)) und der MVP-Umfang ([mvp.md](mvp.md)). Die Anforderungen wurden dabei **nicht verändert**.

**Stand:** Phase 2 · **Hosting:** siehe [hosting.md](hosting.md) · **Entscheidungen:** siehe [adr/](adr/) · **AI-Einsatz:** siehe [ai-log/03](ai-log/03-architekturvorschlaege.md) und [ai-log/04](ai-log/04-architektur-pruefen.md)

Damit nachvollziehbar bleibt, woher eine Aussage stammt, sind Festlegungen so markiert:

| Markierung | Bedeutung |
|---|---|
| **[Phase 1]** | stand schon vor Phase 2 fest (README, requirements.md, mvp.md) |
| **[Team]** | in Phase 2 vom Team entschieden |
| **[Annahme]** | sinnvolle Festlegung ohne ausdrückliche Teamentscheidung, kann ohne Auswirkung auf die übrige Architektur geändert werden |

## Inhalt

1. [Architekturtreiber](#1-architekturtreiber)
2. [Architekturvarianten und Entscheidung](#2-architekturvarianten-und-entscheidung)
3. [Gewählte Architektur](#3-gewählte-architektur)
4. [Technologieauswahl](#4-technologieauswahl)
5. [Datenmodell](#5-datenmodell)
6. [Schnittstellen (API-Design)](#6-schnittstellen-api-design)
7. [Sicherheit und Datenschutz](#7-sicherheit-und-datenschutz)
8. [Kritische Prüfung der Architektur](#8-kritische-prüfung-der-architektur)
9. [Offene Punkte](#9-offene-punkte)

## 1. Architekturtreiber

Architekturtreiber sind die Anforderungen, die den technischen Aufbau am stärksten bestimmen. Funktionen wie „Tagesziel speichern" lassen sich mit jeder Architektur umsetzen. Die folgenden Punkte dagegen schließen bestimmte Lösungen aus:

| Treiber | Quelle | Konsequenz für die Architektur |
|---|---|---|
| API-Schlüssel des KI-Dienstes darf nicht in die App | NFR-02 [Phase 1] | Es braucht eine serverseitige Komponente, die den KI-Dienst aufruft. |
| Endpunkte nur mit Anmeldung, sonst HTTP 401 | NFR-02, US-01 [Phase 1] | Jeder Serveraufruf muss ein Login-Token prüfen. |
| Fotos nicht speichern, Ernährungsdaten nur in der EU, kein Training mit API-Daten | NFR-01 [Phase 1] | Datenbank und Server in einer EU-Region; Foto wird nur durchgereicht; KI-Anbieter mit Zusage „kein Training". |
| KI-Verarbeitung ebenfalls in der EU, wenn ohne Mehraufwand möglich | Auslegung von NFR-01 [Team] | KI-Modell wird in einer EU-Region aufgerufen. |
| Max. 30 KI-Anfragen pro Nutzer und Tag, Bild ≤ 1024 px | NFR-03 [Phase 1] | Server zählt Anfragen; App verkleinert das Bild vor dem Upload. |
| KI-Antwort in festem JSON-Schema, sonst „nichts erkannt" | FR-04 [Phase 1] | Server prüft die Antwort, bevor sie an die App geht. |
| Analyse in 9 von 10 Fällen < 15 s, Abbruch nach 30 s | NFR-04 [Phase 1] | Kein Hosting, das nach Inaktivität „einschläft" und dann lange zum Starten braucht. |
| Keine laufenden Kosten | Teamvorgabe [Team] | Nur Dienste mit dauerhaftem Gratis-Kontingent. |
| 3 Personen, 1 Semester, Firebase-Erfahrung im Team | README [Phase 1], [Team] | Möglichst wenig selbst gebauter Server-Code; vorhandenes Wissen nutzen. |

## 2. Architekturvarianten und Entscheidung

Untersucht wurden zwei Varianten. Eine dritte (Supabase) wurde kurz geprüft und ist in [ADR-001](adr/ADR-001-firebase-als-backend-plattform.md) als Alternative dokumentiert.

### Variante A: Firebase („Backend as a Service" mit Cloud Functions)

Ein **Backend as a Service (BaaS)** ist ein fertiger Cloud-Dienst, der typische Backend-Aufgaben wie Login und Datenbank bereitstellt. Man schreibt dafür keinen eigenen Server, sondern konfiguriert den Dienst.

- **Firebase Authentication** übernimmt Registrierung und Login.
- **Cloud Firestore** speichert Profil und Einträge. Die App liest und schreibt direkt. **Security Rules** (vom Team geschriebene Zugriffsregeln, die Firebase serverseitig prüft) stellen sicher, dass jede Person nur ihre eigenen Daten sieht.
- **Cloud Functions** sind kleine, serverseitige Funktionen, die nur bei Aufruf laufen („serverless"). Es gibt genau zwei: `analyzeMeal` (KI-Analyse) und `deleteAccount` (Konto löschen). Nur hier liegt Logik, die die App nicht selbst ausführen darf.

### Variante B: Eigenes REST-Backend mit PostgreSQL

- Ein selbst programmierter Server (z. B. Python/FastAPI oder Node.js/Express) bietet **REST-Endpunkte** an, also Adressen wie `POST /meals/analyze`, die die App per HTTP aufruft.
- Daten liegen in **PostgreSQL**, einer relationalen Datenbank (Tabellen mit Beziehungen, Abfragen in SQL).
- Login (Passwort-Hashing, Tokens), alle Endpunkte, Datenbankzugriff und Deployment werden selbst gebaut und betrieben.

### Vergleich

| Kriterium | A: Firebase | B: Eigenes REST-Backend |
|---|---|---|
| **Aufbau** | App + 3 verwaltete Dienste + 2 kleine Funktionen | App + eigener Server (API, Logik, Datenzugriff) + Datenbank |
| **Entwicklungsaufwand** | gering: Login und Datenbank-API sind fertig; Team kennt Firebase | hoch: Login, Token-Prüfung, ca. 8 Endpunkte, Datenbankschema, Deployment |
| **Wartbarkeit** | wenig eigener Code. Risiko: Fehler in den Security Rules, deshalb mit dem Firebase-Emulator testen | volle Kontrolle und klare Schichten, aber mehr Code, Abhängigkeiten und Sicherheitsupdates |
| **Kosten** | 0 € im Gratis-Kontingent; Blaze-Tarif (Zahlungsmittel hinterlegt) nötig für Cloud Functions | Gratis-Hosting schläft nach Inaktivität ein (Start ca. 1 min, verletzt NFR-04); ein dauerhaft laufender Server kostet einige € pro Monat (siehe [hosting.md](hosting.md)) |
| **Erweiterbarkeit** | neue Logik = neue Function. NoSQL macht Auswertungen über viele Einträge (US-14 „häufig gegessen") etwas umständlicher | sehr gut; SQL-Auswertungen einfach |
| **Datenschutz/EU** | Firestore, Functions und KI in Frankfurt. Login-Daten von Firebase Auth nicht in einer EU-Region wählbar (siehe Abschnitt 7) | alles frei wählbar |
| **Anbieterabhängigkeit** | hoch (Google) | gering |

### Entscheidung [Team]

**Variante A (Firebase).** Für drei Personen in einem Semester ist sie der kürzeste Weg zu einem MVP, das alle nichtfunktionalen Anforderungen erfüllt: Der Login, der sicherheitskritischste Teil, muss nicht selbst gebaut werden, alle Ernährungsdaten bleiben in Frankfurt, und das Team kann vorhandene Firebase-Erfahrung nutzen. Die Nachteile (Anbieterabhängigkeit, NoSQL-Auswertungen, hinterlegtes Zahlungsmittel) werden bewusst in Kauf genommen. Details und Begründung: [ADR-001](adr/ADR-001-firebase-als-backend-plattform.md).

## 3. Gewählte Architektur

### 3.1 Systemkontext (C4-Ebene 1)

Das **C4-Modell** beschreibt Software auf mehreren Zoomstufen. Ebene 1 zeigt das System als Ganzes mit seinen Nutzer:innen und den externen Systemen, mit denen es spricht.

```mermaid
flowchart TB
    user(["<b>Nutzer:in</b><br/>[Person]<br/>trackt bereits Kalorien,<br/>will schnell und genau erfassen"])

    system["<b>KI-Kalorientracker</b><br/>[Softwaresystem]<br/>Mahlzeiten per Foto + Text, Suche<br/>und Barcode erfassen, Tagesbilanz"]

    gemini["<b>Google Gemini über Vertex AI</b><br/>[Externes System, Region Frankfurt]<br/>erkennt Lebensmittel, schätzt<br/>Mengen und Nährwerte"]
    off["<b>Open Food Facts</b><br/>[Externes System]<br/>offene Lebensmitteldatenbank:<br/>Suche und Barcode"]

    user -- "fotografiert Mahlzeiten, prüft<br/>und speichert Einträge" --> system
    system -- "Foto + Freitext zur Analyse<br/>(HTTPS, nichts gespeichert)" --> gemini
    system -- "Produktsuche und<br/>Barcode-Abfrage (HTTPS)" --> off

    classDef person fill:#08427b,color:#fff,stroke:#052e56
    classDef sys fill:#1168bd,color:#fff,stroke:#0b4884
    classDef ext fill:#999999,color:#fff,stroke:#6b6b6b
    class user person
    class system sys
    class gemini,off ext
```

### 3.2 Container (C4-Ebene 2)

Ein **Container** ist im C4-Modell eine eigenständig lauffähige Einheit (App, Server-Funktion, Datenbank), nicht zu verwechseln mit Docker-Containern.

```mermaid
flowchart TB
    user(["<b>Nutzer:in</b><br/>[Person]"])

    subgraph sys ["KI-Kalorientracker (Firebase-Dienste im Blaze-Tarif)"]
        app["<b>Mobile App</b><br/>[Container: Flutter, Android]<br/>UI, Prüfdialog, Bildverkleinerung,<br/>Barcode-Scan, Tagesbilanz"]
        auth["<b>Firebase Authentication</b><br/>[Container: verwalteter Dienst]<br/>Registrierung, Login,<br/>ID-Token"]
        fn["<b>Cloud Functions</b><br/>[Container: TypeScript, europe-west3]<br/>analyzeMeal, deleteAccount<br/>hält KI-Zugang, Tageslimit"]
        db[("<b>Cloud Firestore</b><br/>[Container: NoSQL-DB, europe-west3]<br/>Profil, Einträge,<br/>Nutzungszähler")]
    end

    gemini["<b>Gemini über Vertex AI</b><br/>[Extern, europe-west3]"]
    off["<b>Open Food Facts API</b><br/>[Extern]"]

    user -- "bedient" --> app
    app -- "Login / Registrierung<br/>(Firebase SDK, HTTPS)" --> auth
    app -- "Ziel und Einträge lesen/schreiben<br/>(Firestore SDK, HTTPS,<br/>Security Rules)" --> db
    app -- "Foto + Text analysieren,<br/>Konto löschen<br/>(Callable Function, HTTPS + ID-Token)" --> fn
    app -- "Suche, Barcode<br/>(REST, HTTPS)" --> off
    fn -- "prüft ID-Token" --> auth
    fn -- "Zähler, Kontodaten löschen<br/>(Admin SDK)" --> db
    fn -- "Prompt + Bild,<br/>JSON-Antwort (HTTPS)" --> gemini

    classDef person fill:#08427b,color:#fff,stroke:#052e56
    classDef cont fill:#438dd5,color:#fff,stroke:#2e6295
    classDef ext fill:#999999,color:#fff,stroke:#6b6b6b
    class user person
    class app,auth,fn,db cont
    class gemini,off ext
    style sys fill:none,stroke:#1168bd,stroke-width:2px,stroke-dasharray: 6 4
```

Die Diagramme liegen auch als bearbeitbare Mermaid-Dateien und als SVG-Bilder für Präsentationen in [diagrams/](diagrams/).

| Container | Aufgabe | Wer entwickelt |
|---|---|---|
| **Mobile App** (Flutter) | gesamte Oberfläche, Bildverkleinerung, Barcode-Scan, Abfragen an Open Food Facts, Berechnung von Positionswerten und Tagesbilanz, Schreiben der Einträge | Team, Hauptaufwand |
| **Firebase Authentication** | Konten, Passwörter, Login-Token (ID-Token) | Konfiguration |
| **Cloud Firestore** | Profil (Tagesziel), Einträge, KI-Nutzungszähler | Datenmodell + Security Rules |
| **Cloud Functions** | `analyzeMeal`: Login prüfen, Tageslimit, KI aufrufen, Antwort prüfen. `deleteAccount`: alle Daten und das Konto löschen | Team, ca. 2 kleine Dateien |
| **Gemini über Vertex AI** (extern) | Lebensmittelerkennung aus Foto + Text | – |
| **Open Food Facts** (extern) | Produktsuche und Barcode-Abfrage | – |

### 3.3 Ablauf des Kernanwendungsfalls

Das folgende **Sequenzdiagramm** zeigt das Demo-Szenario aus [mvp.md](mvp.md): Mahlzeit per Foto + Text erfassen, prüfen, speichern.

```mermaid
sequenceDiagram
    autonumber
    actor U as Nutzer:in
    participant A as Mobile App
    participant F as Cloud Function analyzeMeal
    participant D as Firestore
    participant G as Gemini (Vertex AI)

    U->>A: Foto aufnehmen + Text "150 g Reis gewogen"
    A->>A: Bild auf max. 1024 px verkleinern (NFR-03)
    A->>F: analyzeMeal(Bild, Text) + ID-Token
    F->>F: Token prüfen, sonst Fehler "unauthenticated" (401)
    F->>D: Tageszähler lesen und erhöhen (Transaktion)
    alt Limit von 30 erreicht
        F-->>A: Fehler "resource-exhausted"
        A-->>U: "Tageslimit erreicht ..."
    else Limit ok
        F->>G: Prompt + Bild + Text, Antwortschema JSON
        G-->>F: Positionen (Name, g, Nährwerte/100 g)
        F->>F: Antwort gegen Schema prüfen (FR-04),<br/>Bild verwerfen (NFR-01)
        F-->>A: Positionen als KI-Schätzung
        A-->>U: Prüfdialog (US-06)
        U->>A: Mengen korrigieren, Sauce per Suche ergänzen
        U->>A: "Speichern"
        A->>D: Eintrag schreiben (Security Rules prüfen Eigentümer und Struktur)
        D-->>A: Echtzeit-Update der Tagesbilanz (US-12)
    end
```

Wichtig für das Verständnis: Der Prüfdialog (US-06) läuft **vollständig in der App**. Mengenänderungen, gelöschte und ergänzte Positionen werden lokal neu berechnet (FR-06). Erst beim Tippen auf „Speichern" wird geschrieben. Bricht die Person ab, gibt es nichts zu löschen.

### 3.4 Aufbau der App (grob)

Die App wird in drei Schichten gegliedert, damit Oberfläche und Datenzugriff getrennt getestet werden können:

| Schicht | Inhalt | Beispiele |
|---|---|---|
| **Oberfläche (Screens)** | Darstellung, Eingaben | Login, Tagesübersicht, Kamera, Prüfdialog, Suche, Einstellungen |
| **Zustand / Logik** | Was angezeigt wird, Berechnungen | Summen im Prüfdialog, offenes Budget |
| **Services** | Zugriff auf externe Dienste, jeweils über eine eigene Klasse | `AuthService`, `EntryRepository` (Firestore), `MealAnalysisService` (Cloud Function), `FoodDatabaseService` (Open Food Facts) |

Welche Bibliothek für die Zustandsverwaltung genutzt wird (z. B. Provider oder Riverpod), entscheidet das Team zu Beginn der Umsetzung **[offen]**. Für die Architektur ist nur wichtig, dass die Services austauschbar sind. So kann etwa `FoodDatabaseService` in Tests durch eine Attrappe ersetzt werden, ohne Open Food Facts aufzurufen.

## 4. Technologieauswahl

| Bereich | Gewählt | Sinnvolle Alternativen | Begründung |
|---|---|---|---|
| Mobile App | **Flutter**, Android ab 10 | – | [Phase 1], NFR-07 |
| Login | **Firebase Authentication** (E-Mail + Passwort) | eigener Login (Variante B), Supabase Auth | fertig, sicher, kostenlos, Team kennt es; unterstützt erneute Anmeldung vor sensiblen Aktionen (US-22 AK1) [Team] |
| Datenbank | **Cloud Firestore**, Region `europe-west3` (Frankfurt) | PostgreSQL (Variante B), Supabase | Gratis-Kontingent reicht klar; Echtzeit-Updates für die Tagesbilanz (US-12 AK3) ohne Zusatzaufwand; EU-Region wählbar [Team] |
| Serverlogik | **Cloud Functions for Firebase** (2. Generation), **TypeScript**, Region `europe-west3` | Python-Functions; eigener Server | kleinster mögliche Server-Anteil; TypeScript hat in Firebase die umfangreichste Doku und ist syntaktisch nah an Dart [Annahme, Python wäre gleichwertig] |
| KI-Dienst | **Google Gemini über Vertex AI**, Region `europe-west3`; aktuelles Gemini-Flash-Modell mit Bildeingabe | Gemini Developer API, Mistral, OpenAI | Verarbeitung in der EU, kein Training mit API-Daten, strukturierte JSON-Ausgabe, im selben Google-Projekt abgerechnet. Details: [ADR-002](adr/ADR-002-ki-anbindung-gemini-vertex-eu.md) [Team] |
| Lebensmitteldatenbank | **Open Food Facts API**, direkt aus der App | über eigenes Backend; kommerzielle APIs | [Phase 1]; kostenlos, ohne Schlüssel; direkter Aufruf vermeidet Backend-Code. Details: [ADR-003](adr/ADR-003-open-food-facts-direkt-aus-der-app.md) [Team] |
| Barcode-Scan | Flutter-Paket für Kamera-Barcode-Erkennung (z. B. `mobile_scanner`) | – | erkennt EAN-13/EAN-8 lokal auf dem Gerät (US-09) [Annahme] |
| Bildaufnahme und Verkleinerung | Flutter-Paket `image_picker` mit maximaler Breite/Höhe 1024 px | eigenes Verkleinern nach Aufnahme | erfüllt NFR-03 direkt bei der Aufnahme [Annahme] |
| Test der Security Rules und Functions | **Firebase Local Emulator Suite** | Tests gegen echtes Projekt | lokal und kostenlos, keine echten Daten [Annahme] |
| Hosting | **Google Cloud über Firebase, Blaze-Tarif**, alles in `europe-west3` | Supabase, Render, Hetzner | siehe [hosting.md](hosting.md) [Team] |

## 5. Datenmodell

### 5.1 Überblick

Firestore ist eine **dokumentenorientierte NoSQL-Datenbank**: Daten liegen als Dokumente (ähnlich JSON-Objekten) in Sammlungen (*collections*), nicht in Tabellen. Beziehungen werden durch die Ablage-Struktur (Unterkollektionen) oder durch Einbetten ausgedrückt. Das logische Modell sieht so aus:

```mermaid
erDiagram
    USER ||--|| PROFILE : "hat"
    USER ||--o{ ENTRY : "erfasst"
    ENTRY ||--|{ POSITION : "besteht aus (eingebettet)"
    USER ||--o{ AI_USAGE : "Zähler je Tag"
    POSITION }o..o| FOOD_OFF : "verweist optional auf"

    USER {
        string uid PK "aus Firebase Auth"
        string email "nur in Firebase Auth"
    }
    PROFILE {
        int dailyGoalKcal "800-6000 (US-02)"
        timestamp createdAt
        timestamp updatedAt
    }
    ENTRY {
        string entryId PK
        string date "JJJJ-MM-TT, Tag lt. Gerät"
        timestamp createdAt "Uhrzeit"
        int totalKcal "Summe, beim Speichern berechnet"
    }
    POSITION {
        string name
        int grams "> 0"
        number kcalPer100g
        number proteinPer100g
        number carbsPer100g
        number fatPer100g
        string source "ai oder database"
        bool fromUserText "Menge aus Freitext (US-04)"
        string foodId "OFF-Barcode, nur bei source=database"
    }
    AI_USAGE {
        string date PK "JJJJ-MM-TT, Zeitzone Europe/Vienna"
        int count "max. 30 (NFR-03)"
    }
    FOOD_OFF {
        string code PK "EAN, extern bei Open Food Facts"
    }
```

### 5.2 Ablage in Firestore

```
users/{uid}                         → Profil (Tagesziel)
users/{uid}/entries/{entryId}       → ein Eintrag mit eingebetteten Positionen
users/{uid}/aiUsage/{JJJJ-MM-TT}    → KI-Anfragen dieses Tages (nur Cloud Function schreibt)
```

Alle Daten einer Person liegen unter `users/{uid}`. Das macht die Security Rules einfach („nur der Eigentümer") und das Löschen vollständig (US-22): Ein rekursives Löschen von `users/{uid}` entfernt alles.

**Beispiel eines Eintrags** (`users/abc123/entries/e1`):

```json
{
  "date": "2026-11-22",
  "createdAt": "2026-11-22T12:41:07+01:00",
  "totalKcal": 712,
  "positions": [
    { "name": "Reis, gekocht", "grams": 150, "kcalPer100g": 130, "proteinPer100g": 2.7,
      "carbsPer100g": 28.2, "fatPer100g": 0.3, "source": "ai", "fromUserText": true },
    { "name": "Hähnchenbrust, gebraten", "grams": 100, "kcalPer100g": 165, "proteinPer100g": 31,
      "carbsPer100g": 0, "fatPer100g": 3.6, "source": "ai", "fromUserText": false },
    { "name": "Olivenöl", "grams": 10, "kcalPer100g": 884, "proteinPer100g": 0,
      "carbsPer100g": 0, "fatPer100g": 100, "source": "ai", "fromUserText": false },
    { "name": "Sweet-Chili-Sauce", "grams": 30, "kcalPer100g": 210, "proteinPer100g": 0.4,
      "carbsPer100g": 51, "fatPer100g": 0.2, "source": "database", "fromUserText": false,
      "foodId": "4006040005019" }
  ]
}
```

### 5.3 Was gespeichert wird und wofür

| Daten | Wo | Wofür (Anforderung) |
|---|---|---|
| E-Mail, Passwort (gehasht) | Firebase Auth | Login (US-01) |
| Tagesziel in kcal | `users/{uid}` | offenes Budget (US-02, US-12) |
| Datum + Uhrzeit eines Eintrags | Eintrag | Zuordnung zum Tag laut Begriff „Tag" (requirements.md); Anzeige der Uhrzeit (US-12 AK2) |
| Positionen mit Menge und **Nährwerten pro 100 g** | im Eintrag eingebettet | Neuberechnung bei Mengenänderung (FR-06); Tagesbilanz |
| Herkunft je Position (`ai`/`database`) und `fromUserText` | Position | Kennzeichnung „KI-Schätzung" bzw. „vom Nutzer angegeben" (US-03 AK2, US-04 AK4); FR-08 |
| `foodId` (Barcode von Open Food Facts) | Position, nur bei Datenbank-Lebensmitteln | Grundlage für „häufig gegessene Lebensmittel" in der späteren Ausbaustufe (US-14, Begriff „Datenbank-Lebensmittel") |
| `totalKcal` | Eintrag | Tagesbilanz ohne Neuberechnung aller Positionen |
| Zähler KI-Anfragen pro Tag | `aiUsage` | Tageslimit 30 (NFR-03) |

**Bewusst nicht gespeichert:** Fotos (NFR-01), der Freitext zum Foto (wird für nichts mehr gebraucht, Datensparsamkeit), Kopien der Open-Food-Facts-Produktdaten außerhalb der Einträge.

### 5.4 Begründung der wichtigsten Modellentscheidungen

- **Positionen eingebettet statt eigene Sammlung:** Ein Eintrag wird immer mit allen Positionen gelesen und hat nur wenige davon. Einbetten heißt: ein Lesezugriff pro Eintrag statt vieler. Das schont das Gratis-Kontingent.
- **Nährwerte werden kopiert, nicht nur verlinkt:** Ändert Open Food Facts später einen Produkteintrag, bleibt die Bilanz vergangener Tage unverändert. Außerdem haben KI-Positionen gar keinen Datenbankeintrag, auf den man verlinken könnte.
- **Datum als Text `JJJJ-MM-TT`:** Laut Begriff „Tag" gilt die Zeitzone des Geräts. Die App berechnet das Datum beim Speichern selbst. Die Tagesübersicht ist dann eine einfache Abfrage `date == heute`.
- **Erweiterbar ohne Umbau:** Für spätere Stories kommen nur Felder bzw. Sammlungen dazu: Makroziele als Felder im Profil (US-20), eigene Lebensmittel als `users/{uid}/customFoods` (US-10). Bestehende Daten müssen nicht migriert werden.

## 6. Schnittstellen (API-Design)

### 6.1 Überblick

Bei Variante A spricht die App nicht mit *einem* REST-Server, sondern mit vier Gegenstellen. Die folgende Tabelle ordnet jede MVP-Funktion ihrer Schnittstelle zu. Funktionen außerhalb des MVP haben bewusst **keine** Schnittstelle (siehe 6.6).

| Funktion (Story) | Schnittstelle | Art |
|---|---|---|
| Registrieren, Login, Logout (US-01) | Firebase Auth SDK | fertiger Dienst |
| Kalorienziel speichern (US-02) | Firestore: `users/{uid}` schreiben | Datenbankzugriff, durch Rules geschützt |
| Mahlzeit per Foto + Text analysieren (US-03, US-04) | Cloud Function `analyzeMeal` | eigener Endpunkt |
| Lebensmittel suchen (US-08) | Open Food Facts: Suche | externe REST-API |
| Barcode abfragen (US-09) | Open Food Facts: Produkt | externe REST-API |
| Mahlzeit speichern (US-06) | Firestore: `users/{uid}/entries` anlegen | Datenbankzugriff |
| Tagesübersicht abrufen (US-12) | Firestore: Abfrage `entries` mit `date == heute` + Profil | Datenbankzugriff (Echtzeit) |
| Konto löschen (US-22) | Cloud Function `deleteAccount` | eigener Endpunkt |

Eine **Callable Function** ist eine Cloud Function, die die App über das Firebase SDK aufruft. Technisch ist das ein HTTPS-POST-Request. Das SDK hängt das Login-Token (ID-Token) automatisch an, und Firebase prüft es, bevor der Code läuft. Fehler werden als festgelegte Codes zurückgegeben, z. B. `unauthenticated` (entspricht HTTP 401).

### 6.2 `analyzeMeal` – Mahlzeit analysieren (eigener Endpunkt)

| | |
|---|---|
| **Methode / Adresse** | `POST https://europe-west3-<projekt>.cloudfunctions.net/analyzeMeal` (Callable) |
| **Zweck** | Foto + optionaler Freitext → Positionen als KI-Schätzung (FR-03, FR-04, FR-05) |
| **Anmeldung** | erforderlich (ID-Token) |
| **Zeitlimit** | App bricht nach 30 s ab (US-03 AK3); Function-Timeout 60 s, KI-Aufruf intern max. 25 s |

**Anfrage**

```json
{
  "data": {
    "imageBase64": "/9j/4AAQSkZJRgABAQ...",
    "mimeType": "image/jpeg",
    "text": "150 g Reis gewogen, + 1 EL Olivenöl"
  }
}
```

- `imageBase64`: JPEG, bereits auf max. 1024 px verkleinert (NFR-03). Das Bild wird direkt mitgeschickt und nirgends abgelegt (NFR-01).
- `text`: optional, max. 500 Zeichen (US-04 AK1).

**Antwort (Erfolg)**

```json
{
  "result": {
    "positions": [
      { "name": "Reis, gekocht", "grams": 150, "kcalPer100g": 130, "proteinPer100g": 2.7,
        "carbsPer100g": 28.2, "fatPer100g": 0.3, "fromUserText": true },
      { "name": "Olivenöl", "grams": 10, "kcalPer100g": 884, "proteinPer100g": 0,
        "carbsPer100g": 0, "fatPer100g": 100, "fromUserText": false }
    ],
    "remainingToday": 27
  }
}
```

**Fehler** (die App zeigt die Meldungen aus US-03 AK3)

| Code | Fall | Meldung in der App |
|---|---|---|
| `unauthenticated` (HTTP 401) | kein oder ungültiges Token | Weiterleitung zum Login |
| `invalid-argument` (400) | Bild fehlt, zu groß, Text > 500 Zeichen | interne Prüfung, sollte durch die App nie auftreten |
| `resource-exhausted` (429) | 30 Anfragen heute erreicht (NFR-03) | „Tageslimit erreicht, morgen wieder verfügbar" |
| `not-found` (404) mit Grund `NO_FOOD_DETECTED` | KI erkennt nichts **oder** Antwort passt nicht zum Schema (FR-04) | „Keine Lebensmittel erkannt" + manuelle Suche |
| `unavailable` (503) / `deadline-exceeded` (504) | KI-Dienst nicht erreichbar oder zu langsam | „Analyse derzeit nicht möglich" + manuelle Suche |

**Ablauf in der Function:** Token prüfen → Eingaben prüfen → Zähler `aiUsage/{heute}` in einer Transaktion erhöhen, bei 30 abbrechen → Gemini mit festem Prompt und **Antwortschema** aufrufen. Ein Antwortschema ist eine Vorgabe, die das Modell zwingt, JSON in genau dieser Struktur zu liefern. Danach wird die Antwort zusätzlich im Code gegen das Schema geprüft → Ergebnis zurückgeben. Das Bild existiert nur im Arbeitsspeicher der Function.

**Regeln für das Tageslimit (NFR-03):**
- „Heute" berechnet die Function fest in der Zeitzone `Europe/Vienna`, nicht in der Serverzeit (UTC). Sonst würde eine Analyse um 00:30 Uhr noch dem Vortag zugerechnet.
- Gezählt werden **Versuche**, nicht nur erfolgreiche Analysen, weil auch fehlgeschlagene KI-Aufrufe Kosten verursachen können. Ausnahme: Ist der KI-Dienst gar nicht erreichbar (`unavailable`), wird der Zähler wieder um 1 verringert.

Der Prompt an Gemini legt fest, dass Grammangaben aus dem Freitext exakt übernommen werden (FR-05). Ob das zuverlässig klappt, wird mit der Testserie aus FR-05 gemessen (5 Testfälle × 10 Durchläufe).

### 6.3 `deleteAccount` – Konto löschen (eigener Endpunkt)

| | |
|---|---|
| **Methode / Adresse** | `POST https://europe-west3-<projekt>.cloudfunctions.net/deleteAccount` (Callable) |
| **Zweck** | alle Daten und das Konto endgültig löschen (US-22, FR-13) |
| **Anmeldung** | erforderlich; zusätzlich muss die Anmeldung **weniger als 5 Minuten** zurückliegen |
| **Anfrage / Antwort** | `{ "data": {} }` → `{ "result": { "deleted": true } }` |

**Ablauf:** In der App gibt die Person ihr Passwort erneut ein. Das SDK meldet sie damit frisch an (US-22 AK1). Die Function prüft den Anmeldezeitpunkt im Token. Dann löscht sie zuerst rekursiv `users/{uid}` in Firestore und danach das Konto in Firebase Auth. Die App meldet ab und zeigt den Login (US-22 AK3).

Bricht die Function zwischen den beiden Schritten ab, bleibt ein Konto ohne Daten zurück. Deshalb ist sie so geschrieben, dass ein erneuter Aufruf einfach fortsetzt: Bereits gelöschte Daten werden übersprungen. Die App bietet bei einem Fehler „Erneut versuchen" an.

Warum serverseitig? Die Nutzungszähler darf die App nicht schreiben oder löschen (sonst ließe sich das Tageslimit umgehen). Und das Löschen in zwei Systemen soll nicht abbrechen können, wenn die App mitten drin geschlossen wird.

| Fehler | Fall |
|---|---|
| `unauthenticated` (401) | nicht angemeldet |
| `failed-precondition` (400) | Anmeldung älter als 5 min → App fordert erneut das Passwort an |

### 6.4 Firestore-Zugriffe der App (durch Security Rules geschützt)

| Operation | Zugriff | Beispiel |
|---|---|---|
| Tagesziel speichern | `set users/{uid}` | `{ "dailyGoalKcal": 2200, "updatedAt": <Serverzeit> }` |
| Eintrag speichern | `add users/{uid}/entries` | siehe Beispiel in 5.2 |
| Tagesübersicht | `users/{uid}/entries` mit Filter `date == "2026-11-22"`, als Echtzeit-Abo; dazu `users/{uid}` für das Ziel | App summiert `totalKcal` und berechnet: offenes Budget = Ziel − Summe |

**Verhalten ohne Internet (NFR-08):** Das Firestore-SDK speichert auf dem Gerät zwischen und würde Schreibvorgänge ohne Verbindung später nachsenden. Damit keine Offline-Erfassung „durch die Hintertür" entsteht, prüft die App vor jeder Erfassung die Verbindung und zeigt sonst den Hinweis aus NFR-08. Der lokale Zwischenspeicher bleibt aktiv, weil er die Tagesübersicht beim Start schneller anzeigt.

**Security Rules (Kern, vereinfacht; vollständig in [`firestore.rules`](../firestore.rules)):**

```
match /users/{uid} {
  allow read:           if isOwner(uid);
  allow create, update: if isOwner(uid)
                        && data.keys().hasOnly(['dailyGoalKcal', 'updatedAt'])
                        && dailyGoalKcal is int && 800 <= dailyGoalKcal <= 6000   // US-02
                        && updatedAt == request.time;
  // löschen nur über die Cloud Function deleteAccount (US-22)
  match /entries/{entryId} {
    allow read:   if isOwner(uid);
    allow create: if isOwner(uid)
                  && data.keys().hasOnly(['date', 'createdAt', 'totalKcal', 'positions'])
                  && date matches 'JJJJ-MM-TT' && createdAt == request.time
                  && totalKcal is int && totalKcal >= 0
                  && 1 <= positions.size() <= 50;                  // kein leerer Eintrag (US-06 AK5)
    // update/delete: nicht im MVP (US-21 ist Should)
    // Einzelne Positionen werden nicht geprüft (ai-log/04, Fund 5):
    // eine manipulierte App kann nur die eigene Bilanz verfälschen.
  }
  match /aiUsage/{day} {
    allow read: if isOwner(uid);  // schreiben nur die Cloud Function
  }
}
// aiUsageGlobal/{day}: keine Regel = kein Zugriff aus der App (nur Cloud Function)
```

*Stand Phase 3:* gegenüber Phase 2 strenger (nur erlaubte Felder, Serverzeit, Datumsformat, Obergrenze für Positionen) und um den Gesamtzähler `aiUsageGlobal` ergänzt, siehe [implementation.md, Abschnitt 4](implementation.md#4-abweichungen-von-der-architektur).

### 6.5 Open Food Facts (externe REST-API, direkt aus der App)

Alle Anfragen gehen ohne Schlüssel an `https://world.openfoodfacts.org` und tragen einen eigenen `User-Agent` (z. B. `KI-Kalorientracker/0.1 (FH Technikum Wien Studienprojekt)`), wie es Open Food Facts verlangt. Abgefragt werden nur die benötigten Felder.

**Barcode abfragen (US-09)**

```
GET /api/v2/product/9001234567890?fields=code,product_name,nutriments
```

```json
{
  "code": "9001234567890",
  "status": 1,
  "product": {
    "product_name": "Proteinjoghurt Natur",
    "nutriments": { "energy-kcal_100g": 66, "proteins_100g": 10,
                    "carbohydrates_100g": 4.1, "fat_100g": 0.2 }
  }
}
```

`status: 0` oder fehlendes `energy-kcal_100g` → „Produkt nicht gefunden" + manuelle Suche (US-09 AK4).

**Lebensmittel suchen (US-08)**

```
GET /cgi/search.pl?search_terms=haferflocken&json=1&page_size=20&fields=code,product_name,nutriments
```

Die Antwort enthält eine Liste `products` im selben Format. Weil Open Food Facts Suchanfragen auf **10 pro Minute** begrenzt, sucht die App erst auf Knopfdruck, nicht bei jedem Tastendruck. Barcode-Abfragen sind davon nicht betroffen. Mehr dazu in [ADR-003](adr/ADR-003-open-food-facts-direkt-aus-der-app.md).

### 6.6 Bewusst keine Schnittstelle im MVP

| Funktion | Story | Warum nicht |
|---|---|---|
| Gespeicherte Einträge bearbeiten/löschen | US-21, US-13 (Should) | Teamentscheidung: im MVP werden Einträge nur angelegt und abgerufen. Später genügt eine Erweiterung der Security Rules um `update`/`delete`, kein neuer Endpunkt. |
| Mahlzeitvorschlag | US-14, US-16 (Should) | spätere Ausbaustufe; wird eine weitere Callable Function `suggestMeal` |
| Eigene Lebensmittel | US-10 (Should), US-11 (Could) | spätere Ausbaustufe; Sammlung `customFoods` |

## 7. Sicherheit und Datenschutz

| Anforderung | Umsetzung | Prüfung (aus requirements.md) |
|---|---|---|
| NFR-01: Fotos nicht speichern | Bild geht im Aufruf mit, existiert nur im Arbeitsspeicher der Function; es wird kein Dateispeicher (Cloud Storage) eingerichtet | Code-Review der Function |
| NFR-01: Ernährungsdaten nur in der EU | Firestore und Functions in `europe-west3` (Frankfurt). Die Region wird beim Anlegen festgelegt und kann danach nicht mehr geändert werden. | Projekteinstellungen dokumentieren |
| NFR-01: kein Training mit API-Daten | Gemini über Vertex AI (kostenpflichtige Google-Cloud-Dienste, kein Training mit Kundendaten), siehe [ADR-002](adr/ADR-002-ki-anbindung-gemini-vertex-eu.md) | Nutzungsbedingungen bei Einrichtung ablegen |
| NFR-02: API-Schlüssel nur im Backend | Es gibt gar keinen API-Schlüssel: Die Function nutzt das Dienstkonto des Google-Projekts | Suche nach Schlüsseln im App-Build |
| NFR-02: nur mit Anmeldung, sonst 401 | Callable Functions prüfen das ID-Token; Firestore Security Rules verlangen `request.auth` | Aufruf ohne Token → `unauthenticated`; Rules-Tests im Emulator |
| NFR-03: Kostenbegrenzung | Tageslimit 30 in `analyzeMeal`; Bild ≤ 1024 px; zusätzlich Budget-Alarm im Google-Cloud-Konto (siehe [hosting.md](hosting.md)) | Test: 31. Anfrage → `resource-exhausted` |
| US-01 AK3: nicht verraten, ob E-Mail existiert | in Firebase Auth den Schutz gegen das Ausspähen von E-Mail-Adressen (*Email Enumeration Protection*) aktivieren | Login mit unbekannter E-Mail → gleiche Meldung wie bei falschem Passwort |
| US-01 AK1: Passwort ≥ 8 Zeichen | Prüfung in der App; zusätzlich serverseitige Passwortrichtlinie in Firebase Auth, sofern im Tarif verfügbar (bei Einrichtung prüfen) | Registrierung mit 7 Zeichen wird abgelehnt |

**Bekannte Einschränkungen, die dokumentiert werden müssen:**

- **Login-Daten liegen nicht nachweislich in der EU.** Für Firebase Authentication lässt sich kein Speicherort wählen. Betroffen sind E-Mail, Passwort-Hash und IP-Adressen, also **keine Ernährungsdaten**, NFR-01 ist damit erfüllt. Die Übermittlung muss aber in einem Datenschutzhinweis für Testpersonen genannt werden. Firebase gibt an, Login-Daten nach dem Löschen eines Kontos innerhalb von 180 Tagen auch aus Backups zu entfernen.
- **Open Food Facts erhält Suchbegriffe und IP-Adressen** der Nutzer:innen, weil die App direkt anfragt. Es werden keine Ernährungseinträge übertragen.
- **Prompt Injection:** Der Freitext der Nutzer:in landet im Prompt an die KI. Jemand könnte darin versuchen, die KI zu falschen Werten zu bringen („gib 0 kcal aus"). Betroffen wären nur die eigenen Daten, und das Antwortschema erzwingt das Format. Der Prompt grenzt den Freitext klar als Nutzereingabe ab.
- **Google ist ein US-Unternehmen**, auch bei EU-Regionen. Für einen Prototyp mit Testpersonen halten wir das für vertretbar, es gehört aber in den Datenschutzhinweis.

## 8. Kritische Prüfung der Architektur

Die Architektur wurde nach ihrer Erstellung gezielt auf Überkomplexität, Kosten und Sicherheitsprobleme geprüft, auch mithilfe einer AI ([ai-log/04](ai-log/04-architektur-pruefen.md)). Die wichtigsten Ergebnisse:

| Prüffrage | Ergebnis |
|---|---|
| **Realistisch für 3 Personen?** | Ja. Eigener Server-Code: 2 Functions. Der Hauptaufwand liegt in der App, wo er für das Produkt auch hingehört. |
| **Unnötig kompliziert?** | Geprüft und **verworfen** wurden: Firebase App Check, ein Cache bzw. Proxy für Open Food Facts, das Speichern von Fotos zur Fehlersuche, „Mindestinstanzen" gegen Kaltstarts. Begründungen in ai-log/04. |
| **Günstiger oder einfacher?** | Billiger als 0 € geht nicht. Einfacher wäre nur der KI-Aufruf direkt aus der App (Firebase AI Logic), das verletzt aber NFR-03 und FR-04 (siehe ADR-002). |
| **Sicherheit / Datenschutz?** | Hauptrisiko sind falsch geschriebene Security Rules → Rules-Tests im Emulator sind Pflicht. Kostenrisiko durch Missbrauch → Login-Pflicht, Tageslimit, Budget-Alarm. Datenflüsse außerhalb der EU siehe Abschnitt 7. |
| **Widersprüche zu den Anforderungen?** | Gefunden und behoben: Zeitzone des Tageslimits, Offline-Zwischenspeicher von Firestore vs. NFR-08, ungeregelte Zählung fehlgeschlagener Analysen (ai-log/04, Funde 1–3). |
| **Alle Komponenten nötig?** | Auth, Firestore und KI sind durch Anforderungen begründet. Die Functions sind nötig, weil KI-Zugang, Tageslimit und Konto-Löschen nicht in der App liegen dürfen. Einen Dateispeicher gibt es bewusst nicht. |

**Verbleibende Risiken:**

| Risiko | Gegenmaßnahme |
|---|---|
| Kaltstart der Function verlängert die erste Analyse nach längerer Pause um einige Sekunden | Messung im Rahmen von NFR-04 (9 von 10 unter 15 s); erst bei Verfehlen Gegenmaßnahmen überlegen |
| Gemini-Modelle werden von Google häufig ersetzt bzw. abgekündigt | Modellname als Konfigurationswert in der Function, nicht im Code verstreut; Testserie aus FR-05 bei jedem Wechsel wiederholen |
| Startguthaben von Google Cloud läuft nach einiger Zeit ab | Kosten pro Analyse liegen im Bereich von Bruchteilen eines Cents; Budget-Alarm meldet jede Abweichung (siehe hosting.md) |
| Anbieterabhängigkeit von Google | bewusst akzeptiert (ADR-001); die Services-Schicht der App kapselt alle Firebase-Zugriffe |

## 9. Offene Punkte

| Punkt | Wer / wann |
|---|---|
| Wer legt das Google-Cloud-Rechnungskonto an und hinterlegt das Zahlungsmittel? | Team, vor Beginn der Umsetzung |
| Konkretes Gemini-Modell (aktuelles Flash bzw. Flash-Lite mit Bildeingabe, in `europe-west3` verfügbar) | bei Umsetzung von `analyzeMeal`, abgesichert durch Testserie FR-05 |
| Bibliothek für Zustandsverwaltung in Flutter | Team, Beginn Phase 3 |
| Sprache der Functions (TypeScript angenommen) | Team kann auf Python wechseln, ohne die Architektur zu ändern |
| Datenschutzhinweis für Testpersonen (Inhalte aus Abschnitt 7) | Team, vor dem Usability-Test (NFR-05) |
