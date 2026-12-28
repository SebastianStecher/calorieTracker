# Evaluation: Projektergebnis und AI-Einsatz (Phase 5)

Dieses Dokument bewertet, was aus dem KI-Kalorientracker geworden ist und welche Rolle AI dabei gespielt hat, über alle Phasen von den Anforderungen bis zum Testen. Grundlage sind die Projektdokumente, die Git-Historie und die AI-Protokolle in [ai-log/](ai-log/).

**Wie die Angaben zu lesen sind.** Wir unterscheiden durchgehend drei Arten von Aussagen:

| Kennzeichnung | Bedeutung | Beispiel |
|---|---|---|
| **[gemessen]** | aus Git, Testläufen oder Protokollen zählbar und nachprüfbar | 114 automatisierte Tests, 56 Review-Funde in Phase 3 |
| **[Schätzung]** | begründete Annahme, nicht gemessen | Zeitaufwand ohne AI |
| **[Einschätzung]** | unsere subjektive Bewertung als Team | „Die App fühlte sich fertig an“ |

Eine wichtige Einschränkung vorweg: Wir haben während des Projekts **keine Zeiterfassung** geführt. Alle Aussagen zu Stunden sind deshalb Schätzungen (Abschnitt 6). Das ist einer unserer eigenen Fehler (siehe Lessons Learned).

## 1. Projektbewertung: Was wurde erreicht?

### 1.1 Ziel und Kernanwendungsfall

Ziel war eine App, mit der Personen, die bereits Kalorien zählen, eine Mahlzeit per Foto **und** exakten Textangaben („150 g Reis gewogen“) in einem Schritt erfassen und vor dem Speichern vollständig korrigieren können ([README](../README.md#projektziel), [mvp.md](mvp.md#kernanwendungsfall)).

**[gemessen]** Der Kernanwendungsfall lässt sich vollständig durchspielen: registrieren → Ziel → Foto und Text → Prüfdialog mit Korrektur → Speichern → Tagesbilanz, dazu Suche, Barcode und Konto löschen. Nachweis: manueller Systemtest am 20.12.2026 ([testing.md 3.5](testing.md#35-manueller-systemtest)) und der automatisierte Durchlauf IT-3 über alle Backend-Komponenten.

### 1.2 Geplanter und erreichter MVP-Umfang

| Bereich | Geplant (Phase 1) | Erreicht | Status |
|---|---|---|---|
| Must-Stories | 9 (US-01, 02, 03, 04, 06, 08, 09, 12, 22) | alle 9 umgesetzt, jede Must-Story mit Tests ([testing.md 4](testing.md#4-rückverfolgbarkeit-anforderung--tests)) | ✅ |
| Should-Stories | 6 (u. a. Eintrag bearbeiten, Mahlzeitvorschlag, nur Text) | keine | ❌ bewusst nicht begonnen |
| Could-Stories | 4 | keine | ❌ wie geplant |
| KI-Analyse | Gemini über Vertex AI in Frankfurt | implementiert, aber **nur im Demo-Modus gelaufen** (kein Cloud-Projekt) | ⚠️ |
| Plattform (NFR-07) | Android ab Version 10, mind. 2 Geräte | entwickelt und getestet als Web-App in Chrome; Android-Projekt eingerichtet, **nie auf einem Gerät** gelaufen | ⚠️ |
| Testserie FR-05 | 5 Testfälle × 10 Durchläufe mit echter KI | nicht durchgeführt (braucht echte KI) | ❌ |
| NFR-08 (offline) | Hinweis statt Fehler ohne Verbindung | beim Speichern erfüllt; Startseite zeigt ohne Verbindung einen endlosen Ladekreis | ⚠️ offen |
| Übrige NFRs | NFR-01 bis NFR-06 | umgesetzt und geprüft, soweit ohne echte KI möglich (NFR-04 Antwortzeit nur mit Demo-KI) | ✅ / ⚠️ |

**Unsere Bewertung.** Nach den drei Kriterien, die wir selbst in [mvp.md „Wann ist das MVP fertig?“](mvp.md#wann-ist-das-mvp-fertig) festgelegt haben, ist das MVP **formal nicht vollständig erreicht**:

1. „Demo-Szenario auf einem Android-Gerät“: nein, nur im Browser.
2. „Alle Akzeptanzkriterien der 9 Must-Stories inkl. Testserie FR-05“: alle Kriterien bis auf FR-05.
3. „Prüfungen aller NFRs bestanden“: nein, NFR-04 und NFR-07 nicht geprüft, NFR-08 teilweise.

Funktional ist der Umfang vollständig. Was fehlt, hängt fast vollständig an **zwei Entscheidungen**: kein kostenpflichtiges Cloud-Projekt anzulegen (Phase 2: „alles gratis“) und im Browser statt auf einem Gerät zu entwickeln (Phase 3, wegen der automatisierten Tests). Beides war für die Entwicklung sinnvoll. Die Folgen für die Abnahme haben wir aber zu spät eingeplant (Lessons Learned, L5).

### 1.3 Umfang des Ergebnisses [gemessen]

| | Umfang |
|---|---|
| App (Flutter, `app/lib`) | 2.906 Zeilen Dart |
| Cloud Functions (`functions/src`, ohne Tests) | 634 Zeilen TypeScript |
| Security Rules | 61 Zeilen |
| Tests | 587 Zeilen (App) + 1.088 Zeilen (Functions, inkl. Integrationstests und Mutationstest-Skript) |
| Automatisierte Tests | 114, alle bestanden (43 Unit Functions, 47 Unit/Widget App, 24 Integration) |
| Mutationstest | 15 von 15 eingebauten Fehlern erkannt |
| Dokumentation | ca. 3.500 Zeilen Markdown in `docs/` und README |
| Commits | 23 auf `main`, davon 18 in Phase 3 mit kleinen Schritten |

## 2. Verwendete AI-Werkzeuge und Modelle

| Werkzeug | Modell | Einsatz | Phasen |
|---|---|---|---|
| Claude (Chat in claude.ai) | Claude Opus 5.5 | Projektidee analysieren, User Stories generieren | 1 |
| Claude, Agent-Sitzung mit Repository-Zugriff | Claude Opus 5.5 | Anforderungen prüfen, Architekturvarianten mit Websuche, Architektur prüfen, Texte und Diagramme entwerfen | 1, 2 |
| Claude, Agent-Sitzung mit Linux-Umgebung, Flutter, Node.js, Firebase-Emulatoren, Browser-Automatisierung (Playwright) und Push-Rechten | Claude Opus 5.5 | Code und Tests schreiben, App bauen und im Browser testen, Fehler analysieren, committen und pushen | 3, 4 |
| Subagent (eigene Sitzung ohne Verlauf der Arbeitssitzung) | Claude Opus 5.5 | Code-Reviews, Refactoring-Vorschläge, Black-Box-Testfälle | 3, 4 |
| Claude, Agent-Sitzung | Claude Opus 5.5 | Struktur dieser Evaluation, Sammeln der Messwerte, Entwurf von Demo-Drehbuch und Folien | 5 |
| *im Produkt:* Gemini über Vertex AI | Gemini 2.5 Flash | Mahlzeit aus Foto und Text erkennen | angebunden, aber nur im Demo-Modus gelaufen |

**Auffällig [gemessen]:** Wir haben im ganzen Projekt **nur eine Modellfamilie** verwendet, auch für alle Prüfungen. Auf die Folgen gehen wir in Abschnitt 7 ein.

**Kosten.** Im Projekt sind keine nutzungsabhängigen Cloud-Kosten entstanden: Firebase lief nur in den lokalen Emulatoren, die Produkt-KI nur im Demo-Modus. Die AI-Werkzeuge liefen über das Claude-Abo des Teams. Pro Anfrage haben wir dafür nichts gemessen.

## 3. Intensität der AI-Nutzung: Wer hat was gemacht?

| Phase | Was die AI gemacht hat | Was das Team gemacht hat | Anteil AI am Ergebnis-Text bzw. -Code |
|---|---|---|---|
| 1 Anforderungen | User Stories erzeugt, Anforderungen geprüft (14 Funde), Texte ausformuliert | Zielgruppe, Kernanwendungsfall, Priorisierung (AI-Vorschlag 8 Musts → Weglass-Test 7 → mit Begründung 9), jeden Fund einzeln entschieden | Text großteils AI-Entwurf, **Inhalte vom Team entschieden** |
| 2 Architektur | 2 Varianten verglichen, Preise recherchiert, geprüft (12 Funde), ADRs und Diagramme entworfen | Variante gewählt, Rückfragen beantwortet, Funde entschieden | wie Phase 1 |
| 3 Implementierung | gesamten Code, Unit- und E2E-Tests, Testumgebung geschrieben; selbst getestet, committet, gepusht; 6 Reviews in eigener Sitzung | Paket 0 gemeinsam am eigenen Rechner eingerichtet; Arbeitsplan freigegeben; Regeln vorgegeben (testen, kleine Commits); bei Rückfragen entschieden; Ergebnis angeschaut | Code **nahezu 100 % AI** [gemessen: 18 von 18 Commits nach Paket 0 von der AI] |
| 4 Testen | Testfälle (Black-Box), Integrationstests, Mutationstest, Review, Fehlerbehebungen | **manueller Systemtest** (fand Fehler B-2), Bewertung jedes Fundes, kleine Anpassungen nach eigenem Geschmack | Code und Tests nahezu 100 % AI, alle 4 Commits mit AI als Co-Autor |
| 5 Evaluation | Messwerte gesammelt, Struktur und Entwürfe | eigene Einschätzung, Zeitangaben, Bewertung, Präsentation und Demo | Entwurf AI, Bewertung Team |

**Ehrlich zusammengefasst:** Selbst programmiert haben wir nur kleine Anpassungen. Unsere Arbeit bestand im **Steuern** (Plan, Regeln, Reihenfolge), im **Entscheiden** (Priorität, Architektur, welche Review-Funde wir übernehmen) und im **Prüfen** (Ergebnisse lesen, App selbst bedienen). Das hat Folgen für Wartbarkeit und Verständnis des Codes, die wir in Abschnitt 7 bewerten.

## 4. Analyse von vier wesentlichen AI-Interaktionen

### 4.1 Auswahl

Wir haben aus jeder Phase mit AI-Arbeit die Interaktion gewählt, die das Ergebnis am stärksten beeinflusst hat. Dabei sollten sowohl gelungene als auch problematische Ergebnisse vertreten sein:

| # | Interaktion | Phase | Warum ausgewählt | Ergebnis |
|---|---|---|---|---|
| I-1 | User Stories generieren | 1 | erste AI-Interaktion, legt den Umfang des ganzen Projekts fest | **problematisch:** brauchbares Format, falsche Prioritäten |
| I-2 | Architekturvarianten mit Recherche | 2 | wichtigste technische Entscheidung des Projekts | **erfolgreich:** fand einen Konflikt, den wir übersehen hatten |
| I-3 | Implementierung in Arbeitspaketen durch einen AI-Agenten | 3 | größter AI-Anteil am Projekt; fast der gesamte Code | **gemischt:** schnell und lauffähig, aber mit versteckten Fehlern |
| I-4 | Testfälle aus den Anforderungen generieren | 4 | Prüfung des AI-Codes durch AI, also genau die Stelle, an der sich Fehler verdoppeln können | **gemischt:** wertvolle Sicherheitsfälle, aber Rechenfehler und erfundene Details |

### 4.2 I-1: User Stories generieren (Phase 1)

| Aspekt | |
|---|---|
| **Context** | Aus der groben Produktidee erste User Stories mit Prioritäten und Akzeptanzkriterien erstellen |
| **Tool & Model** | Claude (claude.ai), Claude Opus 5.5 |
| **Prompt** | Rolle Requirements Engineer; Produktidee mit vier Kernfunktionen, Zielgruppe, Rahmen „3 Studierende, ein Semester“; Format „Als … möchte ich …“, IDs, Prioritätsvorschlag, „für Must-Stories 2–4 überprüfbare Akzeptanzkriterien“ (wörtlich in [ai-log/01](ai-log/01-user-stories-generierung.md#prompt)) |
| **Result** | 19 sauber formatierte Stories, 8 davon als Must |
| **Evaluation** | **Format und Vollständigkeit gut, Priorisierung unbrauchbar.** Die AI hat jede Funktion, die im Prompt stand, als Must eingestuft, auch den Mahlzeitvorschlag. Trotz der ausdrücklichen Forderung „überprüfbar“ waren Kriterien weich formuliert („nahe am offenen Budget“). Sie hat zwei Funktionen ohne Bezug zum Problem ergänzt (Gewichtsverlauf, Erinnerungen) und Widersprüche eingebaut (öffentliche Lebensmittel zugleich Could und in einem Must-Kriterium). |
| **Human Intervention** | Weglass-Test für jede Story: 8 → 7 Musts. Danach haben wir Barcode (Zielgruppe) und Konto löschen (DSGVO) mit eigener Begründung auf Must gesetzt. 2 Stories gestrichen, 2 ergänzt, Kriterien umformuliert. In einer zweiten AI-Interaktion (Review) fanden sich 14 weitere Funde, davon 10 übernommen. |
| **Lessons Learned** | Die AI priorisiert nach **Erwähnung im Prompt**, nicht nach **Bedeutung für das Problem**. Beim nächsten Mal würden wir Kernproblem und Kernanwendungsfall zuerst selbst festlegen und erst dann Stories generieren lassen, mit der Anweisung „höchstens N Musts“. |

### 4.3 I-2: Architekturvarianten mit Recherche (Phase 2)

| Aspekt | |
|---|---|
| **Context** | Architektur für App, Backend, Datenbank und KI-Dienst finden, die zu Team, Zeitrahmen und NFRs passt |
| **Tool & Model** | Claude Agent-Sitzung mit Lesezugriff auf das Repository und Websuche, Claude Opus 5.5 |
| **Prompt** | vom Team geschriebener Phase-2-Prompt: zuerst alle Phase-1-Dokumente lesen und eine Bestandsaufnahme liefern, **dann stoppen und Rückfragen stellen**; erst danach Varianten vorschlagen; ausdrücklich keine Microservices, kein Kubernetes, keine Erweiterung des MVP ([ai-log/03](ai-log/03-architekturvorschlaege.md)) |
| **Result** | Bestandsaufnahme mit 2 echten Unklarheiten in unseren Anforderungen und 5 Rückfragen; danach 2 Varianten (Firebase / eigenes REST-Backend) mit Vergleich und Empfehlung |
| **Evaluation** | **Erfolgreich.** Die AI hat einen Konflikt gefunden, den wir übersehen hatten: Unsere Vorgabe „alles gratis“ ist mit NFR-01 (kein Training mit unseren Daten) beim KI-Dienst nicht vereinbar, weil der Gratis-Tarif der Gemini API Daten zum Training verwenden darf. Das hat sie durch Recherche der aktuellen Nutzungsbedingungen belegt, nicht aus dem Trainingswissen behauptet. Sie hat außerdem selbst eine eigene Idee verworfen (Firebase AI Logic), weil damit das Tageslimit nicht geschützt wäre. |
| **Human Intervention** | Variante gewählt, Rückfragen beantwortet, Preise mit Quelle und Datum versehen. In einer zweiten Interaktion (Architektur-Review) fanden sich 12 Funde, davon 6 übernommen. Unsere Antwort auf die Empfehlung war allerdings nur „passt mach das“. |
| **Lessons Learned** | Der Prompt mit **Stopp nach der Bestandsaufnahme** hat sich gelohnt: Die Rückfragen haben unsere eigenen Unschärfen sichtbar gemacht. Kritisch sehen wir, wie stark die AI die Entscheidung gelenkt hat. Sie hat die Fragen gestellt *und* die Antwort empfohlen. Die Empfehlung war begründet, aber wir haben keine Variante selbst durchgerechnet. Nächstes Mal: eigene Bewertungskriterien gewichten, **bevor** die AI eine Empfehlung abgibt. |

### 4.4 I-3: Implementierung durch einen AI-Agenten (Phase 3)

| Aspekt | |
|---|---|
| **Context** | Den Prototyp mit allen 9 Must-Stories nach der Architektur implementieren, in kleinen, nachvollziehbaren Schritten |
| **Tool & Model** | Claude Agent-Sitzung mit Linux-Umgebung (Flutter, Node.js, Firebase-Emulatoren, Browser-Automatisierung) und Push-Rechten auf `main`, Claude Opus 5.5; Reviews als Subagent |
| **Prompt** | Aufgabenstellung von Phase 3 plus die Anweisung (wörtlich): *„mach das selber und arbeite arbeitspaket für paket selber durch teste nach jedem paket und wenn es erfolgreich ist pushe es auch auf git denn es muss in kleinen schritten erarbeitet werden. arbeite auch mit sub agents wenn du willst und es sinn macht“* ([ai-log/05](ai-log/05-implementierung-codegenerierung.md)) |
| **Result** | App und 2 Cloud Functions mit allen Must-Stories in 18 Commits; 29 + 42 Unit-Tests; 5 E2E-Skripte mit 87 Prüfungen; dazu eine Testumgebung (nachgebaute Lebensmitteldatenbank, simulierte Kamera) |
| **Evaluation** | **Lauffähig und schnell, aber nicht fehlerfrei.** [gemessen] Die AI-Reviews fanden im fertigen Code jedes Pakets weitere Probleme, insgesamt 56 Funde, davon 48 berechtigt und übernommen. Der schwerste: Ohne Internet konnten doppelte Einträge entstehen. Eine AI-Korrektur verursachte selbst einen neuen Fehler (endloser Ladekreis nach erneutem Login), den nur der Regressionstest fand ([ai-log/07](ai-log/07-fehleranalysen.md), Fall 1). In Phase 4 fanden unabhängige Prüfungen dann **noch 7 Fehler und 1 Testmangel** im Code aus Phase 3, darunter B-1: Erneutes Speichern wurde von den Security Rules abgelehnt. |
| **Human Intervention** | Paket 0 gemeinsam eingerichtet, Arbeitsplan und Regeln vorgegeben, Rückfragen entschieden (z. B. direkt auf `main` pushen, Domains für die Tests freigeben). Code haben wir praktisch nicht geändert. |
| **Lessons Learned** | Die Qualität kam **nicht aus der Codegenerierung, sondern aus den Regeln**: Tests gegen Akzeptanzkriterien, Regression nach jedem Paket, Review in eigener Sitzung. Was diese Regeln nicht abgedeckt haben (Security Rules, Zusammenspiel der Komponenten), blieb bis Phase 4 fehlerhaft. Nächstes Mal: Integrationstests der Rules **ab dem ersten Paket**, und nach jedem Paket bedient ein Mensch die App selbst. |

### 4.5 I-4: Testfälle aus den Anforderungen generieren (Phase 4)

| Aspekt | |
|---|---|
| **Context** | Unabhängig vom Code Testfälle finden, damit AI-Tests nicht dieselben falschen Annahmen wie der AI-Code wiederholen |
| **Tool & Model** | Subagent (eigene Sitzung ohne Verlauf), Claude Opus 5.5 |
| **Prompt** | Rolle Testdesigner (Black-Box); *„Lies AUSSCHLIESSLICH diese Dateien und keinen Quellcode“* (requirements.md, mvp.md, Teile von architecture.md); positive, negative, Grenzwert- und Sicherheitsfälle; Tabelle mit erwarteter Testebene; danach Unklarheiten in den Anforderungen ([ai-log/08](ai-log/08-testfallgenerierung.md#prompt-wörtlich)) |
| **Result** | 60 Testfälle und 13 Unklarheiten |
| **Evaluation** | **Gemischt.** Stark bei Sicherheit und Grenzwerten: Zusatzfelder wie `isAdmin`, gefälschte Zeitstempel, eigenen KI-Zähler zurücksetzen. Viele davon wurden zu den Integrationstests der Security Rules, die es vorher gar nicht gab. Dazu eine echte Lücke: Die Passwortlänge prüft nur die App. **7 Ergebnisse waren aber fehlerhaft oder unbrauchbar**, unter anderem: <br>• **Rechenfehler:** TF-48 erwartet 712 − 33 = 647, richtig ist 679. <br>• **erfundene Implementierung:** eine Verkleinerungsfunktion, die es nicht gibt (TF-44). <br>• **Beispieldaten aus unserer Doku als echtes Produkt:** TF-55. <br>• **falsche Faktenbehauptung** über Firebase-Fehlercodes. <br>• Die Angabe zur eigenen Ausgabe stimmte nicht: „58 Testfälle“, tatsächlich 60. |
| **Human Intervention** | Jeden erwarteten Wert selbst nachgerechnet, unbrauchbare Fälle verworfen, Fälle an die echte Implementierung angepasst; manueller Systemtest zusätzlich |
| **Lessons Learned** | AI eignet sich gut, um **Testideen** zu finden, aber nicht, um **erwartete Werte** zu liefern. Ein ungeprüft übernommener Wert hätte korrekten Code als fehlerhaft gemeldet, und im schlimmsten Fall hätten wir den Code an den falschen Test angepasst. |

## 5. Vergleich: erfolgreiche und problematische AI-Ergebnisse

| | Erfolgreich | Problematisch |
|---|---|---|
| **Beispiele** | Konflikt gratis ↔ Datenschutz (I-2); Reviews in allen Phasen (Phase 3: 48 von 56 Funden berechtigt, Phase 4: alle 14); Sicherheitstestfälle (I-4); Fehler B-1, den nur der Review fand | Priorisierung (I-1); plausibler, aber falscher Code (I-3: doppelte Einträge, B-1 bis B-8); Rechenfehler und erfundene Details (I-4); Test, der seine Grenze aus derselben Konstante wie der Code berechnete (B-8) |
| **Art der Aufgabe** | **Prüfen**, **Suchen**, **Recherchieren mit Quelle**: Die AI muss etwas Vorhandenes kritisch lesen oder belegen | **Entscheiden**, **Gewichten**, **exakte Werte liefern**, **über das Zusammenspiel mehrerer Teile urteilen**, die sie gerade nicht sieht |
| **Kontext** | klar begrenzt, mit unseren Dokumenten als Maßstab | breit oder ohne Maßstab („priorisiere“) bzw. ohne den Teil des Systems, an dem der Fehler entsteht |
| **Wie wir es erkannt haben** | Ergebnis ließ sich an Quelle, Test oder Code überprüfen | erst durch eine **zweite, unabhängige Prüfung**: Review, Mutationstest, Regressionstest oder manueller Test |
| **Auffällig** | Die AI hat ihre eigenen Vorschläge mehrfach selbst verworfen (Firebase AI Logic, Mixin beim Refactoring) | Problematische Ergebnisse sahen genauso überzeugend aus wie gute. Am Text allein war der Unterschied **nicht** erkennbar. |

**Unsere Schlussfolgerung daraus:** Der Unterschied liegt weniger zwischen „guter“ und „schlechter“ AI als zwischen Aufgaben. Wo das Ergebnis gegen etwas Vorhandenes geprüft werden kann, war die AI stark. Wo sie selbst den Maßstab setzen musste, waren wir als Team unverzichtbar.

## 6. Produktivität: Hat AI Zeit gespart?

### 6.1 Zeitaufwand

Wir haben keine Zeiterfassung geführt. Die folgenden Zahlen sind deshalb **[Schätzungen]**. Die Ausgangswerte hat auf unsere Bitte die AI vorgeschlagen, auf Basis des gemessenen Codeumfangs und typischer Werte für Studierende. Wir haben sie mit unserer Erinnerung abgeglichen. Die Spalte „ohne AI“ schätzt, wie lange derselbe Umfang ohne AI gedauert hätte.

| Phase | Aufwand Team mit AI [Schätzung] | ohne AI für denselben Umfang [Schätzung] | Grundlage der Schätzung |
|---|---|---|---|
| 1 Anforderungen | ca. 15 h | ca. 25 h | Stories hätten wir selbst schreiben können; Prüfen und Kürzen der AI-Vorschläge hat einen Teil der Ersparnis wieder aufgebraucht |
| 2 Architektur | ca. 15 h | ca. 30 h | Recherche von Preisen und Nutzungsbedingungen, ADRs und Diagramme hätten deutlich länger gedauert |
| 3 Implementierung | ca. 12 h | ca. 130–200 h | rund 3.500 Zeilen Produktivcode und 1.700 Zeilen Testcode **[gemessen]**, bei angenommen 25–40 Zeilen pro Stunde inkl. Einarbeitung und Fehlersuche |
| 4 Testen | ca. 10 h | ca. 40–60 h | Integrationstests mit Emulatoren und Mutationstest kannten wir vorher nicht |
| 5 Evaluation | ca. 12 h | ca. 20 h | Messwerte sammeln und Struktur; die Bewertung selbst kann AI nicht abnehmen |
| **Summe** | **ca. 65 h** | **ca. 245–335 h** | |

**Was diese Zahlen nicht aussagen.**
- **Ohne AI hätten wir nicht denselben Umfang gebaut.** Realistisch hätten wir den Umfang gekürzt, etwa ohne Barcode, ohne Mutationstest, ohne E2E-Tests im Browser und mit weniger Dokumentation. Der Vergleich „gleicher Umfang“ überschätzt deshalb die Ersparnis.
- Der Wert „ohne AI“ für Phase 3 ist am unsichersten. Er beruht auf einer angenommenen Zeilenrate, nicht auf einer Messung.
- **[gemessen]** belegbar ist nur die Kalenderzeit: Phase 3 wurde innerhalb von zwei Kalendertagen umgesetzt (17.–18.12., laut Git), Phase 4 in wenigen Tagen (Systemtest am 20.12., Commits in der Nacht auf den 21.12.).

### 6.2 Versteckte Kosten

Schnellere Codegenerierung hat einen Teil der Ersparnis wieder aufgezehrt. Diese Aufwände stecken in unseren Schätzungen oben:

| Aufwand | Umfang |
|---|---|
| **Prüfen und Entscheiden** | **[gemessen]** rund 170 einzelne AI-Vorschläge mussten wir bewerten: 14 + 12 Review-Funde (Phase 1, 2), 56 (Phase 3), 14 (Phase 4), 60 Testfälle und 13 Unklarheiten (Phase 4). Jeder Fund ist in den Logs mit Entscheidung dokumentiert. |
| **Lesen** | Die AI erzeugt viel Text: rund 3.500 Zeilen Dokumentation **[gemessen]**. Diese mussten wir lesen, um sie in der Präsentation verteidigen zu können. |
| **Einrichtung** | Probleme an der Schnittstelle zum eigenen Rechner: Projekt als ZIP statt per Git geladen, PowerShell-Syntax (`&&`), Java 25 für die Emulatoren, Ladezeit der Functions unter Windows. Freischalten der Domains, damit die AI testen kann. |
| **Prompting** | Der Phase-2-Prompt war mehrere Seiten lang. Den Ablauf für Phase 3 (Pakete, Tests, Commits) zu klären, hat ebenfalls Zeit gekostet. |
| **Korrekturschleifen** | Review → Korrektur → Regression → erneutes Review, nach jedem Paket. Diese Arbeit hat großteils die AI gemacht, die Entscheidungen aber wir. |

**[Einschätzung]** Unterm Strich hat AI in diesem Projekt **sehr viel Zeit gespart, am meisten bei Implementierung und Tests, am wenigsten bei den Anforderungen**. Dort war Nachdenken der eigentliche Aufwand, nicht Schreiben.

## 7. Qualität

### 7.1 Code und Tests

| Kriterium | Beobachtung | Art |
|---|---|---|
| Korrektheit | Lauffähig, alle Must-Stories erfüllt. Trotzdem fanden unabhängige Prüfungen 48 (Phase 3) + 7 (Phase 4) berechtigte Fehler und Mängel im AI-Code, ohne die kleineren Funde aus den E2E-Tests | [gemessen] |
| Statische Analyse | 0 Fehler, 0 Warnungen (`flutter analyze`, `tsc`) | [gemessen] |
| Testabdeckung | Functions 62 % (Unit), App 48 % der geladenen Dateien, geschätzt 25–30 % der ganzen App | [gemessen] / [Schätzung] |
| Aussagekraft der Tests | Mutationstest 15/15. Vorher hatte ein AI-Test seine Grenze aus derselben Konstante wie der Code berechnet (B-8) und hätte einen falschen Grenzwert nicht bemerkt | [gemessen] |
| Wartbarkeit | klare Schichten, Kernlogik ohne Firebase-Abhängigkeit testbar, ein Refactoring mit AI nach Phase 3. Viele Kommentare verweisen auf Anforderungen („US-04 AK4“) | [Einschätzung] |
| Verständlichkeit für uns | Wir haben den Code nicht selbst geschrieben. Wir können den Aufbau erklären, aber nicht jede Zeile | [Einschätzung] |

**Abdeckung ist nicht Qualität [gemessen].** `analyzeMealCore.ts` hatte schon in Phase 3 100 % Zeilenabdeckung und enthielt trotzdem den Grenzwertfehler B-3. Die AI-Unit-Tests haben vor allem bestätigt, was die AI programmiert hatte.

### 7.2 Architektur

**[Einschätzung]** Die AI hat sich weitgehend an die Architektur gehalten und **Abweichungen nicht still gemacht**: 12 Abweichungen sind mit Grund dokumentiert ([implementation.md 4](implementation.md#4-abweichungen-von-der-architektur)), etwa Demo-Modus, Gesamtlimit und strengere Rules. Die Architektur selbst hat aber eine Lücke nicht verhindert: App und Security Rules wurden getrennt entworfen und getestet. Der schwerste Fehler (B-1) lag genau dazwischen.

### 7.3 Subjektiver Eindruck und gemessenes Ergebnis

Hier unterscheiden sich unser Gefühl und die Messwerte am deutlichsten:

| Unser Eindruck [Einschätzung] | Was die Messwerte zeigen [gemessen] |
|---|---|
| „Überrascht, wie schnell und **fehlerfrei** programmiert und auch Versionskontrolle betrieben wird.“ | **Schnell:** stimmt. **Saubere Versionskontrolle:** stimmt, 18 kleine Commits mit nachvollziehbaren Beschreibungen. **Fehlerfrei:** stimmt nicht. Die Fehler waren für uns nur unsichtbar, weil die AI sie in derselben Sitzung selbst gefunden und behoben hat (Review → Fix), bevor wir das Ergebnis gesehen haben. Ein Teil blieb bis Phase 4 unentdeckt (B-1 bis B-8). |
| „Gestört hat uns: Beim Testen waren alle Tests positiv, aber an der App gab es für den persönlichen Geschmack trotzdem noch Dinge anzupassen. Man muss die App also immer noch selbst testen.“ | Bestätigt: Fehler B-2 (Open Food Facts meldet 503) hat **kein** automatisierter Test und **kein** AI-Review gefunden, sondern der manuelle Systemtest. Der Review hatte genau diese Stelle sogar als „geprüft, kein Problem“ eingestuft. Auch die Darstellung des Prüfdialogs haben wir nach dem Ausprobieren noch angepasst (Commit `4b08dd1`). |

Die Probe der Live-Demo am 28.12. hat das noch einmal bestätigt. Bei 114 grünen Tests fielen zwei Dinge erst beim echten Durchspielen auf:
- Open Food Facts lieferte bei rund jeder zweiten Suche einen Fehler 503.
- In einem Release-Build verbindet sich die Anmeldung nach dem Neuladen der Seite nicht mehr mit dem lokalen Emulator. Löschen und erneutes Anmelden scheitern dann. Das liegt am Firebase-Plugin, nicht an unserem Code, und betrifft nur den lokalen Betrieb ([demo.md](demo.md#stolperfallen-und-plan-b)).

Keiner unserer Tests lädt die Seite neu, und keiner spricht mit dem echten Open Food Facts.

Das ist für uns eine der wichtigsten Erkenntnisse: **Der Eindruck von Qualität kam vor allem daher, dass wir die Fehler nicht gesehen haben.** Grüne Tests prüfen, was jemand vorher als Anforderung formuliert hat. Ob die App angenehm zu bedienen ist, prüfen sie nicht.

## 8. Risiken und Grenzen der AI-Nutzung

| Risiko / Grenze | Beobachtet in diesem Projekt | Folge |
|---|---|---|
| **Plausibel, aber falsch** | doppelte Einträge offline, B-1, Rechenfehler TF-48 | Fehler sind am Text nicht erkennbar, nur durch unabhängige Prüfung |
| **Halluzinationen** | erfundene Funktion (TF-44), falsche Aussage zu Firebase-Fehlercodes, Doku-Beispiel als echtes Produkt (TF-55), falsche Selbstauskunft („58 Testfälle“) | jeden Fakt, Wert und jede Zahl aus einer AI-Ausgabe prüfen |
| **Tests mit denselben Annahmen wie der Code** | B-8: Test und Code teilten die Konstante | Tests müssen Werte aus der **Anforderung** prüfen; Mutationstest als Kontrolle |
| **Gleiche blinde Flecken** | alle Prüfungen mit derselben Modellfamilie | Ein anderes Modell oder ein Mensch hätte womöglich andere Fehler gefunden |
| **Lenkung von Entscheidungen** | Phase 2: AI stellt Fragen und empfiehlt die Antwort; wir übernehmen mit „passt“ | Gefahr, dass die AI unbemerkt entscheidet; Gegenmittel ADRs mit Alternativen |
| **Verständnisschuld** | Code nahezu 100 % AI | Wartung, Fehlersuche ohne AI und Verteidigung der Lösung werden schwerer. Für ein Studienprojekt ist das ein echtes Risiko für das Lernziel. |
| **Autonomie mit Schreibrechten** | der Agent hat direkt auf `main` gepusht | Bei uns durch Tests vor jedem Push abgesichert; in einem echten Projekt wären Pull Requests mit menschlicher Freigabe angebracht |
| **Aktualität** | Preise und Nutzungsbedingungen ändern sich laufend; Werkzeug-Versionen (Java 25, Flutter 3.47) | ohne Websuche veraltete Antworten; Einrichtungsprobleme fallen erst auf dem echten Rechner auf |
| **Daten an Dritte** | Projektcode und -dokumente liefen über einen externen AI-Dienst | für ein Studienprojekt unkritisch; bei Firmencode oder echten Nutzerdaten nicht ohne Prüfung |
| **Was AI nicht kann** | Zielgruppe, Kernanwendungsfall, Must/Should, „gefällt uns die App?“ | blieb vollständig beim Team |

## 9. Mensch und AI: Wer kann was?

| Gut durch AI unterstützt | Menschliche Entscheidung bleibt entscheidend |
|---|---|
| Entwürfe erzeugen (Stories, Texte, Diagramme, Code) | **Was** gebaut wird: Zielgruppe, Problem, Prioritäten |
| Vorhandenes kritisch prüfen (Reviews, Widersprüche in Dokumenten) | **Welche** Review-Funde relevant sind; etwa ein Drittel der Vorschläge in Phase 1 hätte die Dokumente nur größer gemacht |
| Recherche **mit Quelle** (Preise, Nutzungsbedingungen) | Abwägung zwischen Kosten, Datenschutz und Aufwand |
| Testideen, besonders Sicherheit und Grenzwerte | **Erwartete Werte** prüfen und nachrechnen |
| Wiederholbare Abläufe: bauen, testen, committen | **Regeln** für diesen Ablauf festlegen |
| Fehlerursachen eingrenzen (z. B. Release-Build-Problem) | entscheiden, wann eine Umgehung reicht und die Ursache nicht mehr gesucht wird |
| | Die App **selbst benutzen** und beurteilen, ob sie gut ist |

## 10. Lessons Learned und Verbesserungen

| # | Erkenntnis | Belegt durch | Was wir beim nächsten Projekt anders machen |
|---|---|---|---|
| L1 | Die AI ist als **Prüferin** wertvoller als als Erzeugerin | Phase 1–4: Reviews fanden in jeder Phase Fehler, die sonst niemand gesehen hätte | Für jeden AI-Entwurf einen Review in **eigener Sitzung** einplanen, idealerweise mit einem **anderen Modell** |
| L2 | Qualität kommt aus dem **Ablauf**, nicht aus dem Prompt | I-3: kleine Pakete, Tests, Regression, Reviews | Ablaufregeln vor dem ersten Code festlegen und der AI mitgeben |
| L3 | Tests müssen die **Anforderung** prüfen, nicht den Code | B-8, Mutationstest | Erwartete Werte aus der Anforderung in den Test schreiben; Mutationstest früh statt erst in Phase 4 |
| L4 | Fehler sitzen **zwischen** den Komponenten | B-1 (App ↔ Rules), B-4 (Function ↔ App) | Integrationstests mit Emulatoren und Rules-Tests ab dem ersten Paket |
| L5 | „Funktioniert lokal“ ist nicht „fertig“ | MVP-Kriterien formal nicht erreicht (Android, echte KI, FR-05) | Abnahmekriterien zu Beginn jeder Phase prüfen; früh ein Testgerät und ein günstiges Cloud-Projekt mit Budgetgrenze einplanen |
| L6 | Grüne Tests ersetzen **nicht** die eigene Benutzung | B-2, eigene Anpassungen nach Geschmack, Probe der Live-Demo (Abschnitt 7.3) | Nach jedem Paket die App selbst 10 Minuten bedienen, nicht nur Testergebnisse lesen |
| L7 | AI-Zahlen und -Fakten sind **unzuverlässig** | TF-48, TF-44, Selbstauskunft „58“ | Keine Zahl aus einer AI-Ausgabe ungeprüft übernehmen |
| L8 | Wer nicht programmiert, versteht weniger | Verständnisschuld (Abschnitt 8) | Pro Paket mindestens einen zentralen Teil selbst schreiben oder den AI-Code in einem Walkthrough erklären lassen und nachfragen |
| L9 | Ohne Messung keine belastbare Aussage zur Produktivität | Abschnitt 6: nur Schätzungen | Zeiterfassung pro Phase von Anfang an, getrennt nach Prompten, Prüfen, Korrigieren |
| L10 | Die AI lenkt, wenn man sie lässt | I-2: „passt mach das“ | Eigene Kriterien gewichten, **bevor** die AI empfiehlt; Entscheidungen begründet dokumentieren (ADR) |

### Wann AI sinnvoll ist und wann nicht

**[Einschätzung, auf Basis dieses einen Projekts]**

- **Sinnvoll:** wenn das Ergebnis gegen etwas Vorhandenes geprüft werden kann, also Anforderungen, Tests, Quellen oder Code. Und wenn ein Ablauf sicherstellt, dass es auch wirklich geprüft wird. Dann ist AI deutlich schneller als wir, und Fehler werden gefunden.
- **Nicht sinnvoll:** wo AI selbst den Maßstab setzen müsste (Priorität, Produktentscheidung, „gut genug“), wo exakte Werte ohne Gegenprüfung übernommen würden, oder wo niemand mehr versteht, was gebaut wurde.

Wir verallgemeinern das bewusst nicht: Es ist ein Projekt mit einem Modell, einem Team und einem überschaubaren, gut dokumentierten Umfang. Bei einem großen, gewachsenen Code ohne klare Anforderungen könnten die Ergebnisse ganz anders aussehen.
