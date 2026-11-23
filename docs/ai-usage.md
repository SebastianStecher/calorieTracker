# AI-Einsatz und Reflexion

Dieses Dokument fasst den AI-Einsatz beider Phasen zusammen: [Phase 1 – Anforderungen](#einsatz-0-analyse-der-projektidee) und [Phase 2 – Architektur](#phase-2-architektur-und-design).

AI wurde in Phase 1 an vier Stellen eingesetzt. Zwei davon sind die vorgeschriebenen, unterschiedlichen Anwendungen im Requirements Engineering (Generierung und Prüfung). Prompts und unveränderte Ausgaben liegen im Ordner [ai-log](ai-log/), damit nachvollziehbar ist, was von der AI stammt und was vom Team.

| # | Zweck | Modell | Ergebnis | Log |
|---|---|---|---|---|
| 0 | Projektidee analysieren, Risiken finden | Claude Opus 5.5 (claude.ai) | Risikoliste, die wir für Anforderungen und MVP genutzt haben | – (Gesprächsnotizen) |
| 1 | **User Stories generieren** | Claude Opus 5.5 (claude.ai) | 19 Stories: 17 übernommen bzw. überarbeitet, 2 gestrichen; 2 eigene ergänzt | [01](ai-log/01-user-stories-generierung.md) |
| 2 | **Anforderungen auf Widersprüche, Lücken, Unklarheiten prüfen** | Claude Opus 5.5 (Claude, Agent-Sitzung) | 14 Funde: 10 übernommen, 2 teilweise, 2 verworfen | [02](ai-log/02-anforderungen-pruefen.md) |
| 3 | Unterstützung beim Ausformulieren von requirements.md, mvp.md und dieses Dokuments | Claude Opus 5.5 | Textentwürfe auf Basis der Team-Entscheidungen; vom Team gelesen und angepasst | – |

## Einsatz 0: Analyse der Projektidee

Bevor User Stories entstanden, haben wir die grobe Idee („Kalorien-App mit KI") mit einer AI durchgesprochen. Die AI hat dabei vor allem Fragen gestellt und Risiken benannt. Übernommen haben wir:

- **Scope-Warnung:** Die Idee besteht eigentlich aus vier Feature-Blöcken (KI-Erfassung, KI-Vorschlag, Datenbank mit eigenen Lebensmitteln, Basisfunktionen). Nicht alles kann Must sein.
- **Testbarkeit:** „KI erkennt richtig" ist nicht prüfbar. Prüfbar ist, dass der Nutzer jeden Wert vor dem Speichern korrigieren kann. Daraus wurde US-06 die zentrale Must-Story.
- **Rechnen statt Schätzen:** Beim Mahlzeitvorschlag wählt die KI nur Lebensmittel und Mengen, die App rechnet die kcal. Erst dadurch wird ein Kriterium wie „±50 kcal" überhaupt messbar.
- **Backend nötig** (API-Schlüssel darf nicht in die App), **Kosten pro Bild**, **Datenschutz** bei Fotos und Ernährungsdaten. Daraus wurden NFR-01 bis NFR-03.

Die Festlegung der **Zielgruppe** (Personen, die schon tracken, keine Einsteiger) und die Idee, gewogene Mengen per Text einzubringen, kamen vom Team.

## Einsatz 1: User Stories generieren

**Prompt (Kurzfassung, vollständig im Log):** Rolle Requirements Engineer; Produktidee mit den vier Kernfunktionen, Zielgruppe und Rahmen (3 Personen, ein Semester); Vorgaben zu Format, IDs, Prioritätsvorschlag und 2–4 überprüfbaren Akzeptanzkriterien pro Must-Story.

**Ergebnis:** 19 sauber formatierte User Stories, davon 8 als Must.

**Was gut war:**
- Vollständige Abdeckung der genannten Funktionen und sinnvolle Gliederung. Als Ausgangspunkt hat das viel Zeit gespart.
- Einige Kriterien waren direkt brauchbar (z. B. US-06: „Erst nach Bestätigung wird der Eintrag gespeichert").

**Was wir korrigieren mussten:**
- **Zu viele Musts.** Die AI hat praktisch jede Funktion, die im Prompt vorkam, als Must eingestuft, auch den Mahlzeitvorschlag. Sie kann nicht beurteilen, was für *unseren* Kernanwendungsfall unverzichtbar ist. Mit dem Weglass-Test haben wir auf 7 Musts reduziert. Zwei Stories haben wir danach bewusst wieder auf Must gesetzt (Barcode wegen der Zielgruppe, Konto löschen wegen DSGVO), jeweils mit eigener Begründung. Das ist der Unterschied zur AI-Priorisierung: Auch unsere Ausnahmen sind begründet, nicht bloß übernommen.
- **Nicht prüfbare Kriterien,** obwohl im Prompt ausdrücklich „überprüfbar" verlangt war: „nahe am offenen Budget" (US-14), „verständliche Meldung" (US-03).
- **Versteckte Widersprüche:** Öffentliche Lebensmittel standen als Could in US-11, gleichzeitig aber in den Must-Kriterien von US-08 und in der Should-Story US-10.
- **Scope Creep:** Gewichtsverlauf und Erinnerungen (US-17, US-18) wurden ohne Bezug zum Problem ergänzt, als „weitere Ideen".
- **Lücken:** Gespeicherte Einträge löschen und das Verhalten bei Ausfall des KI-Dienstes fehlten.

Die Entscheidung zu jeder einzelnen Story steht im Log unter „Bewertung durch das Team".

## Einsatz 2: Anforderungen prüfen

**Prompt (Kurzfassung):** Rolle kritischer Reviewer; Eingabe README und erste vollständige Fassung von requirements.md; Prüfung auf Widersprüche, Lücken, Unklarheiten und Priorisierung; pro Fund betroffene IDs, Vorschlag und Schweregrad; ausdrücklich „Erfinde keine Probleme".

**Ergebnis:** 14 Funde.

**Übernommen (Auswahl der wichtigsten):**
- **Begriff „Tag" widerspricht US-13** (Nachtragen unmöglich, wenn ein Eintrag immer zum Speichertag gehört). Diesen Fehler hatten wir beim Schreiben selbst eingebaut und nicht bemerkt.
- **Must-Kriterien hängen an einem nicht-deterministischen Modell.** Ein Testlauf von US-04 kann zufällig bestehen oder scheitern. Wir haben in FR-05 eine Testserie mit Schwelle festgelegt (5 Testfälle × 10 Durchläufe, mind. 9 bestanden). Das ist für uns die wichtigste Erkenntnis aus Phase 1, weil sie direkt beeinflusst, wie wir in Phase 2 testen.
- **„Häufig gegessen" ist für KI-Positionen nicht definierbar,** weil diese keine Datenbank-ID haben. Gelöst durch eine eigene Begriffsdefinition und ein neues Kriterium in US-06 (KI-Position durch Datenbankeintrag ersetzen).
- **Einheitenproblem g/ml** in US-04, fehlende Story zu „Konto löschen", Must-Stories mit Verweisen auf Should-Stories.

**Verworfen bzw. nur teilweise übernommen:**
- **Fund 11 (zwei Zeitgrenzen 15 s / 30 s):** Kein Widerspruch, sondern Zielwert und harte Grenze. Die AI hat hier Formulierung und Inhalt verwechselt; wir haben nur die Formulierung geschärft.
- **Fund 12 (Passwort zurücksetzen):** Berechtigt, aber für einen Prototyp mit Testnutzern nicht nötig → Won't.
- **Fund 13 (Barrierefreiheit, Offline):** Typischer Vollständigkeits-Vorschlag. Offline haben wir als *Nicht*-Unterstützung festgeschrieben (NFR-08), Barrierefreiheit verworfen.
- **Fund 14 (Grenzen 800–6000 kcal):** Grenzen bewusst beibehalten, Begründung ergänzt.

## Reflexion

**Wo AI geholfen hat.** Am meisten beim *Prüfen*, nicht beim *Erzeugen*. Die generierten Stories hätten wir mit etwas mehr Zeit auch selbst geschrieben. Die Prüfung hat aber Fehler gefunden, die über mehrere Abschnitte verteilt sind (Begriffe ↔ Stories ↔ FR) und beim Schreiben einzelner Abschnitte nicht auffallen. Der Hinweis auf den Nicht-Determinismus des Modells hat außerdem unser Testverständnis für Phase 2 verändert.

**Wo AI nicht helfen konnte.** Alle Entscheidungen, die vom Ziel des Produkts abhängen, mussten wir treffen:
- welche Zielgruppe wir bedienen (und welche nicht),
- was der Kernanwendungsfall ist und damit, was Must ist,
- ob der Mahlzeitvorschlag Must oder Should ist ([mvp.md](mvp.md#entscheidung-mahlzeitvorschlag)),
- welche Prüf-Funde relevant sind. Etwa ein Drittel der Review-Vorschläge hätte das Dokument größer, aber nicht besser gemacht.

**Muster, die uns aufgefallen sind.**
1. Die AI priorisiert nach *Erwähnung im Prompt*, nicht nach *Bedeutung für das Problem*. Was im Prompt steht, wird eher Must.
2. Die AI ergänzt gerne Funktionen, die „typisch" für die Produktkategorie sind (Gewicht, Erinnerungen), statt bei unserem Problem zu bleiben.
3. Auch wenn der Prompt „überprüfbar" verlangt, entstehen weiche Formulierungen. Akzeptanzkriterien müssen einzeln gegengelesen werden.
4. Beim Review schlägt die AI eher zu viel als zu wenig vor. Der Hinweis „Erfinde keine Probleme" hat geholfen, aber nicht alle Scheinprobleme verhindert (Fund 11).

**Grenzen unseres Vorgehens.** Generierung und Prüfung liefen mit derselben Modellfamilie. Ein anderes Modell hätte womöglich andere blinde Flecken gefunden. Außerdem kann die AI fachlich falsche Aussagen sehr überzeugend formulieren. Wir haben deshalb jede übernommene Änderung einzeln begründet (siehe Bewertungstabellen in den Logs), statt Vorschläge gesammelt zu übernehmen.

**Fazit.** AI kann Anforderungen erzeugen und prüfen, aber nicht entscheiden, was unser Produkt sein soll. Den größten Wert hatte sie als kritischer zweiter Blick auf bereits durchdachte Anforderungen. Verantwortlich für die Anforderungen ist das Team.

---

## Phase 2: Architektur und Design

In Phase 2 wurde AI an vier Stellen eingesetzt. Die beiden Haupteinsätze entsprechen den Punkten 2 und 8 der Aufgabenstellung: Architekturvorschläge erzeugen und die Architektur kritisch prüfen.

| Log | Zweck | Modell | Ergebnis |
|---|---|---|---|
| [03](ai-log/03-architekturvorschlaege.md) | **Bestandsaufnahme, Architekturvarianten, Empfehlung** | Claude Opus 5.5 (Agent-Sitzung mit Repository-Zugriff und Websuche) | 2 Varianten verglichen; Variante A (Firebase) vom Team gewählt; 1 Vorschlag (Firebase AI Logic) von der AI selbst verworfen |
| [04](ai-log/04-architektur-pruefen.md) | **Kritische Prüfung der fertigen Architektur** | Claude Opus 5.5 (Agent-Sitzung) | 12 Funde: 6 übernommen, 2 teilweise, 4 verworfen |
| – | Recherche aktueller Preise und Nutzungsbedingungen | Claude Opus 5.5 mit Websuche | Quellen in [hosting.md](hosting.md); Ergebnis: kein KI-Gratistarif erfüllt NFR-01 |
| – | Ausformulieren von architecture.md, hosting.md, ADRs und Erstellen der Mermaid-Diagramme | Claude Opus 5.5 | Entwürfe auf Basis der Team-Entscheidungen |

### Wie wir vorgegangen sind

Aus Phase 1 hatten wir gelernt, dass eine AI ohne Kontext „typische" Lösungen vorschlägt. Deshalb haben wir den Phase-2-Prompt so geschrieben, dass die AI:

1. **zuerst unsere Dokumente liest** und eine Bestandsaufnahme liefert, ohne etwas zu ändern,
2. **Rückfragen stellt**, bevor sie Vorschläge macht,
3. zwischen **bestehenden Entscheidungen, Vorschlägen und Teamentscheidungen** unterscheidet (in architecture.md als [Phase 1], [Team], [Annahme] markiert),
4. **keine Microservices, kein Kubernetes** und keine Erweiterung des MVP vorschlägt.

### Was die AI beigetragen hat

- **Ein Konflikt, den wir nicht gesehen hatten:** Unsere Vorgabe „alles gratis" ist mit unserer eigenen NFR-01 (kein Training mit API-Daten) beim KI-Dienst nicht vereinbar. Die AI hat das durch Recherche der aktuellen Nutzungsbedingungen herausgefunden. Ohne diesen Hinweis hätten wir wahrscheinlich das Gratis-Kontingent der Gemini API genutzt.
- **Eine Unschärfe in unseren eigenen Anforderungen:** NFR-01 sagt „speichern", nicht „verarbeiten". Die AI hat das als offene Frage gestellt statt es stillschweigend auszulegen.
- **Fehler an den Schnittstellen zwischen Entscheidungen** (Prüfung, ai-log/04): Zeitzone des Tageslimits, Offline-Zwischenspeicher von Firestore im Widerspruch zu NFR-08.

### Was wir nicht übernommen haben und warum

| Vorschlag | Warum nicht |
|---|---|
| Variante B (eigenes REST-Backend) | zu viel Eigenbau für ein Semester; Gratis-Hosting verletzt NFR-04 |
| Firebase AI Logic (KI direkt aus der App) | Tageslimit (NFR-03) und Schema-Prüfung (FR-04) wären nicht geschützt |
| Firebase App Check | braucht Verteilung über Google Play; unser Prototyp wird als APK verteilt |
| Mindestinstanzen gegen Kaltstarts | laufende Kosten |
| Fotos zur Fehleranalyse speichern | widerspricht NFR-01 |
| Cache/Proxy für Open Food Facts | Mehraufwand ohne Nutzen; würde das Such-Limit sogar verschärfen |
| CI/CD-Pipeline, Crashlytics | für einen Prototyp nicht nötig; nur automatisierte Rules-Tests als Ziel für Phase 3 |

### Reflexion Phase 2

**Unterschied zu Phase 1.** In Phase 1 hat die AI vor allem *zu viel* erzeugt (zu viele Musts, Scope Creep), und unsere Arbeit bestand im Streichen. In Phase 2 war die AI deutlich zurückhaltender, weil der Prompt das ausdrücklich verlangt hat und weil sie unsere Phase-1-Dokumente als Rahmen hatte. Gute Anforderungen aus Phase 1 haben also die Qualität der AI-Vorschläge in Phase 2 direkt verbessert.

**Wo wir aufpassen mussten.** Die AI hat Rückfragen gestellt und dann eine Empfehlung gegeben, die wir mit „passt" übernommen haben. Das war in diesem Fall begründet: Die Empfehlung passt zu Teamerfahrung, Zeitrahmen und allen NFRs. Es zeigt aber, wie stark eine AI eine Entscheidung lenken kann, wenn sie Fragen *und* Antworten vorgibt. Deshalb haben wir die Entscheidungen in ADRs mit Alternativen dokumentiert und die fertige Architektur in einem eigenen Schritt kritisch prüfen lassen.

**Aktualität.** Preise und Nutzungsbedingungen von Cloud- und KI-Diensten ändern sich laufend (2026 z. B. zwei Preiserhöhungen bei Hetzner, häufige Wechsel der Gemini-Modelle). Ohne Websuche hätte die AI veraltete Angaben aus ihrem Trainingsstand geliefert. Wir haben deshalb alle Preise mit Quelle und Datum versehen und Schätzungen gekennzeichnet.

**Grenzen.** Wie in Phase 1 liefen Vorschlag und Prüfung mit demselben Modell. Bei der Prüfung hat die AI auch Fehler in ihren eigenen Texten gefunden (z. B. Fund 7, ein Widerspruch zwischen Text und Tabelle). Grundsätzliche Denkfehler würde ein zweites, unabhängiges Modell aber eher entdecken.

