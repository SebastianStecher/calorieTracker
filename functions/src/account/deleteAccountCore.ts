/**
 * Kernlogik von deleteAccount (US-22, FR-13; architecture.md 6.3).
 *
 * Ohne Firebase-Abhängigkeiten, damit sie mit Unit-Tests geprüft werden kann.
 * Die echten Firestore- und Auth-Aufrufe kommen über `AccountStore` herein.
 */
import { HttpsError } from "firebase-functions/v2/https";

/** Wie lange die letzte Anmeldung höchstens zurückliegen darf (US-22 AK1). */
export const MAX_AUTH_AGE_SECONDS = 5 * 60;

/** Kleine Toleranz für Uhren, die zwischen Client und Server abweichen. */
const CLOCK_SKEW_SECONDS = 30;

export interface AccountStore {
  /** Löscht users/{uid} mit allen Unterlagen (entries, aiUsage). */
  deleteUserData(uid: string): Promise<void>;
  /** Löscht das Konto in Firebase Auth. Ein bereits gelöschtes Konto ist kein Fehler. */
  deleteAuthUser(uid: string): Promise<void>;
}

export interface AuthInfo {
  uid: string;
  /** Zeitpunkt der letzten Anmeldung in Sekunden (Claim `auth_time` im ID-Token). */
  authTime: number | undefined;
}

export interface DeleteAccountResult {
  deleted: true;
}

export async function deleteAccountCore(
  store: AccountStore,
  auth: AuthInfo | undefined,
  nowSeconds: number,
): Promise<DeleteAccountResult> {
  if (!auth) {
    throw new HttpsError("unauthenticated", "Bitte anmelden.");
  }
  checkRecentLogin(auth.authTime, nowSeconds);

  // Reihenfolge laut Architektur: zuerst die Daten, dann das Konto.
  // Bricht es dazwischen ab, bleibt ein Konto ohne Daten; ein erneuter
  // Aufruf setzt einfach fort, weil alle Schritte wiederholbar sind.
  await store.deleteUserData(auth.uid);
  await store.deleteAuthUser(auth.uid);
  // Ein schon ausgestelltes Login-Token gilt noch bis zu 1 h. Hat ein zweites
  // Gerät oder eine laufende Analyse während des Löschens geschrieben, wird
  // das hier entfernt (Review Paket 5, Fund 1).
  await store.deleteUserData(auth.uid);
  return { deleted: true };
}

function checkRecentLogin(authTime: number | undefined, nowSeconds: number): void {
  const age = authTime === undefined ? Infinity : nowSeconds - authTime;
  if (!(age <= MAX_AUTH_AGE_SECONDS) || age < -CLOCK_SKEW_SECONDS) {
    throw new HttpsError(
      "failed-precondition",
      "Bitte zur Bestätigung erneut das Passwort eingeben.",
      { reason: "RECENT_LOGIN_REQUIRED" },
    );
  }
}
