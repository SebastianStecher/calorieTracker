/**
 * Manueller Mutationstest (docs/testing.md, Abschnitt 6.3).
 *
 * Baut nacheinander absichtlich typische Fehler in den Code ein ("Mutanten")
 * und prüft, ob die Tests sie bemerken. Ein Test, der bei einem eingebauten
 * Fehler trotzdem grün bleibt, prüft das Verhalten nicht wirklich
 * ("Meaningful Assertions"). Nach jedem Mutanten wird die Datei wiederhergestellt.
 *
 * Aufruf (im Ordner functions):  node test/mutation-check.mjs
 * Nur Unit-Mutanten (ohne Emulatoren): node test/mutation-check.mjs --unit
 */
import { execSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";

const UNIT = "npx vitest run";
const INTEGRATION = "npm run test:integration";

/** Jeder Mutant: Datei, Originaltext, eingebauter Fehler, welche Tests ihn finden sollen. */
const mutants = [
  {
    id: "M1",
    file: "src/meal/analyzeMealCore.ts",
    from: "if (parsed.data.positions.length === 0) throw noFoodDetected();",
    to: "",
    idea: "leere KI-Antwort wird nicht als 'nichts erkannt' gemeldet (US-03 AK3)",
    run: UNIT,
  },
  {
    id: "M2",
    file: "src/meal/analyzeMealCore.ts",
    from: "return numbers.includes(String(p.grams)) ? p : { ...p, fromUserText: false };",
    to: "return p;",
    idea: "'vom Nutzer angegeben' wird ungeprüft vom Modell übernommen (FR-05)",
    run: UNIT,
  },
  {
    id: "M3",
    file: "src/meal/analyzeMealCore.ts",
    from: "  const input = parseInput(rawInput);\n  // NFR-03: Jeder Versuch zählt, auch ohne Ergebnis, weil auch er Kosten verursacht.\n  const { date, remaining } = await deps.usage.reserve(uid);",
    to: "  const { date, remaining } = await deps.usage.reserve(uid);\n  const input = parseInput(rawInput);",
    idea: "erst zählen, dann prüfen: ungültige Anfrage verbraucht Kontingent",
    run: UNIT,
  },
  {
    id: "M4",
    file: "src/meal/analyzeMealCore.ts",
    from: "await deps.usage.release(uid, date);",
    to: "",
    idea: "Ausfall des KI-Dienstes kostet die Person trotzdem einen Versuch",
    run: UNIT,
  },
  {
    id: "M5",
    file: "src/meal/schemas.ts",
    from: "export const MAX_TEXT_LENGTH = 500;",
    to: "export const MAX_TEXT_LENGTH = 501;",
    idea: "Grenzwert Freitext um eins verschoben (US-04 AK1)",
    run: UNIT,
  },
  {
    id: "M6",
    file: "src/account/deleteAccountCore.ts",
    from: "export const MAX_AUTH_AGE_SECONDS = 5 * 60;",
    to: "export const MAX_AUTH_AGE_SECONDS = 5 * 60 + 1;",
    idea: "Grenzwert 'frisch angemeldet' um eine Sekunde verschoben (US-22 AK1)",
    run: UNIT,
  },
  {
    id: "M7",
    file: "src/meal/usageLimit.ts",
    from: 'timeZone: "Europe/Vienna",',
    to: 'timeZone: "UTC",',
    idea: "Tageswechsel des Limits in UTC statt Wiener Zeit",
    run: UNIT,
  },
  {
    id: "M8",
    file: "src/meal/usageLimit.ts",
    from: "if (count >= DAILY_LIMIT || total >= GLOBAL_DAILY_LIMIT)",
    to: "if (count > DAILY_LIMIT || total >= GLOBAL_DAILY_LIMIT)",
    idea: "Off-by-one: 31 statt 30 Analysen pro Tag (NFR-03)",
    run: INTEGRATION,
  },
  {
    id: "M9",
    file: "src/meal/usageLimit.ts",
    from: "if (count >= DAILY_LIMIT || total >= GLOBAL_DAILY_LIMIT)",
    to: "if (count >= DAILY_LIMIT)",
    idea: "Gesamtlimit aller Konten fehlt (Kostenbremse)",
    run: INTEGRATION,
  },
  {
    id: "M10",
    file: "src/analyzeMeal.ts",
    from: 'if (!request.auth) throw new HttpsError("unauthenticated", "Bitte anmelden.");',
    to: "",
    idea: "analyzeMeal ohne Anmeldungsprüfung (NFR-02)",
    run: INTEGRATION,
  },
  {
    id: "M11",
    file: "../firestore.rules",
    from: "return request.auth != null && request.auth.uid == uid;",
    to: "return request.auth != null;",
    idea: "jede angemeldete Person sieht fremde Daten (NFR-02)",
    run: INTEGRATION,
  },
  {
    id: "M12",
    file: "../firestore.rules",
    from: "&& data.positions.size() > 0",
    to: "",
    idea: "Eintrag ohne Positionen erlaubt (US-06 AK5)",
    run: INTEGRATION,
  },
  {
    id: "M13",
    file: "../firestore.rules",
    from: "match /aiUsage/{day} {\n        allow read: if isOwner(uid);",
    to: "match /aiUsage/{day} {\n        allow read, write: if isOwner(uid);",
    idea: "App darf ihren KI-Zähler selbst zurücksetzen (NFR-03)",
    run: INTEGRATION,
  },
  {
    id: "M14",
    file: "../firestore.rules",
    from: "\n                      && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['createdAt']);",
    to: ";",
    idea: "Wiederholtes Speichern erlaubt beliebige inhaltliche Änderungen (Fix B-1 zu weit)",
    run: INTEGRATION,
  },
  {
    id: "M15",
    file: "src/meal/usageLimit.ts",
    from: "export const DAILY_LIMIT = 30;",
    to: "export const DAILY_LIMIT = 31;",
    idea: "falscher Wert der Konstante für das Tageslimit (NFR-03: 30)",
    run: INTEGRATION,
  },
];

const unitOnly = process.argv.includes("--unit");
const results = [];

for (const m of mutants) {
  if (unitOnly && m.run !== UNIT) continue;
  const raw = readFileSync(m.file, "utf8");
  const original = raw.replace(/\r\n/g, "\n"); // Windows-Zeilenenden für den Vergleich ignorieren
  if (!original.includes(m.from)) throw new Error(`${m.id}: Originaltext nicht gefunden in ${m.file}`);
  writeFileSync(m.file, original.replace(m.from, m.to));
  let killed;
  try {
    execSync(m.run, { stdio: "ignore" });
    killed = false; // Tests grün trotz Fehler → Mutant überlebt
  } catch {
    killed = true;
  } finally {
    writeFileSync(m.file, raw); // Datei exakt wiederherstellen
  }
  results.push({ id: m.id, idea: m.idea, killed });
  console.log(`${m.id} ${killed ? "erkannt  " : "ÜBERLEBT "} ${m.idea}`);
}

const killed = results.filter((r) => r.killed).length;
console.log(`\nMutationsrate: ${killed}/${results.length} erkannt (${Math.round((100 * killed) / results.length)} %)`);
process.exit(killed === results.length ? 0 : 1);
