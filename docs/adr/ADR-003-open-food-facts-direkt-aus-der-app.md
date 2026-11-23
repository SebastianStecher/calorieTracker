# ADR-003: Open Food Facts wird direkt aus der App abgefragt

- **Status:** angenommen
- **Datum:** 22.11.2026
- **Beteiligte:** Team (3 Personen)

## Ausgangssituation

Für die manuelle Suche (US-08) und den Barcode-Scan (US-09) nutzt die App die offene Lebensmitteldatenbank Open Food Facts (seit Phase 1 vorgesehen). Die API ist kostenlos und braucht keinen Schlüssel. Sie begrenzt aber die Anfragen: **10 Suchanfragen pro Minute**. Kommen die Anfragen direkt von den Nutzer:innen (z. B. aus einer Mobile App), gelten die Limits pro Nutzer:in. Open Food Facts verlangt außerdem einen aussagekräftigen `User-Agent`.

Zu entscheiden war, ob die App Open Food Facts selbst aufruft oder ob alle Anfragen über unser Backend laufen.

## Betrachtete Alternativen

| Alternative | Bewertung |
|---|---|
| **Direkt aus der App** | kein Backend-Code; Limits gelten pro Nutzer:in; keine geheimen Daten nötig |
| Über eine eigene Cloud Function (Proxy) | ein weiterer Endpunkt; **alle** Anfragen kämen von einer Server-Adresse, das Limit von 10 Suchen pro Minute würde für alle Nutzer:innen gemeinsam gelten; zusätzliche Aufrufe und Wartezeit |
| Über eine Function mit eigenem Zwischenspeicher (Cache) | löst das Limit teilweise, ist aber deutlich mehr Aufwand (Speicher, Aktualisierung) ohne Mehrwert für einen Prototyp |

## Entscheidung

Die App ruft Open Food Facts **direkt** auf (`FoodDatabaseService` in der App), mit eigenem `User-Agent` und nur den benötigten Feldern. Die Suche startet **auf Knopfdruck**, nicht bei jedem Tastendruck.

## Begründung

- Die Daten sind öffentlich; es gibt keinen Schlüssel, der geschützt werden müsste. NFR-02 betrifft nur den KI-Dienst.
- Die Rate-Limits von Open Food Facts sind für genau diesen Fall (Anfragen direkt von Nutzer:innen) ausgelegt. Ein gemeinsamer Proxy würde das Limit für alle bündeln und wäre schlechter.
- Weniger Code, weniger Kosten (keine Function-Aufrufe), kürzere Antwortzeit.

## Folgen

**Vorteile**
- kein zusätzlicher Endpunkt, keine zusätzlichen Kosten
- Barcode-Abfragen schnell und unabhängig vom eigenen Backend

**Nachteile**
- **Suche nur auf Knopfdruck:** Eine Live-Suche während des Tippens ist wegen des Limits nicht möglich. Für die Zielgruppe akzeptabel.
- **Datenschutz:** Open Food Facts sieht Suchbegriffe und IP-Adressen der Nutzer:innen. Ernährungseinträge werden nicht übertragen. Wird im Datenschutzhinweis erwähnt.
- **Datenqualität:** Nicht jedes Produkt hat vollständige Nährwerte. Die App behandelt fehlende kcal-Werte wie „Produkt nicht gefunden" (US-09 AK4).
- Ändert Open Food Facts seine API, muss die App aktualisiert werden (bei einem Proxy nur das Backend). Für einen Prototyp vertretbar.
