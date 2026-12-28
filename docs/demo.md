# Drehbuch Live-Demo

Ablauf für die Live-Demo in der Abschlusspräsentation: rund **8 Minuten**, entlang des Demo-Szenarios aus [mvp.md](mvp.md#kernanwendungsfall). Der Ablauf wurde am 28.12.2026 vollständig durchgespielt, mit lokalen Emulatoren und dem echten Open Food Facts. Die Screenshots in [demo/](demo/) stammen aus diesem Durchlauf und dienen als Notfall-Folien.

**Vorab ehrlich ansagen:** Die App läuft **im Browser** (nicht auf Android) und die KI im **Demo-Modus**. Das Foto wird dabei nicht wirklich erkannt, Grammangaben aus dem Text werden aber ausgewertet wie bei der echten KI. Warum, steht in [evaluation.md 1.2](evaluation.md#12-geplanter-und-erreichter-mvp-umfang).

## Vorbereitung

**Am Vortag**

1. `git pull`, danach wie im [README](../README.md#starten): in `functions/` `npm install` und `npm run build`, in `app/` `flutter pub get`.
2. Den Ablauf unten einmal komplett durchspielen.
3. Ein echtes Foto einer Mahlzeit auf den Laptop legen (z. B. Reis mit Hähnchen). Zur Not geht auch [demo/testfoto-mahlzeit.jpg](demo/testfoto-mahlzeit.jpg).

**30 Minuten vorher**

1. Laptop am Strom, Benachrichtigungen aus, Browser-Zoom 100 %.
2. Emulatoren starten (Windows PowerShell, Befehle einzeln):
   ```powershell
   $env:FUNCTIONS_DISCOVERY_TIMEOUT = 60
   firebase emulators:start
   ```
   Warten, bis `All emulators ready` erscheint.
3. App in VS Code mit **„App (Chrome, lokale Emulatoren)“** starten, also im **Debug-Modus**. Nicht mit einem Release-Build (siehe Stolperfallen).
4. In einem zweiten Tab die **Emulator-Oberfläche** öffnen: <http://localhost:4000> → Firestore. Damit zeigen wir in Schritt 8, dass die Daten wirklich weg sind.
5. Open Food Facts prüfen: in der App einmal den Barcode `3017620422003` nachschlagen. Wenn das klappt, ist die Datenbank erreichbar.
6. Browserfenster schmal ziehen (etwa Handybreite), damit die App wie auf einem Telefon aussieht.

## Ablauf

| # | Aktion | Was wir dazu sagen | Erwartetes Ergebnis | Story |
|---|---|---|---|---|
| 1 | **Registrieren** mit `demo@example.at` / `geheim123`, Tagesziel **2200** | Login schützt die kostenpflichtige KI; Ziel ist die Grundlage für die Bilanz | Startseite „2200 kcal offen“; bei der Ersteinrichtung der Hinweis „keine Ernährungsberatung“ | US-01, US-02, NFR-06 |
| 2 | **Mahlzeit erfassen → Foto analysieren**, Foto aus der Galerie, Text: `150 g Reis gewogen, + 1 EL Olivenöl` → **Analysieren** | Unser Alleinstellungsmerkmal: Foto **und** exakte Angaben in einem Schritt | Prüfdialog mit Demo-Hinweis; **Reis 150 g, „vom Nutzer angegeben“**; Olivenöl 10 g ergänzt; Hähnchen 120 g, Brokkoli 80 g; **Summe 509 kcal** ([Screenshot](demo/03_pruefdialog.png)) | US-03, US-04 |
| 3 | Hähnchen **120 → 100 g** | Jede KI-Schätzung ist korrigierbar; die App rechnet, nicht die KI | Summe sofort **476 kcal** | US-06 |
| 4 | **Lebensmittel hinzufügen** → `ketchup` → **Suchen** → ein Produkt → **20 g** → Übernehmen | Was die KI nicht erkennt, kommt aus der offenen Datenbank | Treffer mit kcal pro 100 g ([Screenshot](demo/04_suche.png)); Position im Prüfdialog | US-08 |
| 5 | **Speichern** | Erst jetzt wird gespeichert; das Foto wird nirgends abgelegt | Tagesbilanz mit Eintrag, gegessene und offene kcal ([Screenshot](demo/06_bilanz.png)) | US-12, NFR-01 |
| 6 | **Mahlzeit erfassen → Barcode scannen** → Barcode eintippen `3017620422003` → **Nachschlagen** → **15 g** → Speichern | Verpackte Lebensmittel exakt über den Barcode; die Kamera würde dasselbe tun | „Nutella (Ferrero)“, 81 kcal in der Bilanz ([Screenshot](demo/08_bilanz2.png)) | US-09 |
| 7 | **Foto analysieren**, Text `kein essen` → Analysieren | Fehlerfall: Die App sagt ehrlich, wenn nichts erkannt wurde | „Keine Lebensmittel erkannt.“ und „Manuell erfassen“ ([Screenshot](demo/09_nichts.png)) | US-03 AK3 |
| 8 | Emulator-Oberfläche: Daten unter `users` zeigen → in der App **Einstellungen → Konto löschen**, Passwort `geheim123` → Emulator-Oberfläche neu laden → in der App mit den alten Daten anmelden | Recht auf Löschung (DSGVO) gilt auch im Prototyp | Abgemeldet mit „Dein Konto und alle Daten wurden gelöscht.“; in Firestore kein Dokument mehr; Anmeldung schlägt fehl | US-22 |

Zu Schritt 2: Wer möchte, kann die Kamera statt der Galerie nehmen. Im Demo-Modus ist das Ergebnis gleich.

## Stolperfallen und Plan B

| Problem | Woran man es erkennt | Was tun |
|---|---|---|
| **Open Food Facts überlastet** (am 28.12. bei rund jeder zweiten Suchanfrage, der Barcode-Abruf war stabil) | „Die Lebensmitteldatenbank ist gerade überlastet …“ ([Screenshot](demo/04_suche_fehler.png)) | 1–2 × erneut **Suchen** drücken. Klappt es nicht: das als Beispiel für eine externe Abhängigkeit zeigen (die App fängt es ab) und bei Schritt 5 weitermachen |
| Seite im Browser neu geladen (F5) | – | Im Debug-Modus kein Problem. In einem **Release-Build** verbindet sich Firebase Auth nach dem Neuladen nicht mehr mit dem Emulator; Konto löschen und erneutes Anmelden scheitern dann mit „Keine Verbindung“. Deshalb die App aus VS Code starten. |
| Functions laden nicht (`Timeout after 10000`) | Fehlermeldung beim Start der Emulatoren | `$env:FUNCTIONS_DISCOVERY_TIMEOUT = 60` setzen und die Emulatoren neu starten |
| Emulatoren starten gar nicht | Fehlermeldung zu Java | Java 25 oder neuer nötig (`java -version`) |
| E-Mail schon registriert | „Für diese E-Mail-Adresse gibt es bereits ein Konto.“ | Emulatoren neu starten (die Daten sind dann weg) oder eine andere E-Mail nehmen |
| Nichts geht mehr | – | Screenshots in [demo/](demo/) in der Reihenfolge 01–12 zeigen |

## Was wir nicht vorführen und warum

- **Echte Bilderkennung:** braucht ein Firebase-Projekt mit Abrechnung, das wir nicht angelegt haben (siehe [evaluation.md 1.2](evaluation.md#12-geplanter-und-erreichter-mvp-umfang)).
- **Android-Gerät:** nicht getestet, also auch nicht live.
- **Tageslimit (30 Analysen):** in der Demo zu aufwendig. Belegt durch den Integrationstest IT-1.5 ([testing.md](testing.md)), auf Nachfrage nach der Demo mit `npm run test:integration` in `functions/` zeigbar. Vorher die laufenden Emulatoren beenden, weil der Befehl eigene startet.
