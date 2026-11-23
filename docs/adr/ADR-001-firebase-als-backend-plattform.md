# ADR-001: Firebase als Backend-Plattform

- **Status:** angenommen
- **Datum:** 22.11.2026
- **Beteiligte:** Team (3 Personen)

## Ausgangssituation

Laut Phase 1 braucht die App ein Backend für Benutzerkonten und die sichere KI-Anbindung (NFR-02). Ernährungsdaten dürfen nur in der EU gespeichert werden (NFR-01). Das Team hat ein Semester Zeit, will keine laufenden Kosten haben und hat bereits Erfahrung mit Firebase.

## Betrachtete Alternativen

| Alternative | Kurzbeschreibung |
|---|---|
| **A: Firebase** | Firebase Authentication + Cloud Firestore + 2 Cloud Functions, alles in `europe-west3` (Frankfurt) |
| **B: Eigenes REST-Backend** | z. B. Python/FastAPI mit PostgreSQL, selbst gebauter Login, Hosting bei einem EU-Anbieter |
| **C: Supabase** | Open-Source-BaaS mit PostgreSQL, Login und Edge Functions; Region Frankfurt wählbar |

## Entscheidung

Wir verwenden **Firebase** (Alternative A) im **Blaze-Tarif**. Firestore und Cloud Functions laufen in der Region `europe-west3`.

## Begründung

- **Geringster Eigenbau:** Login und Datenbank-API sind fertig. Selbst geschrieben werden nur zwei Functions und die Security Rules. Das passt zum Grundsatz aus Phase 1, lieber ein kleines, funktionierendes Produkt zu bauen.
- **Teamerfahrung:** Alle drei haben schon mit Firebase gearbeitet. Bei B und C müsste sich das Team erst einarbeiten.
- **Anforderungen direkt erfüllbar:** EU-Region für Daten und Functions (NFR-01), Token-Prüfung bei jedem Aufruf (NFR-02), Echtzeit-Aktualisierung der Tagesbilanz (US-12 AK3).
- **0 € im Prototyp:** Das Gratis-Kontingent von Firestore (u. a. 50.000 Lese- und 20.000 Schreibvorgänge pro Tag, 1 GiB Speicher) und Functions (2 Mio. Aufrufe pro Monat) liegt weit über dem Bedarf eines Prototyps.
- **Gegen B:** Selbst gebauter Login ist der fehleranfälligste Teil. Gratis-Hosting für eigene Server schläft nach Inaktivität ein und braucht bis zu einer Minute zum Starten, was NFR-04 verletzt.
- **Gegen C:** Technisch gleichwertig und ohne Zahlungsmittel nutzbar. Aber das Team kennt Supabase nicht, und kostenlose Projekte werden nach einer Woche Inaktivität pausiert, was in vorlesungsfreien Zeiten passieren kann. Ein Zahlungsmittel wird ohnehin für den KI-Dienst gebraucht (ADR-002), dieser Vorteil von C fällt also weg.

## Folgen

**Vorteile**
- schnelle Umsetzung, wenig Betriebsaufwand (kein Server, keine Updates)
- lokales Testen mit der Firebase Emulator Suite
- KI-Dienst (Vertex AI) im selben Google-Projekt, keine zusätzlichen Schlüssel

**Nachteile**
- **Blaze-Tarif nötig:** Cloud Functions erfordern ein hinterlegtes Zahlungsmittel. Abhilfe: Budget-Alarm, Tageslimit für KI-Anfragen (NFR-03), Login-Pflicht für alle Aufrufe.
- **Anbieterabhängigkeit:** Ein Wechsel weg von Firebase wäre aufwendig. Abhilfe: Alle Firebase-Zugriffe liegen in einer eigenen Services-Schicht der App.
- **NoSQL:** Auswertungen über viele Einträge, z. B. „häufig gegessene Lebensmittel" (US-14, Should), sind umständlicher als mit SQL. Bei den Datenmengen eines Prototyps rechnet das die App selbst aus.
- **Login-Daten:** Für Firebase Authentication ist kein EU-Speicherort wählbar. Das betrifft keine Ernährungsdaten, muss aber im Datenschutzhinweis stehen (siehe architecture.md, Abschnitt 7).
- **Security Rules sind sicherheitskritisch:** Ein Fehler darin könnte fremde Daten sichtbar machen. Deshalb sind Tests der Rules im Emulator Pflicht.
