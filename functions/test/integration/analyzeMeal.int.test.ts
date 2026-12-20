/**
 * Integrationstest IT-1: analyzeMeal im Zusammenspiel von
 * App-SDK → Functions-Emulator (Auth-Prüfung, Eingabeprüfung, Demo-KI)
 * → Firestore (Tageslimit-Zähler mit Transaktion).
 *
 * Anforderungen: US-03 AK2/AK3, US-04 AK2–AK4, NFR-02, NFR-03.
 * Die Unit-Tests prüfen dieselbe Logik mit einem Zähler im Speicher;
 * hier wird geprüft, dass die echten Firebase-Teile korrekt verdrahtet sind.
 */
import { initializeApp, deleteApp } from "firebase/app";
import { connectFunctionsEmulator, getFunctions, httpsCallable, type FunctionsError } from "firebase/functions";
import { afterAll, afterEach, beforeEach, describe, expect, it } from "vitest";

import { DAILY_LIMIT, GLOBAL_DAILY_LIMIT, todayInVienna } from "../../src/meal/usageLimit.js";
import {
  adminDb,
  closeAdmin,
  closeSession,
  newClientSession,
  PROJECT_ID,
  REGION,
  TINY_JPEG_BASE64,
  type ClientSession,
} from "./helpers.js";

interface Result {
  positions: { name: string; grams: number; fromUserText: boolean }[];
  mode: string;
  remainingToday: number;
}

let session: ClientSession | undefined;
const today = todayInVienna();

const analyze = (s: ClientSession, data: unknown) => httpsCallable<unknown, Result>(s.functions, "analyzeMeal")(data);
const userCount = async (uid: string) => (await adminDb().doc(`users/${uid}/aiUsage/${today}`).get()).get("count");
const globalCount = async () => ((await adminDb().doc(`aiUsageGlobal/${today}`).get()).get("count") as number) ?? 0;

/** Erwartet einen Fehler der Callable Function mit Code und optionalem Grund. */
async function expectCallError(promise: Promise<unknown>, code: string, reason?: string) {
  const error = (await promise.then(
    () => expect.fail(`Fehler ${code} erwartet, aber Aufruf war erfolgreich`),
    (e: unknown) => e,
  )) as FunctionsError;
  expect(error.code).toBe(`functions/${code}`);
  if (reason) expect((error.details as { reason?: string } | undefined)?.reason).toBe(reason);
}

beforeEach(async () => {
  session = await newClientSession();
});
afterEach(async () => {
  await closeSession(session);
  session = undefined;
});
afterAll(async () => {
  await adminDb().doc(`aiUsageGlobal/${today}`).delete();
  await closeAdmin();
});

describe("IT-1 analyzeMeal (Functions + Auth + Firestore)", () => {
  it("IT-1.1 ohne Anmeldung: unauthenticated, kein Zähler (NFR-02)", async () => {
    const app = initializeApp({ projectId: PROJECT_ID, apiKey: "demo-key" }, "anonym");
    const functions = getFunctions(app, REGION);
    connectFunctionsEmulator(functions, "127.0.0.1", 5001);
    const before = await globalCount();
    await expectCallError(
      httpsCallable(functions, "analyzeMeal")({ imageBase64: TINY_JPEG_BASE64, mimeType: "image/jpeg" }),
      "unauthenticated",
    );
    expect(await globalCount()).toBe(before);
    await deleteApp(app);
  });

  it("IT-1.2 Foto + Text: Grammangabe exakt, EL umgerechnet, Zähler +1 (US-04 AK2–AK4, NFR-03)", async () => {
    const s = session!;
    const globalBefore = await globalCount();

    const { data } = await analyze(s, {
      imageBase64: TINY_JPEG_BASE64,
      mimeType: "image/jpeg",
      text: "150 g Reis gewogen, 1 EL Olivenöl",
    });

    const reis = data.positions.find((p) => p.name.startsWith("Reis"));
    const oel = data.positions.find((p) => p.name.startsWith("Olivenöl"));
    expect(reis).toMatchObject({ grams: 150, fromUserText: true }); // AK2 + AK4
    expect(oel?.grams).toBeGreaterThanOrEqual(5); // AK3: 1 EL zwischen 5 und 20 g
    expect(oel?.grams).toBeLessThanOrEqual(20);
    expect(oel?.fromUserText).toBe(false); // umgerechnet = Schätzung, nicht "vom Nutzer angegeben"
    expect(data.mode).toBe("demo");
    expect(data.remainingToday).toBe(29); // NFR-03: 30 pro Tag

    // Zähler in Firestore: pro Person und global je +1, mit Ablaufdatum (Datensparsamkeit)
    expect(await userCount(s.user.uid)).toBe(1);
    expect(await globalCount()).toBe(globalBefore + 1);
    const expireAt = (await adminDb().doc(`users/${s.user.uid}/aiUsage/${today}`).get()).get("expireAt").toDate();
    const days = (expireAt.getTime() - Date.now()) / 86_400_000;
    expect(days).toBeGreaterThan(6.9);
    expect(days).toBeLessThan(7.1);
  });

  it("IT-1.3 ungültige Eingabe: invalid-argument, Kontingent bleibt unberührt", async () => {
    const s = session!;
    await expectCallError(analyze(s, { mimeType: "image/jpeg" }), "invalid-argument");
    await expectCallError(analyze(s, { imageBase64: "iVBORw0KGgo=", mimeType: "image/jpeg" }), "invalid-argument"); // PNG-Bytes als JPEG ausgegeben
    await expectCallError(
      analyze(s, { imageBase64: TINY_JPEG_BASE64, mimeType: "image/jpeg", text: "x".repeat(501) }),
      "invalid-argument",
    );
    expect(await userCount(s.user.uid)).toBeUndefined();
  });

  it("IT-1.4 nichts erkannt: not-found mit Grund, Versuch zählt trotzdem (US-03 AK3, NFR-03)", async () => {
    const s = session!;
    await expectCallError(
      analyze(s, { imageBase64: TINY_JPEG_BASE64, mimeType: "image/jpeg", text: "kein essen" }),
      "not-found",
      "NO_FOOD_DETECTED",
    );
    expect(await userCount(s.user.uid)).toBe(1);
  });

  it("IT-1.5 Grenzwert Tageslimit pro Person: 30. Anfrage geht, 31. nicht (NFR-03)", async () => {
    const s = session!;
    // Feste Zahlen aus NFR-03 statt DAILY_LIMIT: Der Test soll auch einen
    // falschen Wert der Konstante finden (Mutationstest M15).
    await adminDb().doc(`users/${s.user.uid}/aiUsage/${today}`).set({ count: 29 });

    const { data } = await analyze(s, { imageBase64: TINY_JPEG_BASE64, mimeType: "image/jpeg" });
    expect(data.remainingToday).toBe(0);

    await expectCallError(
      analyze(s, { imageBase64: TINY_JPEG_BASE64, mimeType: "image/jpeg" }),
      "resource-exhausted",
      "DAILY_LIMIT",
    );
    expect(await userCount(s.user.uid)).toBe(30); // abgelehnte Anfrage zählt nicht weiter
  });

  it("IT-1.6 Gesamtlimit aller Konten greift auch für ein neues Konto (NFR-03, Review Paket 1)", async () => {
    const s = session!;
    const ref = adminDb().doc(`aiUsageGlobal/${today}`);
    const before = await globalCount();
    await ref.set({ count: GLOBAL_DAILY_LIMIT });
    try {
      await expectCallError(
        analyze(s, { imageBase64: TINY_JPEG_BASE64, mimeType: "image/jpeg" }),
        "resource-exhausted",
        "DAILY_LIMIT",
      );
      expect(await userCount(s.user.uid)).toBeUndefined();
    } finally {
      await ref.set({ count: before });
    }
  });

  it("IT-1.7 verbleibende Analysen berücksichtigen auch das Gesamtlimit (Fehler B-4)", async () => {
    const s = session!;
    const ref = adminDb().doc(`aiUsageGlobal/${today}`);
    const before = await globalCount();
    await ref.set({ count: GLOBAL_DAILY_LIMIT - 2 });
    try {
      const { data } = await analyze(s, { imageBase64: TINY_JPEG_BASE64, mimeType: "image/jpeg" });
      // Persönlich wären noch 29 möglich, insgesamt aber nur noch 1.
      expect(data.remainingToday).toBe(1);
    } finally {
      await ref.set({ count: before });
    }
  });

  it("IT-1.8 gleichzeitige Anfragen überschreiten das Limit nicht (Transaktion)", async () => {
    const s = session!;
    await adminDb().doc(`users/${s.user.uid}/aiUsage/${today}`).set({ count: DAILY_LIMIT - 3 });
    const calls = Array.from({ length: 6 }, () => analyze(s, { imageBase64: TINY_JPEG_BASE64, mimeType: "image/jpeg" }));
    const results = await Promise.allSettled(calls);
    expect(results.filter((r) => r.status === "fulfilled")).toHaveLength(3);
    expect(await userCount(s.user.uid)).toBe(DAILY_LIMIT);
  });
});
