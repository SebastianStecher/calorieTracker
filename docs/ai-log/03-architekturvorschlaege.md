# AI-Einsatz 3: Bestandsaufnahme und Architekturvorschläge

- **Datum:** 22.11.2026
- **Modell:** Claude Opus 5.5 (Claude, Agent-Sitzung mit Zugriff auf unser GitHub-Repository und Websuche)
- **Eingabe:** unser Phase-2-Prompt (unten) und alle Dokumente aus Phase 1 im Repository
- **Zweck:** Die AI sollte zuerst unseren Stand zusammenfassen, dann mindestens zwei Architekturvarianten vorschlagen und vergleichen. Die Entscheidung wollten wir selbst treffen. Die Ausgaben unten sind **inhaltlich unverändert**; nur Quellenmarkierungen der Websuche wurden entfernt.

## Prompt 1 (vom Team geschrieben)

Wir haben den Prompt bewusst so formuliert, dass die AI **schrittweise** arbeitet und nach der Bestandsaufnahme stoppt. So konnten wir Rückfragen beantworten, bevor Vorschläge entstehen.

<details>
<summary>Vollständigen Prompt anzeigen</summary>

```
# Phase 2 – Architecture & Design

Wir arbeiten an unserem Hochschulprojekt „KI-Kalorientracker“ im Rahmen der Lehrveranstaltung Principles of AI-based Software Engineering an der FH Technikum Wien.

Du sollst uns bei der Bearbeitung von Phase 2 unterstützen.

## 1. Unser Projekt und bisheriger Stand

Wir sind ein Team aus drei Studenten und entwickeln innerhalb eines Semesters einen funktionsfähigen Prototyp.

Unsere Projektidee:

Ein KI-gestützter Kalorientracker als Mobile App mit Flutter.

Die wichtigsten Funktionen sind:

- Registrierung und Login
- Individuelles Kalorienziel festlegen
- Mahlzeiten mit einem Foto erfassen
- Zusätzliche Textangaben zu den Mahlzeiten machen (z. B. „150 g Reis gewogen“)
- KI erkennt Lebensmittel und schätzt Mengen und Nährwerte
- KI-Ergebnisse überprüfen und korrigieren
- Lebensmittel manuell suchen und hinzufügen
- Barcode von Lebensmitteln scannen
- Tagesübersicht mit verbrauchten und offenen Kalorien anzeigen
- Eigenes Lebensmittel anlegen (spätere Ausbaustufe)
- KI-Mahlzeitvorschläge (spätere Ausbaustufe)

Unser wichtigster Anwendungsfall ist die Erfassung einer Mahlzeit per Foto und Text mit anschließender Kontrolle und Speicherung.

**Wichtig:** Lies zuerst unsere vorhandenen Dokumente:
- README.md
- docs/requirements.md
- docs/mvp.md
- docs/ai-usage.md
- docs/ai-log/

Diese Dokumente enthalten unsere bisherigen Überlegungen und Entscheidungen. Sie bilden die Grundlage für Phase 2.

## 2. Deine Aufgabe

Unterstütze uns bei der Entwicklung einer passenden Softwarearchitektur.

Die Architektur soll technisch sinnvoll, verständlich und realistisch umsetzbar sein.

Wir wollen keine unnötig komplizierte Architektur entwickeln. Sie muss für ein dreiköpfiges Studententeam innerhalb eines Semesters realistisch sein.

Bearbeite die folgenden neun Punkte aus unserer Aufgabenstellung:

### 1. Architekturvarianten untersuchen

Untersuche mindestens zwei mögliche Architekturen für unseren Kalorientracker.

Beschreibe beide verständlich und vergleiche ihre Vor- und Nachteile.

Berücksichtige dabei:
- Aufbau
- Wartbarkeit
- Entwicklungsaufwand
- Kosten
- Erweiterbarkeit

Gib anschließend eine begründete Empfehlung.

### 2. KI für Architekturvorschläge einsetzen

Nutze KI, um mögliche Architekturideen und Verbesserungsvorschläge zu entwickeln.

Dokumentiere kurz:
- Welche Vorschläge die KI gemacht hat
- Welche Vorschläge sinnvoll sind
- Welche Vorschläge wir nicht übernehmen sollten und warum

Die Entscheidungen sollen weiterhin von uns als Team getroffen werden.

### 3. Technologien auswählen und begründen

Wähle passende Technologien für unser Projekt.

Berücksichtige beispielsweise:
- Flutter für die Mobile App
- Backend-Technologie
- Datenbank
- KI-Anbindung
- Lebensmitteldatenbank (z. B. Open Food Facts)
- Hosting

Vergleiche nur sinnvolle Alternativen und erkläre verständlich, warum eine Technologie für unser Projekt geeignet ist.

Achte besonders auf Kosten, Datenschutz, einfache Entwicklung und den Zeitrahmen eines Semesters.

### 4. Architekturdiagramm erstellen

Erstelle ein verständliches Architekturdiagramm, vorzugsweise nach dem C4-Modell.

Es soll die wichtigsten Bestandteile zeigen:
- Mobile App
- Backend
- Datenbank
- KI-Dienst
- Externe Lebensmitteldatenbank
- Kommunikation zwischen den Komponenten

Verwende Mermaid oder ein anderes einfach bearbeitbares Format.

Das Diagramm soll übersichtlich bleiben und nicht unnötig viele technische Details enthalten.

### 5. Datenmodell definieren

Entwickle ein einfaches Datenmodell passend zu unseren Anforderungen.

Berücksichtige beispielsweise:
- Benutzer
- Kalorienziel
- Mahlzeiteneinträge
- Lebensmittel
- Mengen
- Nährwerte
- Datum und Uhrzeit

Zeige die wichtigsten Beziehungen zwischen den Daten.

Erkläre kurz, welche Daten gespeichert werden und wofür sie benötigt werden.

### 6. Schnittstellen/API-Design erstellen

Definiere die wichtigsten Schnittstellen zwischen App und Backend.

Berücksichtige insbesondere:
- Benutzerregistrierung und Login
- Kalorienziel speichern
- Mahlzeit per Foto und Text analysieren
- Lebensmittel suchen
- Barcode abfragen
- Mahlzeiten speichern und bearbeiten
- Tagesübersicht abrufen
- Benutzerkonto löschen

Dokumentiere die wichtigsten Endpoints mit HTTP-Methode, Zweck und einem einfachen Beispiel.

Erstelle keine unnötigen Schnittstellen für Funktionen, die nicht zum MVP gehören.

### 7. Mindestens zwei Architecture Decision Records (ADRs) erstellen

Dokumentiere mindestens zwei wichtige Architekturentscheidungen.

Beispielsweise:
- Entscheidung für eine bestimmte Backend-Technologie
- Entscheidung für eine bestimmte Datenbank
- Entscheidung für die Art der KI-Anbindung

Jedes ADR soll enthalten:
- Entscheidung
- Ausgangssituation
- betrachtete Alternativen
- Begründung
- Vor- und Nachteile der Entscheidung

Die ADRs sollen verständlich und nicht unnötig lang sein.

### 8. KI-generierte Architektur kritisch hinterfragen

Prüfe deine eigenen Architekturvorschläge kritisch.

Frage dich:
- Ist die Architektur für drei Studenten realistisch?
- Ist etwas unnötig kompliziert?
- Gibt es günstigere oder einfachere Lösungen?
- Gibt es Sicherheits- oder Datenschutzprobleme?
- Sind alle Komponenten wirklich notwendig?

Erkläre, welche Vorschläge sinnvoll sind und welche nicht übernommen werden sollten.

### 9. Hosting-Möglichkeiten vergleichen

Vergleiche mindestens drei mögliche Hosting-Lösungen.

Berücksichtige:
- Kosten
- kostenlose Einstiegsmöglichkeiten
- EU-Standorte
- Datenschutz
- einfache Einrichtung
- Vor- und Nachteile

Gib eine Empfehlung, welche Lösung für unseren Prototyp am sinnvollsten ist.

Verwende möglichst aktuelle Preise und kennzeichne Schätzungen entsprechend.

## 3. Unsere wichtigen Rahmenbedingungen

Bitte beachte unbedingt:

- Wir sind drei Studenten.
- Wir haben nur ein Semester Zeit.
- Wir entwickeln einen Prototyp und kein kommerzielles Produkt.
- Flutter ist unser Mobile-Framework.
- Das Backend wird für Benutzerkonten und die sichere KI-Anbindung benötigt.
- Der API-Schlüssel des KI-Dienstes darf nicht in der App liegen.
- Ernährungsdaten sollen ausschließlich in der EU gespeichert werden.
- Fotos sollen nicht dauerhaft im Backend gespeichert werden.
- Die KI-Ergebnisse müssen vom Nutzer überprüft und korrigiert werden können.
- Unsere bisherigen Anforderungen und MVP-Prioritäten bleiben bestehen.

## 4. Wie du arbeiten sollst

Arbeite Schritt für Schritt und nicht alles gleichzeitig.

**Schritt 1 – Bestehendes Projekt verstehen**

Untersuche zuerst unsere vorhandenen Dateien und Dokumentationen.

Finde heraus:
- Was haben wir bereits festgelegt?
- Welche Anforderungen haben wir?
- Was gehört tatsächlich zum MVP?
- Welche Entscheidungen sind noch offen?
- Was müssen wir für Phase 2 noch erledigen?

Gib uns eine kurze Zusammenfassung.

**Schritt 2 – Architekturvorschläge**

Entwickle mindestens zwei passende Architekturvarianten und vergleiche diese.

**Schritt 3 – Gemeinsame Entscheidung**

Erkläre uns die Vor- und Nachteile und empfehle eine Lösung.

Wir möchten die Entscheidung als Team nachvollziehen und selbst treffen.

**Schritt 4 – Dokumentation**

Nachdem wir die Architektur abgestimmt haben, hilf uns bei der Erstellung der geforderten Dokumente.

## 5. Erwartete Dateien

Erstelle am Ende folgende Deliverables:

- docs/architecture.md
- docs/hosting.md
- docs/adr/ mit mindestens zwei ADR-Dateien
- Architekturdiagramm

Achte auf eine übersichtliche und verständliche Dokumentation.

## 6. Besonders wichtige Regeln

- Verändere keine bestehenden Anforderungen eigenmächtig.
- Erfinde keine bereits getroffenen Entscheidungen.
- Erweitere nicht unnötig unseren MVP.
- Keine Microservices, Kubernetes oder unnötig komplexen Cloud-Lösungen, wenn sie keinen wirklichen Mehrwert bieten.
- Verwende verständliche Sprache auf Hochschulniveau.
- Dokumentiere nur Dinge, die für unser Projekt relevant sind.
- Unterscheide zwischen bestehenden Entscheidungen, neuen Vorschlägen und endgültigen Teamentscheidungen.
- Wenn Informationen fehlen, frage uns oder kennzeichne deine Annahmen.
- Erkläre technische Begriffe, damit wir die Architektur selbst verstehen und präsentieren können.

**Unser wichtigstes Ziel:**

Wir wollen eine nachvollziehbare, technisch sinnvolle und realistisch umsetzbare Softwarearchitektur entwickeln.

Die beste Architektur ist für uns nicht die komplexeste, sondern die einfachste, die unsere Anforderungen zuverlässig erfüllt.

**Beginne jetzt ausschließlich mit Schritt 1 (Bestandsaufnahme). Nimm noch keine Änderungen an unseren Dateien vor und warte auf unsere Rückmeldung.**
```

</details>

## Rohausgabe 1: Bestandsaufnahme

> **Was schon festgelegt ist:** Flutter-App, Pflicht Android ab 10 (NFR-07). Eigenes Backend für Konten, Schutz des KI-Dienstes und API-Schlüssel (NFR-02). Kein Offline-Betrieb (NFR-08). Datenschutz: Fotos nicht speichern, kein Training mit API-Daten, Ernährungsdaten nur in der EU (NFR-01). HTTPS, 401 ohne Anmeldung (NFR-02). Max. 30 KI-Anfragen pro Tag, Bilder auf 1024 px verkleinern (NFR-03). KI-Analyse in 9 von 10 Fällen < 15 s, Abbruch nach 30 s (NFR-04). Festes JSON-Schema der KI-Antwort (FR-04). Die App rechnet kcal selbst, die KI liefert Werte pro 100 g. Open Food Facts für Suche und Barcode.
>
> **MVP:** 9 Must-Stories (Login, Ziel, Foto, Text, Korrektur, Suche, Barcode, Tagesübersicht, Konto löschen).
>
> **Offen für Phase 2:** KI-Anbieter, Backend-Technologie, Datenbank, Hosting, Ausgabenlimit. Nicht festgelegt, aber nötig: Login selbst bauen oder fertigen Dienst nutzen; Open Food Facts direkt aus der App oder über das Backend; wer die Tagesübersicht berechnet.
>
> **Auffälligkeiten:**
> 1. „Mahlzeiten speichern und bearbeiten" steht im Prompt bei den Schnittstellen. Laut unseren Dokumenten ist aber nur das Korrigieren *vor* dem Speichern Must (US-06); nachträgliches Bearbeiten (US-21) ist Should.
> 2. NFR-01 verlangt *Speicherung* in der EU. Zur Analyse gehen Foto und Text aber an den KI-Anbieter, möglicherweise außerhalb der EU. Wie streng ist NFR-01 gemeint?
>
> **Rückfragen:** (1) Vorkenntnisse im Team? (2) Budget? (3) Muss auch die KI-Verarbeitung in der EU stattfinden? (4) Endpunkt zum Bearbeiten gespeicherter Einträge im API-Design? (5) Wo soll die KI-Doku für Phase 2 hin?

## Prompt 2: Antworten des Teams

```
1. wir haben alle schonmal apps programmiert auch mit firebase
2. alles gratis
3. was meinst du?
4. nur mal abrufen
5. wie bei pahse 1
```

## Rohausgabe 2: Varianten und Empfehlung

Die AI hat vor der Antwort aktuelle Bedingungen und Preise im Web recherchiert (Firebase, Gemini, Mistral, Open Food Facts).

> **Drei Fakten, die die Architektur prägen:**
> 1. **Kostenlose KI-Tarife passen nicht zu NFR-01.** Beim Gratis-Kontingent der Gemini API nutzt Google die Daten zur Produktverbesserung. Laut Bedingungen (Herbst 2025) dürfen Apps für Nutzer in der EU nur die kostenpflichtigen Dienste verwenden. Bei Mistral können Anfragen im Gratisplan zum Training verwendet werden. → Der KI-Dienst muss bezahlt werden, kostet aber nur Bruchteile eines Cents pro Foto.
> 2. **Cloud Functions brauchen den Blaze-Tarif** (Zahlungsmittel hinterlegt). Das Gratis-Kontingent gilt aber weiter; dazu kommen 300 $ Startguthaben für berechtigte Konten. → Mit Budget-Alarm realistisch 0 €.
> 3. **Open Food Facts begrenzt Suchanfragen** auf 10 pro Minute; bei Anfragen direkt aus einer App gilt das pro Nutzer. → App fragt direkt ab; Suche auf Knopfdruck statt bei jedem Tastendruck.
>
> **Zu Frage 3:** Vorschlag: Speichern nur in der EU bleibt Pflicht; die KI-Verarbeitung soll ebenfalls in der EU stattfinden, wenn das ohne Mehraufwand geht. Mit Gemini über Vertex AI in Frankfurt ist das möglich. Damit entsteht der Konflikt gar nicht.
>
> **Variante A – Firebase:** Flutter-App → Firebase Auth, Cloud Firestore (Frankfurt, Security Rules), Cloud Functions (Frankfurt: `analyzeMeal`, `deleteAccount`) → Gemini über Vertex AI (Frankfurt); Open Food Facts direkt. Foto wird im Aufruf mitgeschickt, kein Dateispeicher.
>
> **Variante B – Eigenes REST-Backend + PostgreSQL:** Flutter-App → eigenes Backend (z. B. FastAPI oder Node.js) in einem Container bei einem EU-Hoster → PostgreSQL in der EU, KI-Dienst; Open Food Facts direkt. Login, Endpunkte und Deployment selbst gebaut.
>
> | Kriterium | A: Firebase | B: Eigenes Backend |
> |---|---|---|
> | Aufbau | wenige fertige Bausteine, 2 eigene Funktionen | 3 eigene Schichten |
> | Aufwand | niedrig; Login fertig; Team kennt Firebase | hoch; Login und Sicherheit selbst bauen |
> | Wartbarkeit | wenig Code; Security Rules gut testen | volle Kontrolle; mehr Code |
> | Kosten | 0 € im Gratis-Kontingent, Karte nötig | Gratis-Hoster schlafen ein, erster Aufruf ≫ 15 s (NFR-04); dauerhaft laufend einige €/Monat |
> | Erweiterbarkeit | neue Function; NoSQL macht Statistiken umständlicher | sehr gut; SQL |
> | Anbieterabhängigkeit | hoch | gering |
> | Datenschutz/EU | Firestore, Functions, KI in Frankfurt; Login-Daten vermutlich nicht in der EU (zu belegen) | frei wählbar |
>
> **Empfehlung: Variante A.** Kürzester Weg zu einem MVP, das alle NFRs erfüllt; Team kennt Firebase; Login muss nicht selbst gebaut werden; alles in Frankfurt; Gratis-Kontingente reichen. Nachteile (Abhängigkeit, Abfragen für US-14) gehören in den ADR.
>
> **Kostenschätzung KI (ungeprüft):** Bei Gemini 2.5 Flash (0,30 $ Eingabe / 2,50 $ Ausgabe pro 1 Mio. Tokens) deutlich unter 0,5 Cent pro Analyse.
>
> **Nicht übernehmen würde ich:** Firebase AI Logic (KI direkt aus der App aufrufen). Weniger Code, aber Prompt in der App, Tageslimit (NFR-03) nicht sauber durchsetzbar, Schema-Prüfung (FR-04) in der App statt geschützt auf dem Server.
>
> **Zu entscheiden:** (1) Variante A oder B? (2) Zahlungsmittel für Blaze + Budget-Alarm bei z. B. 5 €? (3) TypeScript oder Python für die Functions? (4) Auslegung von NFR-01 wie oben?

## Prompt 3: Entscheidung des Teams

```
passt mach das
```

Damit hat das Team Variante A, den Blaze-Tarif mit Budget-Alarm und die Auslegung von NFR-01 bestätigt. Die Sprache der Functions blieb offen; die AI hat TypeScript angenommen und das als Annahme gekennzeichnet.

## Bewertung durch das Team

| Vorschlag der AI | Entscheidung | Begründung |
|---|---|---|
| Bestandsaufnahme mit Rückfragen | **übernommen** | Die zwei Auffälligkeiten waren berechtigt. Besonders Nr. 2 (NFR-01 sagt „speichern", nicht „verarbeiten") hatten wir in Phase 1 nicht bedacht. Die Rückfragen haben die Empfehlungen konkreter gemacht. |
| Auffälligkeit 1: kein Bearbeiten-Endpunkt | **übernommen** | Wir bleiben beim MVP: Einträge werden im MVP nur angelegt und abgerufen. |
| Variante A (Firebase) | **übernommen** | Passt zu Teamerfahrung, Zeitrahmen und allen NFRs. Siehe [ADR-001](../adr/ADR-001-firebase-als-backend-plattform.md). |
| Variante B (eigenes Backend) | **verworfen** | Technisch sauber, aber zu viel Eigenbau (v. a. Login) für ein Semester. Gratis-Hosting verletzt NFR-04. |
| KI-Verarbeitung ebenfalls in der EU | **übernommen** | Wir hatten die Frage an die AI zurückgegeben. Den Vorschlag haben wir angenommen, weil er ohne Mehraufwand möglich ist und NFR-01 nicht umformuliert werden muss. |
| Gemini über Vertex AI aus einer Cloud Function | **übernommen** | Siehe [ADR-002](../adr/ADR-002-ki-anbindung-gemini-vertex-eu.md). |
| Firebase AI Logic verwerfen | **übernommen** | Das Tageslimit (NFR-03) wäre in der App nicht durchsetzbar; das war für uns ausschlaggebend. |
| Open Food Facts direkt aus der App, Suche auf Knopfdruck | **übernommen** | Siehe [ADR-003](../adr/ADR-003-open-food-facts-direkt-aus-der-app.md). |
| Kostenschätzung „deutlich unter 0,5 Cent" | **präzisiert** | In [hosting.md](../hosting.md) nachgerechnet (≈ 0,17 Cent pro Analyse) und um Szenarien ergänzt. |
| „Login-Daten vermutlich nicht in der EU" | **nachgeprüft** | Für Firebase Authentication ist kein Speicherort wählbar. Betrifft keine Ernährungsdaten; als Einschränkung in architecture.md, Abschnitt 7, dokumentiert. |

**Was die AI gut gemacht hat:** Sie hat vor der Empfehlung die aktuellen Bedingungen recherchiert und dabei ein Problem gefunden, das wir nicht gesehen hätten: Der Wunsch „alles gratis" ist mit unserer eigenen Datenschutzanforderung (kein Training) beim KI-Dienst nicht vereinbar. Ohne diese Recherche hätten wir vermutlich das Gratis-Kontingent der Gemini API genommen und damit NFR-01 verletzt.

**Was wir kritisch sehen:** Wir haben die Empfehlung weitgehend übernommen. Das liegt daran, dass sie zu unseren Vorgaben passt, ist aber auch ein Risiko: Eine AI, die zuerst die Rückfragen stellt und dann empfiehlt, lenkt die Entscheidung stark. Deshalb haben wir die fertige Architektur in einem eigenen Schritt kritisch prüfen lassen ([ai-log/04](04-architektur-pruefen.md)) und die Entscheidungen in ADRs mit Alternativen begründet.
