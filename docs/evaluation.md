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
