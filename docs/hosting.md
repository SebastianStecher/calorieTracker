# Hosting-Vergleich

Dieses Dokument vergleicht, wo das Backend des KI-Kalorientrackers betrieben werden kann. Die Architektur selbst steht in [architecture.md](architecture.md), die Plattform-Entscheidung in [ADR-001](adr/ADR-001-firebase-als-backend-plattform.md).

**Preisstand:** 22.11.2026, recherchiert auf den Seiten der Anbieter bzw. in aktuellen Berichten (Quellen am Ende). Preise ändern sich häufig, besonders 2026 (z. B. zwei Preiserhöhungen bei Hetzner). **Schätzungen sind als solche gekennzeichnet.**

## Anforderungen an das Hosting

| Kriterium | Herkunft |
|---|---|
| Daten und Server in der EU | NFR-01 |
| Keine laufenden Kosten im Prototyp | Teamvorgabe |
| Antwortzeit KI-Analyse in 9 von 10 Fällen < 15 s, also kein „Einschlafen" mit langer Startzeit | NFR-04 |
| Wenig Einrichtungs- und Betriebsaufwand | 3 Personen, 1 Semester |
| Passt zur gewählten Architektur bzw. zu den Alternativen aus architecture.md | ADR-001 |

**Wichtig vorab:** Bei **allen** Optionen kommt der KI-Dienst dazu. Ein KI-Dienst, der NFR-01 erfüllt (kein Training mit API-Daten), ist bei keinem untersuchten Anbieter gratis (siehe [ADR-002](adr/ADR-002-ki-anbindung-gemini-vertex-eu.md)). Ein Zahlungsmittel muss also in jedem Fall hinterlegt werden, nur eben nicht unbedingt beim Hosting-Anbieter.

## Die Optionen im Überblick

| | **1. Firebase / Google Cloud (Blaze)** | **2. Supabase (Free)** | **3. Render (Free)** | **4. Hetzner Cloud (VPS)** |
|---|---|---|---|---|
| **Art** | Backend as a Service + serverlose Functions | Backend as a Service (PostgreSQL) | Plattform für eigene Server (PaaS) | gemieteter virtueller Server |
| **Passt zu** | Variante A (gewählt) | Alternative C aus ADR-001 | Variante B | Variante B |
| **Kosten Prototyp** | 0 € im Gratis-Kontingent | 0 € | 0 € | ab 5,49 €/Monat + 0,50 € IPv4 (exkl. MwSt.) |
| **Gratis-Einstieg** | ja; Zahlungsmittel nötig; Startguthaben 300 $ für berechtigte Konten | ja, ohne Kreditkarte | ja, ohne Kreditkarte | nein |
| **EU-Standort** | ja, `europe-west3` Frankfurt (Login-Daten ausgenommen) | ja, Frankfurt wählbar | ja, Frankfurt | ja, Deutschland/Finnland |
| **Datenschutz** | US-Konzern; Daten in Frankfurt; Login-Daten ohne wählbaren Ort | US-Unternehmen; Daten in Frankfurt | US-Unternehmen; Server in Frankfurt | deutsches Unternehmen, Server in der EU |
| **Einrichtung** | sehr einfach (Konsole + CLI), Team hat Erfahrung | einfach | mittel (Server selbst schreiben, aus Git ausrollen) | aufwendig (Betriebssystem, Updates, HTTPS, Datenbank selbst) |
| **Haupt-Haken** | Zahlungsmittel nötig | Projekt pausiert nach 1 Woche Inaktivität | Dienst schläft nach 15 min ein, Start dauert ca. 1 min; Gratis-Datenbank läuft ab | kostet; voller Betriebsaufwand |

## 1. Firebase / Google Cloud im Blaze-Tarif

**Kosten und Gratis-Kontingent.** Firebase hat zwei Tarife: Spark (gratis, ohne Zahlungsmittel) und Blaze (nutzungsabhängig). Cloud Functions gibt es nur im Blaze-Tarif. Auch dort gilt aber das kostenlose Kontingent; bezahlt wird nur, was darüber hinausgeht. Für uns relevant:

| Dienst | Kostenlos pro Projekt | Unser Bedarf (Schätzung) |
|---|---|---|
| Cloud Firestore | 1 GiB gespeichert, 50.000 Lese-, 20.000 Schreib-, 20.000 Löschvorgänge **pro Tag**, 10 GiB Datenverkehr/Monat | ein Eintrag ≈ 1–2 KB; bei 6 Personen × 10 Einträgen/Tag deutlich unter 1 % des Kontingents |
| Cloud Functions | 2 Mio. Aufrufe pro Monat, dazu Rechenzeit-Kontingent | wenige Hundert bis wenige Tausend Aufrufe/Monat |
| Firebase Authentication (E-Mail/Passwort) | kostenlos | – |
| Ausrollen der Functions | kleine Kosten für gespeicherte Container möglich (Artifact Registry: erste 500 MB kostenlos) | wenige MB |

Für berechtigte Konten gibt es beim Umstieg auf Blaze **300 $ Startguthaben**. Dafür kann man im Google-Cloud-Konto ein Rechnungskonto mit Guthaben anlegen und mit dem Firebase-Projekt verknüpfen. Das Guthaben ist zeitlich befristet (bei Google Cloud üblicherweise 90 Tage; Bedingungen bei Anmeldung prüfen).

**Kostenkontrolle.** Firebase empfiehlt im Blaze-Tarif ausdrücklich **Budget-Alarme** und Ausgabengrenzen (*spend caps*) für Cloud Run functions. Wir richten einen Budget-Alarm bei **5 €** ein. Budget-Alarme melden nur, sie stoppen nicht. Echte Bremsen sind bei uns das Tageslimit von 30 KI-Anfragen (NFR-03) und die Login-Pflicht. Ob Ausgabengrenzen für unser Projekt verfügbar sind, prüfen wir bei der Einrichtung.

**Vorteile:** Datenbank, Functions und KI (Vertex AI) in einem Projekt und in Frankfurt; kein Server zu betreiben; keine Kaltstarts von einer Minute; Team kennt die Plattform.
**Nachteile:** Zahlungsmittel muss hinterlegt werden; Anbieterabhängigkeit; Login-Daten ohne wählbaren Speicherort.

## 2. Supabase (Free)

Supabase ist eine Open-Source-Alternative zu Firebase mit **PostgreSQL**-Datenbank, Login und serverseitigen Funktionen (Edge Functions). Der Gratisplan umfasst 2 aktive Projekte mit je 500 MB Datenbank, 1 GB Dateispeicher, 5 GB Datenverkehr und 50.000 monatlich aktive Nutzer. Ohne Kreditkarte, Region Frankfurt wählbar.

**Haken:** Kostenlose Projekte werden pausiert, wenn sie eine Woche lang zu wenig Datenbankaktivität haben, und bleiben pausiert, bis man sie im Dashboard wieder startet. In vorlesungsfreien Wochen ist das realistisch. Der nächste Tarif (Pro) kostet 25 $ pro Monat.

**Vorteile:** wirklich ohne Zahlungsmittel; SQL-Datenbank (Auswertungen einfacher); Open Source.
**Nachteile:** Pausieren; Team ohne Erfahrung; KI-Dienst muss trotzdem extern bezahlt werden, der Vorteil „ohne Zahlungsmittel" gilt also nur für das Hosting.

## 3. Render (Free)

Render betreibt selbst geschriebene Server (z. B. Python/FastAPI) direkt aus einem Git-Repository, auch in Frankfurt. Der Gratistarif bietet Web-Services und eine PostgreSQL-Datenbank.

**Haken:** Ein kostenloser Web-Service wird nach **15 Minuten ohne Anfragen** heruntergefahren. Der erste Aufruf danach braucht **bis zu einer Minute** zum Starten. Damit wäre NFR-04 (Ergebnis in 9 von 10 Fällen < 15 s) bei einer Testperson, die morgens als Erste fotografiert, regelmäßig verletzt. Die kostenlose Datenbank läuft nach einigen Wochen ab (Quellen nennen 30 bzw. 90 Tage) und wird dann gelöscht. Dauerhaft laufende Instanzen kosten Geld (**Schätzung:** im einstelligen Dollar-Bereich pro Monat).

**Vorteile:** volle Kontrolle über den Code (Variante B); einfaches Ausrollen aus Git.
**Nachteile:** Einschlafen verletzt NFR-04; Datenbank läuft ab; Login und Sicherheit selbst bauen.

## 4. Hetzner Cloud (VPS)

Ein **VPS** (*Virtual Private Server*) ist ein gemieteter virtueller Rechner, auf dem man alles selbst installiert. Hetzner ist ein deutscher Anbieter mit Rechenzentren in Deutschland und Finnland. Seit der Preisanpassung vom 15.06.2026 kostet der kleinste Typ CX23 **5,49 €/Monat**, dazu **0,50 €/Monat** für eine IPv4-Adresse (exkl. MwSt.). Die günstigen „Cost-Optimized"-Typen waren im Herbst 2026 laut Berichten zeitweise gar nicht bestellbar.

**Vorteile:** europäischer Anbieter, Daten nachweislich in der EU; volle Kontrolle; feste, planbare Kosten.
**Nachteile:** nicht gratis; das Team müsste Betriebssystem, Sicherheitsupdates, HTTPS-Zertifikate, Datenbank und Backups selbst betreiben, also genau der Aufwand, den der Prototyp vermeiden soll.

## Kosten des KI-Dienstes (Schätzung)

Unabhängig vom Hosting kostet jede KI-Analyse ein wenig. Die Preise von Gemini auf Vertex AI ändern sich häufig, und Google bietet mehrere Modellgrößen an. Die folgende Rechnung ist deshalb eine **grobe Schätzung** mit einem Modell der mittleren Preisklasse (Gemini 2.5 Flash: 0,30 $ pro 1 Mio. Eingabe-Tokens, 2,50 $ pro 1 Mio. Ausgabe-Tokens). Ein **Token** ist die Abrechnungseinheit des Modells, ungefähr ein Wortteil. Ein Bild zählt bei Vertex AI je nach Modell als einige Hundert bis gut tausend Tokens.

| Annahme pro Analyse | Wert |
|---|---|
| Eingabe (Bild + Prompt + Freitext) | ca. 1.500 Tokens |
| Ausgabe (JSON mit Positionen) | ca. 500 Tokens |
| **Kosten pro Analyse** | 1.500 × 0,30 $/1 Mio. + 500 × 2,50 $/1 Mio. ≈ **0,17 Cent** |

| Szenario | Analysen/Monat | Kosten/Monat (Schätzung) |
|---|---|---|
| Entwicklung (3 Personen, sporadisch) + Testserie FR-05 (50 Läufe) | ca. 300 | ca. 0,50 $ |
| Usability-Test (NFR-05) mit 6 Personen × 10 Analysen/Tag | ca. 1.800 | ca. 3 $ |
| Obergrenze durch Tageslimit (6 Personen × 30/Tag × 30 Tage) | 5.400 | ca. 9 $ |

Mit einem kleineren Modell (Flash-Lite) sinken die Kosten nochmals deutlich. Modelle mit „Denkschritten" (*thinking*) erzeugen zusätzliche Ausgabe-Tokens; diese Funktion wird für die Analyse auf das Minimum gestellt. Solange das Startguthaben gilt, kostet der Prototyp **0 €**. Danach liegen die Kosten in normalen Entwicklungsmonaten bei **unter 1 $**, im Monat des Usability-Tests bei **ca. 3 $**. Selbst die theoretische Obergrenze durch das Tageslimit bleibt unter 10 $; der Budget-Alarm bei 5 € meldet eine solche Entwicklung rechtzeitig.

## Empfehlung

**Option 1: Firebase / Google Cloud im Blaze-Tarif, alles in `europe-west3` (Frankfurt).** **[Team]**

- Sie ist die einzige Option, die **alle** Kriterien gleichzeitig erfüllt: EU-Standort für Ernährungsdaten, 0 € im Prototyp, kein Einschlafen (NFR-04), minimaler Betriebsaufwand, und sie passt zur gewählten Architektur (ADR-001).
- Supabase wäre die beste Alternative, verliert aber wegen fehlender Teamerfahrung und des Pausierens. Sein Hauptvorteil (kein Zahlungsmittel) fällt weg, weil der KI-Dienst ohnehin eines braucht.
- Render und Hetzner passen nur zu einem selbst gebauten Backend (Variante B), das wir verworfen haben. Render verletzt im Gratistarif zusätzlich NFR-04, Hetzner kostet Geld und Betriebsaufwand.

**Einrichtungsschritte:**
1. Google-Cloud-Rechnungskonto anlegen (wenn möglich mit Startguthaben) und mit dem Firebase-Projekt verknüpfen
2. Budget-Alarm bei 5 € einrichten, Benachrichtigung an alle drei Teammitglieder
3. Firestore in `europe-west3` anlegen (lässt sich später **nicht** mehr ändern)
4. Functions mit Region `europe-west3` ausrollen (Standard wäre `us-central1`!)
5. Vertex AI API aktivieren, Modell in `europe-west3` aufrufen

## Quellen

Abgerufen am 22.11.2026.

- Firebase: Tarife und Gratis-Kontingente – https://firebase.google.com/pricing
- Firebase: Pricing plans (Spark/Blaze) – https://firebase.google.com/docs/projects/billing/firebase-pricing-plans
- Firebase: Cloud Functions FAQ (Blaze-Pflicht, Budget-Alarme, Startguthaben) – https://firebase.google.com/docs/functions/faq-and-troubleshooting
- Google Cloud: Firestore Quotas – https://docs.cloud.google.com/firestore/quotas
- Google Cloud: Cloud Run functions Pricing (2 Mio. Aufrufe frei) – https://cloud.google.com/functions/pricing-1stgen
- Google Cloud: Vertex AI Generative AI Pricing – https://cloud.google.com/vertex-ai/generative-ai/pricing
- Firebase AI Logic: Standorte (EU-Regionen für Gemini) – https://firebase.google.com/docs/ai-logic/locations?api=vertex
- Supabase: Pausieren kostenloser Projekte – https://supabase.com/kb/faqs/platform/free-project-pausing
- Supabase: Datenbank im Gratisplan – https://supabase.com/kb/faqs/platform/database-only-cost
- Supabase: Pricing – https://supabase.com/docs/pricing
- Render: Deploy for Free – https://render.com/docs/free
- Render: FAQ (Spin-up bis zu einer Minute) – https://render.com/docs/faq
- Hetzner: Preisanpassung – https://docs.hetzner.com/general/infrastructure-and-availability/price-adjustment/
- Bericht zu Hetzner-Preisen 2026 – https://www.bitdoze.com/hetzner-cloud-cost-optimized-plans/
- Open Food Facts API (Rate-Limits) – https://openfoodfacts.github.io/openfoodfacts-server/api
