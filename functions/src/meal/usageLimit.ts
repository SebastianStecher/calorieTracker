/**
 * Tageslimit für KI-Anfragen (NFR-03, architecture.md 6.2).
 *
 * Zähler je Person und Tag unter users/{uid}/aiUsage/{JJJJ-MM-TT}. Nur die
 * Function schreibt ihn; die Security Rules erlauben der App nur das Lesen.
 */
import { Firestore } from "firebase-admin/firestore";
import { HttpsError } from "firebase-functions/v2/https";

export const DAILY_LIMIT = 30;

/**
 * Obergrenze für alle Konten zusammen pro Tag. Das Limit pro Konto allein
 * ließe sich mit vielen Konten umgehen (Review analyzeMeal, Fund 1).
 * 300 Analysen ≈ 0,50 $ pro Tag (Schätzung, hosting.md).
 */
export const GLOBAL_DAILY_LIMIT = 300;

/** Zähler-Dokumente werden nach dieser Zeit per Firestore-TTL gelöscht (Datensparsamkeit). */
const KEEP_DAYS = 7;

/**
 * "Heute" in Wiener Zeit. Die Function läuft in UTC; ohne Umrechnung würde
 * eine Analyse um 00:30 Uhr noch dem Vortag zugerechnet (ai-log/04, Fund 1).
 */
export function todayInVienna(now: Date = new Date()): string {
  // en-CA formatiert Datumswerte als JJJJ-MM-TT.
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: "Europe/Vienna",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(now);
}

export interface Reservation {
  date: string;
  remaining: number;
}

export interface UsageCounter {
  /** Zählt einen Versuch; wirft resource-exhausted, wenn das Limit erreicht ist. */
  reserve(uid: string): Promise<Reservation>;
  /** Nimmt einen Versuch zurück (nur wenn die KI gar nicht erreichbar war). */
  release(uid: string, date: string): Promise<void>;
}

export function dailyLimitReached(): HttpsError {
  return new HttpsError("resource-exhausted", "Tageslimit erreicht.", { reason: "DAILY_LIMIT" });
}

export class FirestoreUsageCounter implements UsageCounter {
  constructor(
    private readonly db: Firestore,
    private readonly now: () => Date = () => new Date(),
  ) {}

  private ref(uid: string, date: string) {
    return this.db.doc(`users/${uid}/aiUsage/${date}`);
  }

  /** Gesamtzähler; liegt außerhalb von users/, die App hat darauf keinen Zugriff. */
  private globalRef(date: string) {
    return this.db.doc(`aiUsageGlobal/${date}`);
  }

  private expireAt(): Date {
    return new Date(this.now().getTime() + KEEP_DAYS * 24 * 60 * 60 * 1000);
  }

  async reserve(uid: string): Promise<Reservation> {
    const date = todayInVienna(this.now());
    const ref = this.ref(uid, date);
    const globalRef = this.globalRef(date);
    // Transaktion: Zwei gleichzeitige Aufrufe können das Limit nicht überlisten.
    const remaining = await this.db.runTransaction(async (tx) => {
      const count = ((await tx.get(ref)).get("count") as number | undefined) ?? 0;
      const total = ((await tx.get(globalRef)).get("count") as number | undefined) ?? 0;
      if (count >= DAILY_LIMIT || total >= GLOBAL_DAILY_LIMIT) throw dailyLimitReached();
      const expireAt = this.expireAt();
      tx.set(ref, { count: count + 1, expireAt }, { merge: true });
      tx.set(globalRef, { count: total + 1, expireAt }, { merge: true });
      // Die App zeigt "Heute noch X Analysen möglich". Ist das Gesamtlimit
      // näher als das eigene, gilt das kleinere (Fehler B-4, docs/testing.md).
      return Math.min(DAILY_LIMIT - count - 1, GLOBAL_DAILY_LIMIT - total - 1);
    });
    return { date, remaining };
  }

  async release(uid: string, date: string): Promise<void> {
    const ref = this.ref(uid, date);
    const globalRef = this.globalRef(date);
    await this.db.runTransaction(async (tx) => {
      const count = ((await tx.get(ref)).get("count") as number | undefined) ?? 0;
      const total = ((await tx.get(globalRef)).get("count") as number | undefined) ?? 0;
      if (count > 0) tx.set(ref, { count: count - 1 }, { merge: true });
      if (total > 0) tx.set(globalRef, { count: total - 1 }, { merge: true });
    });
  }
}
