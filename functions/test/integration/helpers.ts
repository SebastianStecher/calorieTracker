/**
 * Gemeinsame Hilfen für die Integrationstests (docs/testing.md, Abschnitt 3.3).
 *
 * Die Tests laufen gegen die Firebase Emulator Suite (Auth, Firestore,
 * Functions) mit dem Demo-Projekt. Gestartet werden sie über
 * `npm run test:integration`, das die Emulatoren mit `emulators:exec`
 * hochfährt und danach wieder beendet. Es wird kein Google-Konto benötigt.
 *
 * Für die App-Seite wird das echte Firebase-JS-SDK verwendet (Login,
 * Firestore unter den Security Rules, Callable Functions) – also dieselben
 * Wege, die auch die Flutter-App nutzt. Für Vorbereitung und Prüfung wird
 * das Admin-SDK verwendet, das die Security Rules umgeht.
 */
import { randomUUID } from "node:crypto";

import { deleteApp as deleteAdminApp, getApps, initializeApp as initAdmin } from "firebase-admin/app";
import { getAuth as getAdminAuth } from "firebase-admin/auth";
import { getFirestore as getAdminFirestore } from "firebase-admin/firestore";
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
import { connectAuthEmulator, createUserWithEmailAndPassword, getAuth, type User } from "firebase/auth";
import { connectFirestoreEmulator, getFirestore, type Firestore } from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, type Functions } from "firebase/functions";

export const PROJECT_ID = process.env.GCLOUD_PROJECT ?? "demo-kalorientracker";
export const REGION = "europe-west3";

/** Adressen der Emulatoren; emulators:exec setzt die Variablen, sonst Standardports (firebase.json). */
const AUTH_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST ?? "127.0.0.1:9099";
const FIRESTORE_HOST = process.env.FIRESTORE_EMULATOR_HOST ?? "127.0.0.1:8080";
const FUNCTIONS_HOST = "127.0.0.1:5001";

// Das Admin-SDK findet die Emulatoren über diese Variablen.
process.env.FIREBASE_AUTH_EMULATOR_HOST = AUTH_HOST;
process.env.FIRESTORE_EMULATOR_HOST = FIRESTORE_HOST;

export function adminApp() {
  return getApps()[0] ?? initAdmin({ projectId: PROJECT_ID });
}
export const adminDb = () => getAdminFirestore(adminApp());
export const adminAuth = () => getAdminAuth(adminApp());

export interface ClientSession {
  app: FirebaseApp;
  user: User;
  db: Firestore;
  functions: Functions;
}

/**
 * Registriert eine neue Person mit eindeutiger E-Mail (US-01) und liefert
 * Firestore und Functions so, wie die App sie nutzt.
 */
export async function newClientSession(): Promise<ClientSession> {
  const app = initializeApp({ projectId: PROJECT_ID, apiKey: "demo-key", appId: "demo-app" }, randomUUID());
  const auth = getAuth(app);
  connectAuthEmulator(auth, `http://${AUTH_HOST}`, { disableWarnings: true });
  const db = getFirestore(app);
  const [fsHost, fsPort] = FIRESTORE_HOST.split(":");
  connectFirestoreEmulator(db, fsHost, Number(fsPort));
  const functions = getFunctions(app, REGION);
  const [fnHost, fnPort] = FUNCTIONS_HOST.split(":");
  connectFunctionsEmulator(functions, fnHost, Number(fnPort));
  const cred = await createUserWithEmailAndPassword(auth, `${randomUUID()}@test.example`, "passwort123");
  return { app, user: cred.user, db, functions };
}

export async function closeSession(session: ClientSession | undefined) {
  if (session) await deleteApp(session.app);
}

export async function closeAdmin() {
  const app = getApps()[0];
  if (app) await deleteAdminApp(app);
}

/** Kleinstes gültiges JPEG-Kopfstück; der Demo-Modus wertet das Bild nicht aus. */
export const TINY_JPEG_BASE64 = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01]).toString(
  "base64",
);
