/**
 * Integrationstest IT-3: vollständiger MVP-Anwendungsfall (mvp.md, Demo-Szenario)
 * über alle Backend-Komponenten, mit denselben SDK-Aufrufen wie die App:
 *
 *   Registrieren → Tagesziel → Foto + Text analysieren → Eintrag speichern
 *   → Tagesbilanz → Konto löschen → Daten und Konto weg
 *
 * Anforderungen: US-01, US-02, US-03/04, US-06 AK4, US-12 AK1/AK2, US-22 AK2/AK3.
 * Die Oberfläche selbst ist durch Widget-Tests und den manuellen Systemtest
 * abgedeckt (docs/testing.md).
 */
import { createUserWithEmailAndPassword, getAuth, signInWithEmailAndPassword } from "firebase/auth";
import { collection, doc, getDoc, getDocs, query, serverTimestamp, setDoc, where } from "firebase/firestore";
import { httpsCallable, type FunctionsError } from "firebase/functions";
import { afterAll, afterEach, describe, expect, it } from "vitest";

import { todayInVienna } from "../../src/meal/usageLimit.js";
import {
  adminAuth,
  adminDb,
  closeAdmin,
  closeSession,
  newClientSession,
  TINY_JPEG_BASE64,
  type ClientSession,
} from "./helpers.js";

interface Position {
  name: string;
  grams: number;
  kcalPer100g: number;
  proteinPer100g: number;
  carbsPer100g: number;
  fatPer100g: number;
  fromUserText: boolean;
}

const sessions: ClientSession[] = [];
afterEach(async () => {
  for (const s of sessions.splice(0)) await closeSession(s);
});
afterAll(async () => {
  await adminDb().doc(`aiUsageGlobal/${todayInVienna()}`).delete();
  await closeAdmin();
});

/** Wie Position.kcal und Entry.sumKcal in der App (FR-06): Summe, dann runden. */
const sumKcal = (positions: Position[]) => Math.round(positions.reduce((s, p) => s + (p.grams * p.kcalPer100g) / 100, 0));

describe("IT-3 MVP-Anwendungsfall Ende zu Ende (Backend)", () => {
  it("Registrieren → Ziel → Analyse → Korrektur → Speichern → Bilanz → Konto löschen", async () => {
    const s = await newClientSession();
    sessions.push(s);
    const uid = s.user.uid;
    const email = s.user.email!;
    const date = "2026-12-21";

    // US-02: Tagesziel 2200
    await setDoc(doc(s.db, `users/${uid}`), { dailyGoalKcal: 2200, updatedAt: serverTimestamp() });

    // US-03/04: Foto + Text analysieren
    const { data } = await httpsCallable<unknown, { positions: Position[] }>(s.functions, "analyzeMeal")({
      imageBase64: TINY_JPEG_BASE64,
      mimeType: "image/jpeg",
      text: "150 g Reis gewogen, 1 EL Olivenöl",
    });
    expect(data.positions.find((p) => p.name.startsWith("Reis"))?.grams).toBe(150);

    // US-06: Hähnchen von 120 g auf 100 g korrigieren, dann speichern
    const corrected = data.positions.map((p) => (p.name.startsWith("Hähnchen") ? { ...p, grams: 100 } : p));
    const totalKcal = sumKcal(corrected);
    // Erwartung von Hand gerechnet: 150·1,30 + 100·1,65 + 80·0,35 + 10·8,84 = 195 + 165 + 28 + 88,4 = 476,4 → 476
    expect(totalKcal).toBe(476);
    await setDoc(doc(collection(s.db, `users/${uid}/entries`)), {
      date,
      createdAt: serverTimestamp(),
      totalKcal,
      positions: corrected.map((p) => ({ ...p, source: "ai" })),
    });

    // US-12: Tagesbilanz aus der Abfrage, die auch die App nutzt (EntryRepository.watchDay)
    const day = await getDocs(query(collection(s.db, `users/${uid}/entries`), where("date", "==", date)));
    expect(day.size).toBe(1);
    const consumed = day.docs.reduce((sum, d) => sum + (d.get("totalKcal") as number), 0);
    const goal = (await getDoc(doc(s.db, `users/${uid}`))).get("dailyGoalKcal") as number;
    expect(goal - consumed).toBe(1724); // "1724 kcal offen"

    // US-22: Konto löschen (frisch angemeldet, daher auth_time aktuell)
    const result = await httpsCallable(s.functions, "deleteAccount")({});
    expect(result.data).toEqual({ deleted: true });

    // AK2: keine Daten mehr unter users/{uid}, auch keine Unterkollektionen
    expect((await adminDb().doc(`users/${uid}`).get()).exists).toBe(false);
    expect((await adminDb().collection(`users/${uid}/entries`).get()).size).toBe(0);
    expect((await adminDb().collection(`users/${uid}/aiUsage`).get()).size).toBe(0);
    // AK3: Konto weg, alte Anmeldung schlägt fehl
    await expect(adminAuth().getUser(uid)).rejects.toMatchObject({ code: "auth/user-not-found" });
    await expect(signInWithEmailAndPassword(getAuth(s.app), email, "passwort123")).rejects.toMatchObject({
      code: expect.stringMatching(/auth\/(invalid-credential|user-not-found)/),
    });
    // AK3: dieselbe E-Mail-Adresse kann neu registriert werden, ohne Altdaten
    const again = await createUserWithEmailAndPassword(getAuth(s.app), email, "passwort123");
    expect(again.user.uid).not.toBe(uid);
    expect((await adminDb().doc(`users/${again.user.uid}`).get()).exists).toBe(false);
  });

  it("deleteAccount löscht nur den Aufrufer, nie eine andere Person (NFR-02)", async () => {
    const a = await newClientSession();
    const b = await newClientSession();
    sessions.push(a, b);
    await setDoc(doc(b.db, `users/${b.user.uid}`), { dailyGoalKcal: 2500, updatedAt: serverTimestamp() });

    // Manipulierter Aufruf mit fremder uid im Datenteil wird ignoriert
    await httpsCallable(a.functions, "deleteAccount")({ uid: b.user.uid });

    expect((await adminDb().doc(`users/${b.user.uid}`).get()).get("dailyGoalKcal")).toBe(2500);
    await expect(adminAuth().getUser(b.user.uid)).resolves.toMatchObject({ uid: b.user.uid });
    await expect(adminAuth().getUser(a.user.uid)).rejects.toMatchObject({ code: "auth/user-not-found" });
  });

  it("deleteAccount ohne Anmeldung: unauthenticated, nichts gelöscht", async () => {
    const s = await newClientSession();
    sessions.push(s);
    await getAuth(s.app).signOut();
    const error = (await httpsCallable(s.functions, "deleteAccount")({}).catch((e: unknown) => e)) as FunctionsError;
    expect(error.code).toBe("functions/unauthenticated");
    await expect(adminAuth().getUser(s.user.uid)).resolves.toBeDefined();
  });
});
