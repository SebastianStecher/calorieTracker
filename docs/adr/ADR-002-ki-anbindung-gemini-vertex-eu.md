# ADR-002: KI-Anbindung über Gemini (Vertex AI, Frankfurt) aus einer Cloud Function

- **Status:** angenommen
- **Datum:** 22.11.2026
- **Beteiligte:** Team (3 Personen)

## Ausgangssituation

Die Kernfunktion (US-03, US-04) braucht ein KI-Modell, das Lebensmittel auf Fotos erkennt und strukturiert (JSON) antwortet (FR-04). In Phase 1 wurde festgelegt, dass das Modell erst in Phase 2 gewählt wird. Vorgaben dafür:

- API-Schlüssel nicht in der App (NFR-02)
- Anbieter darf API-Daten nicht zum Training verwenden; Fotos werden nicht gespeichert (NFR-01)
- Tageslimit pro Nutzer (NFR-03) und Prüfung der Antwort (FR-04)
- keine laufenden Kosten (Teamvorgabe)
- Auslegung von NFR-01 durch das Team: Auch die **Verarbeitung** soll in der EU stattfinden, wenn das ohne Mehraufwand möglich ist

Zwei Fragen waren zu entscheiden: **welcher Anbieter** und **von wo aus** er aufgerufen wird.

## Betrachtete Alternativen

**Anbieter**

| Alternative | Bewertung |
|---|---|
| Gemini Developer API, Gratis-Kontingent | **ausgeschlossen:** Laut Bedingungen verwendet Google Daten aus dem Gratis-Kontingent zur Verbesserung seiner Produkte. Laut Fassung vom Herbst 2025 dürfen Apps für Nutzer in der EU ohnehin nur die kostenpflichtigen Dienste verwenden. |
| Mistral (EU-Anbieter), Gratisplan | **ausgeschlossen:** Laut Mistral können Anfragen im Gratisplan zum Training verwendet werden; Angaben zur Abschaltbarkeit sind widersprüchlich. |
| OpenAI o. ä. (kostenpflichtig) | möglich, aber zusätzlicher Anbieter, eigene Abrechnung und Schlüsselverwaltung, Verarbeitung in der EU nicht ohne Weiteres wählbar |
| **Gemini über Vertex AI** (kostenpflichtig, Google Cloud) | Region `europe-west3` (Frankfurt) wählbar, kein Training mit Kundendaten, strukturierte JSON-Ausgabe per Antwortschema, Abrechnung im selben Projekt wie Firebase (ADR-001) |

**Aufrufort**

| Alternative | Bewertung |
|---|---|
| Firebase AI Logic: App ruft Gemini direkt auf, abgesichert durch Firebase App Check | weniger Code. Aber: Prompt liegt in der App; Tageslimit von 30 pro Nutzer (NFR-03) nicht sauber durchsetzbar; Schema-Prüfung (FR-04) fände in der manipulierbaren App statt. App Check braucht für Android die Play-Integrity-Prüfung, die auf einen Vertrieb über Google Play ausgelegt ist. |
| **Eigene Cloud Function `analyzeMeal`** | Login-Prüfung, Tageslimit, fester Prompt und Schema-Prüfung liegen geschützt auf dem Server; ca. 100–150 Zeilen Code |

## Entscheidung

Die App ruft die Cloud Function **`analyzeMeal`** (Region `europe-west3`) auf. Diese ruft **Gemini über Vertex AI in `europe-west3`** mit festem Prompt und Antwortschema auf. Das Foto wird direkt im Aufruf übergeben und nirgends gespeichert. Das konkrete Modell (aktuelles Gemini Flash bzw. Flash-Lite mit Bildeingabe) wird bei der Umsetzung festgelegt und ist ein Konfigurationswert.

## Begründung

- **Datenschutz:** Verarbeitung in Frankfurt, kein Training mit API-Daten, keine Speicherung der Fotos. NFR-01 wird damit auch in der strengeren Auslegung des Teams erfüllt.
- **Sicherheit:** Es gibt keinen API-Schlüssel, der in die App gelangen könnte. Die Function authentifiziert sich über das Dienstkonto des Google-Projekts.
- **Anforderungen an einem Ort:** Login-Pflicht (NFR-02), Tageslimit (NFR-03), Schema-Prüfung (FR-04) und Zeitlimit (US-03) liegen in einer Function und lassen sich dort testen.
- **Kosten:** Bezahlt wird pro Anfrage, bei einem kleinen Modell grob Bruchteile eines Cents pro Analyse (Schätzung, siehe [hosting.md](../hosting.md)). Für den Prototyp wird das durch Startguthaben gedeckt bzw. bleibt im Cent-Bereich.

## Folgen

**Vorteile**
- alle KI-bezogenen Anforderungen serverseitig erfüllt und testbar
- Modellwechsel ohne App-Update (nur Function neu ausrollen)
- Die spätere Ausbaustufe „Mahlzeitvorschlag" (US-14) kann dieselbe Anbindung in einer zweiten Function nutzen

**Nachteile**
- **kostenpflichtiger Dienst:** Ohne hinterlegtes Zahlungsmittel gibt es keine KI-Anbindung, die NFR-01 erfüllt. Abhilfe: Tageslimit, verkleinerte Bilder, Budget-Alarm.
- **Modellwechsel durch Google:** Modelle werden regelmäßig abgekündigt. Bei jedem Wechsel muss die Testserie aus FR-05 wiederholt werden.
- **Bindung an Google** zusätzlich zu ADR-001. Die Function kapselt den Aufruf aber an einer Stelle; ein Anbieterwechsel beträfe nur diese Datei.
- **Etwas längere Antwortzeit** als bei direktem Aufruf (ein Netzwerkschritt mehr, ggf. Kaltstart der Function). Wird gegen NFR-04 gemessen.
