# AI-Einsatz und Reflexion

Dieses Dokument fasst den AI-Einsatz aller Phasen zusammen: [Phase 1 – Anforderungen](#einsatz-0-analyse-der-projektidee), [Phase 2 – Architektur](#phase-2-architektur-und-design), [Phase 3 – Implementierung](#phase-3-implementierung), [Phase 4 – Testen](#phase-4-testen-und-qualitätssicherung) und [Phase 5 – Evaluation](#phase-5-evaluation). Die phasenübergreifende Bewertung steht in [evaluation.md](evaluation.md).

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

---

## Phase 3: Implementierung

In Phase 3 hat eine AI den Prototyp in einer Agent-Sitzung implementiert. Sie hatte Zugriff auf das Repository, eine Linux-Umgebung mit Flutter, Node.js und den Firebase-Emulatoren und durfte auf `main` pushen. Das Team hat Reihenfolge und Regeln festgelegt, offene Fragen entschieden und die Ergebnisse geprüft. Die vier AI-Anwendungsfälle:

| Log | Anwendungsfall | Modell | Ergebnis |
|---|---|---|---|
| [05](ai-log/05-implementierung-codegenerierung.md) | **Codegenerierung** in 6 Arbeitspaketen, `analyzeMeal` in 5 Iterationen | Claude Opus 5.5 (Agent-Sitzung) | App und 2 Cloud Functions; 29 + 42 Unit-Tests, 5 E2E-Skripte mit 87 Prüfungen |
| [06](ai-log/06-code-reviews-und-refactoring.md) | **Code-Review** nach jedem Paket durch eine unabhängige AI-Sitzung | Claude Opus 5.5 (Subagent) | 56 Funde: 48 übernommen, 2 teilweise, 6 nicht übernommen |
| [06](ai-log/06-code-reviews-und-refactoring.md#refactoring) | **Refactoring** | Claude Opus 5.5 (Subagent schlägt vor, Agent setzt um) | 3 Vorschläge + 1 kleiner: 2 + 1 umgesetzt, jeweils mit Änderung; 1 verworfen |
| [07](ai-log/07-fehleranalysen.md) | **Fehleranalyse und -behebung** | Claude Opus 5.5 (Agent-Sitzung) | 6 dokumentierte Fälle, davon 4 Fehler im zuvor von der AI geschriebenen Code |

### Wie wir vorgegangen sind

Aus Phase 1 und 2 wussten wir: Die AI liefert schnell viel, aber nicht automatisch das Richtige. Wir haben deshalb weniger auf gute Prompts für einzelne Code-Stücke gesetzt. Wichtiger waren **Regeln für den Ablauf**:

1. **Kleine Pakete** mit klaren Stories, ein Commit pro getestetem Schritt. Die Git-Historie zeigt so, was wann dazukam.
2. **Die AI testet selbst, und zwar gegen die Akzeptanzkriterien.** Jedes Paket hat ein E2E-Skript, dessen Prüfungen nach den Stories benannt sind (z. B. „Anmeldung mit alten Zugangsdaten schlägt fehl (US-22 AK3)“).
3. **Regression nach jedem Paket:** Alle früheren E2E-Skripte laufen erneut.
4. **Vier-Augen-Prinzip mit zwei AI-Sitzungen:** Der Reviewer sieht nur Code und Anforderungen, nicht die Überlegungen der implementierenden Sitzung. Jeder Fund wird einzeln bewertet und protokolliert.
5. **Abweichungen von der Architektur** werden nicht still gemacht, sondern in [implementation.md](implementation.md#4-abweichungen-von-der-architektur) begründet.

### Beispiel: AI-Code, der korrigiert werden musste

Das deutlichste Beispiel ist der **Offline-Fall beim Speichern** (Review Paket 2, Fund 1). Der erste AI-Entwurf speicherte einen Eintrag so (in der Git-Historie nicht enthalten, weil das Review in Paket 2 vor dem Commit lief):

```dart
// AI-Entwurf (vereinfacht)
await _entries(uid).add(entry.toMap()).timeout(const Duration(seconds: 10));
// Timeout -> Meldung "Speichern fehlgeschlagen"
```

Das sieht korrekt aus und hat jeden normalen Test bestanden. Das Firestore-SDK speichert ohne Internet aber lokal zwischen und sendet **später trotzdem**. Die Person sieht „fehlgeschlagen“, tippt erneut auf Speichern, und nach dem Wiederverbinden stehen zwei Einträge in der Bilanz. Der Endstand:

```dart
// Endstand (entry_repository.dart, vereinfacht)
// 1. Verbindung prüfen: ein kurzer Lesezugriff direkt beim Server
await _db.doc('users/$uid').get(const GetOptions(source: Source.server)).timeout(...);
// 2. feste Dokument-ID je Prüfdialog, set() statt add():
//    ein zweiter Versuch überschreibt denselben Eintrag
await _entries(uid).doc(entryId).set(entry.toMap()).timeout(timeout);
```

Dazu kam eine eigene Meldung „Keine Verbindung. Bitte Internetverbindung prüfen.“ (NFR-08). Beim Testen ohne Netz zeigte sich außerdem, dass Firestore in diesem Fall sofort mit `unavailable` abbricht statt nach dem Timeout. Die erste Fehlerzuordnung der AI war also ebenfalls unvollständig. Weitere Beispiele, darunter eine Regression, die eine AI-Korrektur selbst verursacht hat, stehen in [07](ai-log/07-fehleranalysen.md).

### Unterschiede zwischen AI-Vorschlag und finalem Code

| Bereich | AI-Vorschlag | Finaler Code | Warum |
|---|---|---|---|
| Speichern ohne Internet | `add()` mit Timeout | Verbindungsprüfung, feste ID, `set()` | doppelte Einträge (siehe oben) |
| Profil-Stream | Snapshots aus dem Cache herausfiltern | zusätzlich `includeMetadataChanges: true` | sonst endloser Ladekreis nach erneutem Login ([07](ai-log/07-fehleranalysen.md), Fall 1) |
| Zeilen im Prüfdialog | `ObjectKey(position)` | stabiler `UniqueKey` pro Zeile, seit dem Refactoring in `_Row` | Feld verlor beim Tippen den Fokus |
| `analyzeMeal` | 25 s Zeitlimit, jeder Fehler → zurückbuchen, nur Limit pro Person | 20 s, Fehlerarten unterscheiden, Gesamtlimit | Review-Funde ([05](ai-log/05-implementierung-codegenerierung.md#iterative-entwicklung-von-analyzemeal)) |
| `fromUserText` | Angabe des Modells übernehmen | nur mit Grammzahl im Text | Modell kann sich irren; FR-05 soll nicht am Modell hängen |
| Barcode und Bildauswahl | `final`-Variable im `try` nach `await` | eigene Methode mit `return` im `try` | im Web-Release-Build falsches Ergebnis ([07](ai-log/07-fehleranalysen.md), Fall 3) |
| Konto löschen | Daten → Konto; App 60 s, Function 120 s | Daten → Konto → Daten; App 75 s, Function 60 s | Review Paket 5 |
| Refactoring `callFunction` | Typprüfung auf jede Fehlerklasse | gemeinsame Basisklasse `UserFacingFailure` | Helfer muss die Services nicht kennen |
| Refactoring Prüfdialog | Zeilen per Index löschen | Zeilen über das Objekt löschen | kein veralteter Index aus Closures |

### Reflexion Phase 3

**Wo AI am meisten geholfen hat.** Beim Tempo und bei der Breite. Die AI hat in kurzer Zeit nicht nur App und Functions geschrieben, sondern auch die Testumgebung: eine nachgebaute Lebensmitteldatenbank, eine simulierte Kamera für den Barcode-Test und Skripte, die die App im Browser bedienen. Allein hätten wir für die Testumgebung vermutlich länger gebraucht als für die App.

**Die Reviews waren wieder der wertvollste Teil.** Wie in Phase 1 und 2 hat die *prüfende* AI mehr Qualität gebracht als die *erzeugende*. 48 von 56 Funden waren berechtigt. Der schwerste (doppelte Einträge offline) war ein Fehler, den weder die implementierende AI noch wir beim Lesen gesehen hätten, weil er nur durch das Zusammenspiel mit dem Firestore-SDK entsteht.

**Tests müssen gegen die Anforderungen laufen, nicht gegen den Code.** Die AI-Unit-Tests haben den Code bestätigt, den dieselbe AI geschrieben hatte. Fehler wie der endlose Ladekreis, das verlorene Eingabefeld oder die falsche Button-Beschriftung fanden erst die E2E-Tests, die die App wie eine Person bedienen und nach Akzeptanzkriterien prüfen. Ein Unit-Test der AI war sogar selbst falsch ([07](ai-log/07-fehleranalysen.md), Fall 6).

**AI-Korrekturen erzeugen neue Fehler.** Eine richtige Korrektur aus dem Review (Cache-Filter) hat an anderer Stelle einen Fehler verursacht. Ohne Regressionstests wäre das erst bei der Vorführung aufgefallen.

**Was wir nicht übernommen haben.** Sechs Review-Vorschläge und ein Refactoring-Vorschlag waren technisch richtig, passten aber nicht zum Projekt. Sie waren zu aufwendig für den Nutzen, hätten den MVP erweitert oder ließen sich ohne Gerät nicht testen. Das zu entscheiden konnte die AI nicht allein. Bei mehreren Funden hat sie die Entscheidung ausdrücklich offen gelassen.

**Grenzen unseres Vorgehens.**
- Implementierung und Review liefen mit demselben Modell, nur in getrennten Sitzungen. Gleiche blinde Flecken sind möglich.
- Die echte KI (Gemini) ist noch nicht angebunden getestet, weil das Firebase-Projekt fehlt. Der Demo-Modus zeigt den Ablauf, aber nicht die Erkennungsqualität.
- Getestet wurde fast nur im Browser, nicht auf einem Android-Gerät.
- Die Ursache des Compiler-Problems ist nicht bewiesen, nur umgangen.

**Fazit.** Mit AI ist ein vollständiger, getesteter Prototyp in kurzer Zeit entstanden. Die AI hat dabei regelmäßig Code geschrieben, der plausibel aussah und trotzdem falsch war. Gefunden haben wir diese Fehler durch Ablaufregeln: kleine Schritte, Tests gegen die Akzeptanzkriterien, Regression, unabhängige Reviews mit einzeln begründeten Entscheidungen. Ohne diese Regeln wäre der Prototyp genauso schnell fertig gewesen, aber mit den oben beschriebenen Fehlern.

---

## Phase 4: Testen und Qualitätssicherung

In Phase 4 hat eine AI in einer Agent-Sitzung mit Zugriff auf Repository und Firebase-Emulatoren Tests geschrieben, Fehler analysiert und behoben. Zwei Prüfschritte liefen bewusst in **eigenen, unabhängigen AI-Sitzungen**. Ergebnisse, Metriken und Fehler stehen in [testing.md](testing.md).

| Log | Anwendungsfall | Modell | Ergebnis |
|---|---|---|---|
| [08](ai-log/08-testfallgenerierung.md) | **Testfälle aus den Anforderungen generieren** (Black-Box: nur Anforderungsdokumente, kein Code) | Claude Opus 5.5 (Subagent) | 60 Testfälle und 13 Unklarheiten; Großteil in Integrations- und Widget-Tests übernommen; 7 fehlerhafte oder unbrauchbare Ergebnisse |
| [09](ai-log/09-code-review-phase4.md) | **Systematischer Code-Review** in fünf Kategorien | Claude Opus 5.5 (Subagent) | 14 Funde: 5 behoben, 2 teilweise, 4 offene Punkte, 3 begründet nicht übernommen |
| – | **Testcode, Fehleranalyse und Behebung** | Claude Opus 5.5 (Agent-Sitzung) | 24 Integrationstests, 18 neue App-Tests, 1 neuer und 1 korrigierter Unit-Test; 7 Fehler und 1 Testmangel behoben |

### Wie wir vorgegangen sind

Die Aufgabenstellung warnt davor, dass AI-generierte Tests „dieselben falschen Annahmen wie der AI-generierte Code“ reproduzieren. Code und Unit-Tests aus Phase 3 stammen großteils von derselben AI. Wir haben deshalb drei Gegenmittel eingesetzt:

1. **Testfälle ohne Codekenntnis.** Die testfallgenerierende AI durfte nur die Anforderungen lesen. Ihre Testfälle prüfen also, was gefordert ist, nicht, was der Code tut.
2. **Review in eigener Sitzung.** Wie in Phase 3, diesmal mit dem ausdrücklichen Auftrag, das Zusammenspiel App ↔ Security Rules ↔ Functions zu prüfen.
3. **Die Tests selbst testen.** Ein Mutationstest baut absichtlich Fehler ein und prüft, ob die Tests sie finden.

Jeden Fehler haben wir erst mit einem roten Test nachgewiesen und dann behoben.

### Was die AI beigetragen hat

- **Den schwersten Fehler der Phase (B-1).** Die App speichert eine Wiederholung auf dieselbe Eintrags-ID, die Security Rules erlaubten aber nur das Anlegen. Gefunden hat das der Review, weil wir im Prompt ausdrücklich nach Wiederholungen gefragt hatten. Die Unit-Tests konnten den Fehler nicht finden, und die Security Rules hatte bis dahin kein einziger Test geprüft.
- **Sicherheitstestfälle,** die wir selbst kaum geschrieben hätten: Zusatzfelder wie `isAdmin`, gefälschte Zeitstempel, das Zurücksetzen des eigenen KI-Zählers, gleichzeitige Anfragen am Limit.
- **Eine Lücke in der Umsetzung:** Die Mindestlänge des Passworts prüft nur die App (Testfall TF-02).

### Fehlerhafte AI-Ergebnisse

- **Rechenfehler in einem erwarteten Testergebnis** (TF-48: 712 − 33 = 647 statt 679). Übernommen hätte der Test korrekten Code als falsch gemeldet. Das ist der Grund, warum wir jeden erwarteten Wert selbst nachrechnen.
- **Erfundene Implementierung** (TF-44: eine Verkleinerungsfunktion, die es nicht gibt) und **Beispieldaten aus unserer Doku als echte Testdaten** (TF-55).
- **Falsche Faktenbehauptung** über das HTTP-Mapping von Firebase-Fehlercodes (Unklarheit 12).
- **Ein AI-Unit-Test aus Phase 3, der seinen Grenzwert nicht prüfte** (B-8). Er rechnete mit derselben Konstante wie der Code, hätte also einen falschen Wert nie bemerkt. Gefunden hat das weder ein Review noch die AI selbst, sondern der Mutationstest.
- **Ein Werkzeug, das falsche Zahlen lieferte:** Das Mutationstest-Werkzeug Stryker meldete mit vitest 5 für die am besten getestete Datei 0 % erkannte Fehler. Ein einziger von Hand eingebauter Fehler zeigte, dass das Werkzeug falsch lag, nicht die Tests. Wir haben es durch ein eigenes, nachvollziehbares Skript ersetzt.

### Reflexion Phase 4

**Unabhängigkeit ist wichtiger als Menge.** Die wertvollsten Ergebnisse kamen aus den Schritten, die vom Code getrennt waren: Black-Box-Testfälle, Review in eigener Sitzung, Mutationstest. Die 29 + 42 Unit-Tests aus Phase 3 hatten 100 % Abdeckung der Kernlogik und haben trotzdem B-1, B-3 und B-8 nicht gefunden.

**Die AI prüft gut, rechnet und behauptet aber nicht zuverlässig.** Bei Sicherheitsfällen und Grenzwerten war die AI stark. Bei konkreten Zahlen (TF-48), bei Fakten über Plattformen (Unklarheit 12) und bei Angaben über ihre eigene Ausgabe („58 Testfälle“, tatsächlich 60) war sie es nicht. Deshalb steht in diesem Projekt kein Wert aus einer AI-Ausgabe ungeprüft in einem Test.

**Ein Review ist kein Qualitätsnachweis.** Alle 14 Review-Funde waren berechtigt. Trotzdem hat der Review drei Probleme übersehen, die andere Prüfungen gefunden haben. Eines davon hat er sogar ausdrücklich als „geprüft, kein Problem“ eingestuft (die Meldung bei 503 von Open Food Facts). Erst die Kombination mehrerer unabhängiger Prüfungen ergibt ein belastbares Bild.

**Der manuelle Test bleibt nötig.** Den Fehler B-2 (503 von Open Food Facts) hat keine AI und kein automatisierter Test gefunden, sondern die Bedienung der echten App mit dem echten Dienst. Auch die Einrichtungsprobleme unter Windows (Java 25, Ladezeit der Functions) sind nur auf einem echten Rechner aufgefallen.

**Grenzen.**
- Alle AI-Schritte liefen mit derselben Modellfamilie, wenn auch in getrennten Sitzungen.
- Die echte KI, Android und das Offline-Verhalten sind weiterhin nicht automatisiert getestet (testing.md, Abschnitt 1.3 und 9).

---

## Phase 5: Evaluation

Die Aufgabenstellung erlaubt AI zur Strukturierung und Analyse, die Bewertung selbst muss vom Team kommen. So haben wir die Arbeit aufgeteilt:

| Was | Wer | Wie geprüft |
|---|---|---|
| Messwerte sammeln (Commits, Codeumfang, Testzahlen, Review-Funde aus allen Logs) | AI (Claude Opus 5.5, Agent-Sitzung) | Zahlen stammen aus Git, Testläufen und den Logs, nicht aus der Erinnerung der AI |
| Gliederung von evaluation.md nach der Aufgabenstellung, Entwürfe der Abschnitte | AI | vom Team gelesen und angepasst |
| Eigenanteil am Code, eigener Eindruck („überrascht wie schnell und fehlerfrei“, „trotz grüner Tests noch selbst testen“) | **Team** | – |
| Zeitschätzungen | AI-Vorschlag auf unsere Bitte, vom Team geprüft | ausdrücklich als Schätzung gekennzeichnet |
| Probe der Live-Demo mit Screenshots | AI (Browser-Automatisierung) | fand 2 Probleme, die kein Test gefunden hatte ([demo.md](demo.md#stolperfallen-und-plan-b)) |

**Ein Punkt, den wir bewusst festhalten:** Unser erster Eindruck, die AI habe „fehlerfrei“ programmiert, wird von den Messwerten widerlegt ([evaluation.md 7.3](evaluation.md#73-subjektiver-eindruck-und-gemessenes-ergebnis)). Hätten wir die Evaluation nur aus dem Gedächtnis geschrieben, wäre sie zu positiv ausgefallen. Das ist zugleich ein Argument dafür, die Protokolle von Anfang an so ausführlich zu führen, wie wir es getan haben.

