/**
 * Integrationstest IT-2: Firestore Security Rules (firestore.rules) im
 * Firestore-Emulator, mit @firebase/rules-unit-testing.
 *
 * Anforderungen: NFR-02 (nur eigene Daten), US-02 AK1 (800–6000),
 * US-06 AK5 (mind. eine Position), NFR-03 (Zähler nur durch die Function),
 * US-22 (Löschen nur über deleteAccount).
 *
 * Positive Fälle beweisen, dass die App ihre Daten schreiben kann; negative
 * Fälle, dass ein manipulierter Client es nicht über die Rules hinaus kann.
 * Die Testfälle stammen teilweise aus der AI-Testfallgenerierung
 * (docs/ai-log/08, TF-09 bis TF-28) und wurden vom Team geprüft.
 */
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import { deleteDoc, doc, getDoc, getDocs, collection, serverTimestamp, setDoc, Timestamp, updateDoc } from "firebase/firestore";
import { afterAll, beforeAll, beforeEach, describe, it } from "vitest";

let env: RulesTestEnvironment;

const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST ?? "127.0.0.1:8080").split(":");

beforeAll(async () => {
  env = await initializeTestEnvironment({
    // Eigenes Projekt, damit sich die Daten nicht mit den anderen Integrationstests mischen.
    projectId: "demo-rules-test",
    firestore: { rules: readFileSync(resolve(__dirname, "../../../firestore.rules"), "utf8"), host, port: Number(port) },
  });
});
beforeEach(async () => {
  await env.clearFirestore();
});
afterAll(async () => {
  await env.cleanup();
});

const alice = () => env.authenticatedContext("alice").firestore();
const bob = () => env.authenticatedContext("bob").firestore();
const anonym = () => env.unauthenticatedContext().firestore();

/** Ein Eintrag genau so, wie EntryRepository.save ihn schreibt. */
function entry(overrides: Record<string, unknown> = {}) {
  return {
    date: "2026-12-21",
    createdAt: serverTimestamp(),
    totalKcal: 234,
    positions: [{ name: "Reis, gekocht", grams: 180, kcalPer100g: 130, source: "ai", fromUserText: false }],
    ...overrides,
  };
}

/** Vorhandene Daten ohne Rules anlegen. */
async function seed(path: string, data: Record<string, unknown>) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), path), data);
  });
}

describe("IT-2 Profil users/{uid} (US-02, NFR-02)", () => {
  it("eigenes Tagesziel an den Grenzen 800 und 6000 speichern und lesen", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice"), { dailyGoalKcal: 800, updatedAt: serverTimestamp() }));
    await assertSucceeds(setDoc(doc(alice(), "users/alice"), { dailyGoalKcal: 6000, updatedAt: serverTimestamp() }));
    await assertSucceeds(getDoc(doc(alice(), "users/alice")));
  });

  it("Grenzwerte 799 und 6001, Kommazahl und Text werden abgelehnt (US-02 AK1)", async () => {
    for (const value of [799, 6001, 2200.5, "2200"]) {
      await assertFails(setDoc(doc(alice(), "users/alice"), { dailyGoalKcal: value, updatedAt: serverTimestamp() }));
    }
  });

  it("Zusatzfelder und Zeitstempel vom Client werden abgelehnt", async () => {
    await assertFails(
      setDoc(doc(alice(), "users/alice"), { dailyGoalKcal: 2000, updatedAt: serverTimestamp(), isAdmin: true }),
    );
    await assertFails(
      setDoc(doc(alice(), "users/alice"), { dailyGoalKcal: 2000, updatedAt: Timestamp.fromDate(new Date(2020, 0, 1)) }),
    );
  });

  it("fremdes Profil: weder lesen noch schreiben; ohne Anmeldung gar nichts (NFR-02)", async () => {
    await seed("users/bob", { dailyGoalKcal: 2500 });
    await assertFails(getDoc(doc(alice(), "users/bob")));
    await assertFails(setDoc(doc(alice(), "users/bob"), { dailyGoalKcal: 2000, updatedAt: serverTimestamp() }));
    await assertFails(getDoc(doc(anonym(), "users/bob")));
    await assertFails(setDoc(doc(anonym(), "users/anonym"), { dailyGoalKcal: 2000, updatedAt: serverTimestamp() }));
  });

  it("Profil kann nicht direkt gelöscht werden, nur über deleteAccount (US-22)", async () => {
    await seed("users/alice", { dailyGoalKcal: 2000 });
    await assertFails(deleteDoc(doc(alice(), "users/alice")));
  });
});

describe("IT-2 Einträge users/{uid}/entries (US-06, US-12, NFR-02)", () => {
  it("gültigen Eintrag anlegen und eigene Einträge abfragen", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/e1"), entry()));
    await assertSucceeds(getDocs(collection(alice(), "users/alice/entries")));
  });

  it("Grenzwerte Positionen: 0 und 51 abgelehnt, 1 und 50 erlaubt (US-06 AK5)", async () => {
    const p = entry().positions[0];
    await assertFails(setDoc(doc(alice(), "users/alice/entries/e0"), entry({ positions: [] })));
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/e1"), entry({ positions: [p] })));
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/e50"), entry({ positions: Array(50).fill(p) })));
    await assertFails(setDoc(doc(alice(), "users/alice/entries/e51"), entry({ positions: Array(51).fill(p) })));
  });

  it("ungültige Felder werden abgelehnt (Datum, totalKcal, createdAt, Zusatzfeld)", async () => {
    const bad = [
      { date: "21.12.2026" },
      { date: "2026-12-21T10:00" },
      { totalKcal: -1 },
      { totalKcal: 234.5 },
      { createdAt: Timestamp.fromDate(new Date(2020, 0, 1)) },
      { uid: "bob" },
    ];
    for (const [i, overrides] of bad.entries()) {
      await assertFails(setDoc(doc(alice(), `users/alice/entries/bad${i}`), entry(overrides)));
    }
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/zero"), entry({ totalKcal: 0 })));
  });

  it("fremde Einträge: weder lesen noch anlegen (NFR-02)", async () => {
    await seed("users/bob/entries/b1", { date: "2026-12-21", totalKcal: 100, positions: [{}] });
    await assertFails(getDoc(doc(alice(), "users/bob/entries/b1")));
    await assertFails(getDocs(collection(alice(), "users/bob/entries")));
    await assertFails(setDoc(doc(alice(), "users/bob/entries/x"), entry()));
  });

  it("gespeicherter Eintrag kann nicht verändert oder gelöscht werden (US-21 nicht im MVP)", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/e1"), entry()));
    await assertFails(updateDoc(doc(alice(), "users/alice/entries/e1"), { totalKcal: 0 }));
    await assertFails(deleteDoc(doc(alice(), "users/alice/entries/e1")));
  });

  it("erneutes Speichern desselben Eintrags mit unverändertem Inhalt ist erlaubt (Fehler B-1, docs/testing.md)", async () => {
    // Die App vergibt die Eintrags-ID vorab und speichert beim zweiten Versuch
    // auf dieselbe ID (z. B. nach einem Timeout, obwohl der erste Versuch
    // angekommen ist). Vorher lehnten die Rules das als "update" ab.
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/e1"), entry()));
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/e1"), entry()));
    // Ein Wiederholungsversuch darf den Inhalt aber nicht ändern.
    await assertFails(setDoc(doc(alice(), "users/alice/entries/e1"), entry({ totalKcal: 1 })));
    await assertFails(setDoc(doc(alice(), "users/alice/entries/e1"), entry({ date: "2026-12-20" })));
  });
});

describe("IT-2 KI-Zähler (NFR-03)", () => {
  it("eigenen Zähler lesen, aber nicht schreiben, zurücksetzen oder löschen", async () => {
    await seed("users/alice/aiUsage/2026-12-21", { count: 30 });
    await assertSucceeds(getDoc(doc(alice(), "users/alice/aiUsage/2026-12-21")));
    await assertFails(setDoc(doc(alice(), "users/alice/aiUsage/2026-12-21"), { count: 0 }));
    await assertFails(updateDoc(doc(alice(), "users/alice/aiUsage/2026-12-21"), { count: 0 }));
    await assertFails(deleteDoc(doc(alice(), "users/alice/aiUsage/2026-12-21")));
  });

  it("fremden Zähler und Gesamtzähler weder lesen noch schreiben", async () => {
    await seed("users/bob/aiUsage/2026-12-21", { count: 3 });
    await seed("aiUsageGlobal/2026-12-21", { count: 10 });
    await assertFails(getDoc(doc(alice(), "users/bob/aiUsage/2026-12-21")));
    await assertFails(getDoc(doc(alice(), "aiUsageGlobal/2026-12-21")));
    await assertFails(setDoc(doc(bob(), "aiUsageGlobal/2026-12-21"), { count: 0 }));
  });
});
