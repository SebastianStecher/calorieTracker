# AI-Einsatz 5: Implementierung in Arbeitspaketen (Codegenerierung)

- **Zeitraum:** Dezember 2026
- **Modell:** Claude Opus 5.5 (Claude, Agent-Sitzung mit Zugriff auf das Repository, eine Linux-Umgebung mit Flutter, Node.js und Firebase-Emulatoren sowie Push-Rechten auf `main`)
- **Zweck:** Den Prototyp nach der Architektur aus Phase 2 implementieren. Die AI schreibt Code und Tests, das Team legt Reihenfolge, Umfang und Regeln fest und entscheidet bei offenen Fragen.

## Auftrag an die AI

Zu Beginn haben wir der AI die Aufgabenstellung von Phase 3 und den Hinweis gegeben: *„Bei Fragen bitte vorher mit mir besprechen und wir erarbeiten uns die Lösung gemeinsam.“* Die AI hat daraufhin einen Plan mit Arbeitspaketen vorgeschlagen, den wir übernommen haben:

| Paket | Inhalt |
|---|---|
| 0 | Projektstruktur, Emulatoren, App-Grundgerüst |
| 1 | Registrierung, Login, Kalorienziel (US-01, US-02) |
| 2 | Suche, Eintrag speichern, Tagesbilanz (US-08, US-06, US-12) |
| 3 | Barcode (US-09) |
| 4 | `analyzeMeal` iterativ, Foto und Text in der App, Prüfdialog (US-03, US-04, US-06) |
| 5 | Konto löschen (US-22) |
| 6 | Refactoring, Dokumentation |

Paket 0 haben wir noch gemeinsam am eigenen Rechner gestartet (VS Code, Emulatoren, erster Start in Chrome). Danach kam die Anweisung, die den restlichen Ablauf bestimmt hat (wörtlich):

```
ich möchte nicht alles selber testen nach jedem arbeitspaket. mach das selber
und arbeite arbeitspaket für paket selber durch teste nach jedem paket und wenn
es erfolgreich ist pushe es auch auf git denn es muss in kleinen schritten
erarbeitet werden. arbeite auch mit sub agents wenn du willst und es sinn macht
```

Auf die Rückfrage der AI, wie sie ohne unseren Rechner testen soll, haben wir in der Agent-Umgebung die nötigen Domains freigegeben (Paketquellen von Flutter und Firebase, Open Food Facts). Damit konnte die AI App und Emulatoren selbst bauen, starten und im Browser bedienen.

## Ablauf je Paket

Für jedes Paket lief derselbe Ablauf. Die AI hat ihn selbst vorgeschlagen, wir haben ihn so freigegeben:

1. Code und Unit-Tests schreiben, `flutter analyze` bzw. `tsc` ohne Befund.
2. Web-App im Release-Modus bauen und mit einem **E2E-Skript** im Browser bedienen (Playwright). Das Skript prüft die Akzeptanzkriterien der Stories und schaut direkt in die Emulator-Datenbank. Beispiel aus Paket 5: *„Datenbank: keine Datensätze zur Nutzer-ID (US-22 AK2)“*.
3. **Alle** E2E-Skripte der früheren Pakete erneut ausführen (Regression).
4. Commit und Push auf `main`, ein Commit pro getestetem Schritt.
5. **Code-Review durch eine zweite, unabhängige AI-Sitzung** (Subagent), siehe [06](06-code-reviews-und-refactoring.md). Korrekturen einarbeiten, wieder ab Schritt 1.

Testhilfen, die nicht ins Repository gehören, hat die AI außerhalb des Repositorys angelegt: das E2E-Skript, eine nachgebaute Open-Food-Facts-Schnittstelle mit festen Testprodukten und eine simulierte Kamera, die ein Barcode-Bild als Video liefert.

## Iterative Entwicklung von `analyzeMeal`

Die komplexeste Funktion haben wir nicht in einem Schritt schreiben lassen. Stattdessen gab es fünf Iterationen, jeweils mit eigenem Commit, eigenen Tests und einer Prüfung im Functions-Emulator:

| Iteration | Auftrag an die AI | Geprüft durch |
|---|---|---|
| 1 | Grundgerüst: Login, Eingabe mit zod prüfen, Demo-KI | Emulator: 401 ohne Login, Grammangaben aus dem Text |
| 2 | KI-Antwort gegen ein Schema prüfen (FR-04) | Unit-Tests mit absichtlich falschen KI-Antworten |
| 3 | Tageslimit 30 (NFR-03), Wiener Zeit | 30. Aufruf ok, 31. → 429; App kann Zähler nicht ändern (403) |
| 4 | Vertex AI anbinden (ADR-002) | simulierter Client; im Demo-Projekt Rückfall auf Demo mit Warnung |
| 5 | Härtung nach Review (10 Funde) | 35 Tests; Emulator: Text als JPEG getarnt → 400 |

**Unterschied zwischen erstem Entwurf und Endstand (Auswahl):**

| Erster AI-Entwurf | Endstand | Auslöser |
|---|---|---|
| jeder Fehler der KI → `unavailable`, Versuch wird zurückgebucht | nur vorübergehende Fehler (Netz, 429, 5xx) werden zurückgebucht; Fehlkonfiguration → `internal` mit Log | Review analyzeMeal, Fund 4 |
| Zeitlimit der KI 25 s | 20 s, sonst reicht die 30-s-Grenze der App nicht | Review, Fund 3 |
| Bild nur als String geprüft | echtes Base64, Dateisignatur muss zum `mimeType` passen | Review, Fund 5 |
| `fromUserText` so übernommen, wie die KI es meldet | nur, wenn die Grammzahl wirklich im Text steht | Review, Fund 7 |
| ohne `AI_MODE` stiller Demo-Modus | außerhalb des Emulators Pflichtangabe | Review, Fund 2 |
| Limit nur pro Person | zusätzlich Gesamtlimit für alle Konten | Review, Fund 1 |

## Was die AI ohne Rückfrage entschieden hat und was nicht

Die AI hat Implementierungsdetails selbst entschieden (Dateistruktur, Namen, Fehlertexte, Testaufbau). Sie hat bei Entscheidungen nachgefragt, die über die Architektur hinausgehen. Beispiele: ob `main` direkt beschrieben werden darf (ja, ein Commit pro getestetem Schritt), wie ohne unseren Rechner getestet wird (Domains freigeben) und wann eine Abweichung von der Architektur nötig ist. Alle Abweichungen stehen in [implementation.md, Abschnitt 4](../implementation.md#4-abweichungen-von-der-architektur).
