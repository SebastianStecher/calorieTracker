/**
 * Cloud Function deleteAccount (US-22, FR-13; architecture.md 6.3).
 *
 * Löscht alle Daten unter users/{uid} und danach das Konto in Firebase Auth.
 * Serverseitig, weil die App die Nutzungszähler (aiUsage) weder schreiben
 * noch löschen darf und das Löschen nicht abbrechen soll, wenn die App
 * mitten drin geschlossen wird.
 */
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { onCall } from "firebase-functions/v2/https";

import { AccountStore, deleteAccountCore } from "./account/deleteAccountCore.js";

const store: AccountStore = {
  async deleteUserData(uid) {
    // recursiveDelete entfernt das Dokument samt allen Unterkollektionen,
    // auch wenn das Dokument selbst schon fehlt (wiederholbar).
    const db = getFirestore();
    await db.recursiveDelete(db.doc(`users/${uid}`));
  },
  async deleteAuthUser(uid) {
    try {
      await getAuth().deleteUser(uid);
    } catch (e) {
      if ((e as { code?: string }).code === "auth/user-not-found") return; // schon gelöscht
      throw e;
    }
  },
};

// 60 s: Die App wartet etwas länger (75 s), damit sie nicht abbricht, während
// hier noch gelöscht wird (Review Paket 5, Fund 2).
export const deleteAccount = onCall({ timeoutSeconds: 60 }, async (request) => {
  const auth = request.auth
    ? { uid: request.auth.uid, authTime: request.auth.token.auth_time }
    : undefined;
  const result = await deleteAccountCore(store, auth, Math.floor(Date.now() / 1000));
  // Nur die (zufällige) uid ins Log, keine E-Mail-Adresse (NFR-01).
  logger.info("Konto gelöscht", { uid: auth?.uid });
  return result;
});
