import { describe, expect, it } from "vitest";
import { HttpsError } from "firebase-functions/v2/https";

import { AccountStore, deleteAccountCore, MAX_AUTH_AGE_SECONDS } from "./deleteAccountCore.js";

const NOW = 1_800_000_000;

function fakeStore(opts: { failData?: number; failAuth?: number } = {}) {
  const calls: string[] = [];
  let dataFails = opts.failData ?? 0;
  let authFails = opts.failAuth ?? 0;
  const store: AccountStore = {
    async deleteUserData(uid) {
      calls.push(`data:${uid}`);
      if (dataFails-- > 0) throw new Error("Firestore nicht erreichbar");
    },
    async deleteAuthUser(uid) {
      calls.push(`auth:${uid}`);
      if (authFails-- > 0) throw new Error("Auth nicht erreichbar");
    },
  };
  return { store, calls };
}

async function errorCode(p: Promise<unknown>): Promise<string> {
  try {
    await p;
  } catch (e) {
    expect(e).toBeInstanceOf(HttpsError);
    return (e as HttpsError).code;
  }
  throw new Error("Fehler erwartet");
}

describe("deleteAccountCore", () => {
  it("lehnt Aufrufe ohne Anmeldung ab", async () => {
    const { store, calls } = fakeStore();
    expect(await errorCode(deleteAccountCore(store, undefined, NOW))).toBe("unauthenticated");
    expect(calls).toEqual([]);
  });

  it("löscht zuerst die Daten, dann das Konto, dann nachgekommene Daten", async () => {
    const { store, calls } = fakeStore();
    const result = await deleteAccountCore(store, { uid: "u1", authTime: NOW - 10 }, NOW);
    expect(result).toEqual({ deleted: true });
    expect(calls).toEqual(["data:u1", "auth:u1", "data:u1"]);
  });

  it("akzeptiert genau 5 Minuten, lehnt älter ab (US-22 AK1)", async () => {
    // Grenzwert als feste Zahl aus der Anforderung (5 min = 300 s), nicht aus
    // der Konstante im Code: Sonst würde der Test einen falschen Wert im Code
    // einfach mitwandern lassen (Mutationstest M6, docs/testing.md 6.3).
    expect(MAX_AUTH_AGE_SECONDS).toBe(300);
    const { store } = fakeStore();
    await deleteAccountCore(store, { uid: "u1", authTime: NOW - 300 }, NOW);
    const old = fakeStore();
    expect(await errorCode(deleteAccountCore(old.store, { uid: "u1", authTime: NOW - 301 }, NOW)))
      .toBe("failed-precondition");
    expect(old.calls).toEqual([]);
  });

  it("lehnt fehlendes auth_time und Zeiten weit in der Zukunft ab", async () => {
    const { store, calls } = fakeStore();
    expect(await errorCode(deleteAccountCore(store, { uid: "u1", authTime: undefined }, NOW))).toBe("failed-precondition");
    expect(await errorCode(deleteAccountCore(store, { uid: "u1", authTime: NOW + 3600 }, NOW))).toBe("failed-precondition");
    expect(calls).toEqual([]);
  });

  it("meldet den Grund für die App", async () => {
    const { store } = fakeStore();
    try {
      await deleteAccountCore(store, { uid: "u1", authTime: 0 }, NOW);
    } catch (e) {
      expect((e as HttpsError).details).toEqual({ reason: "RECENT_LOGIN_REQUIRED" });
    }
  });

  it("löscht das Konto nicht, wenn das Löschen der Daten scheitert", async () => {
    const { store, calls } = fakeStore({ failData: 1 });
    await expect(deleteAccountCore(store, { uid: "u1", authTime: NOW }, NOW)).rejects.toThrow();
    expect(calls).toEqual(["data:u1"]);
  });

  it("ist wiederholbar: ein zweiter Aufruf setzt nach einem Abbruch fort", async () => {
    const { store, calls } = fakeStore({ failAuth: 1 });
    await expect(deleteAccountCore(store, { uid: "u1", authTime: NOW }, NOW)).rejects.toThrow();
    await deleteAccountCore(store, { uid: "u1", authTime: NOW }, NOW);
    expect(calls).toEqual(["data:u1", "auth:u1", "data:u1", "auth:u1", "data:u1"]);
  });
});
