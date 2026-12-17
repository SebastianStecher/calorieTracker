/**
 * Cloud Function analyzeMeal (US-03, US-04; architecture.md 6.2).
 *
 * Callable Function: Die App ruft sie über das Firebase SDK auf, das das
 * Login-Token mitschickt. Das Foto kommt direkt im Aufruf mit und wird
 * nirgends gespeichert (NFR-01).
 */
import { getFirestore } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { onCall, HttpsError } from "firebase-functions/v2/https";

import { DemoAnalyzer, MealAnalyzer } from "./meal/analyzer.js";
import { analyzeMealCore } from "./meal/analyzeMealCore.js";
import { FirestoreUsageCounter } from "./meal/usageLimit.js";
import { VertexAnalyzer } from "./meal/vertexAnalyzer.js";

/**
 * Wählt die KI anhand von functions/.env (Vorlage: .env.example):
 * AI_MODE=vertex → Gemini über Vertex AI, AI_MODE=demo → Beispielwerte.
 *
 * - Lokal (Emulator) ist demo der Standard; ein Demo-Projekt ("demo-...")
 *   hat keine echte KI, dort bleibt es auch bei vertex beim Demo-Modus.
 * - In der Cloud muss AI_MODE ausdrücklich gesetzt sein. Ein Tippfehler soll
 *   nicht still Beispielwerte liefern (Review analyzeMeal, Fund 2).
 */
function createAnalyzer(): MealAnalyzer {
  const project = process.env.GCLOUD_PROJECT ?? "";
  const mode = (process.env.AI_MODE ?? "").trim().toLowerCase();
  const inEmulator = process.env.FUNCTIONS_EMULATOR === "true";

  if (mode === "vertex" && project && !project.startsWith("demo-")) {
    return new VertexAnalyzer({
      project,
      location: process.env.AI_LOCATION ?? "europe-west3",
      model: process.env.AI_MODEL ?? "gemini-2.5-flash",
    });
  }
  if (mode === "demo" || inEmulator) {
    if (mode === "vertex") logger.warn("AI_MODE=vertex, aber Demo-Projekt ohne Google Cloud – nutze Demo-Modus.");
    return new DemoAnalyzer();
  }
  throw new Error(`Ungültige Konfiguration: AI_MODE="${process.env.AI_MODE ?? ""}" (erlaubt: demo, vertex).`);
}

// Einmal pro Instanz anlegen statt bei jedem Aufruf (Review analyzeMeal, Fund 2).
let analyzer: MealAnalyzer | undefined;

export const analyzeMeal = onCall({ timeoutSeconds: 60, memory: "512MiB" }, async (request) => {
  // NFR-02: nur mit Anmeldung (HTTP 401 / unauthenticated)
  if (!request.auth) throw new HttpsError("unauthenticated", "Bitte anmelden.");
  try {
    analyzer ??= createAnalyzer();
  } catch (error) {
    logger.error(String(error));
    throw new HttpsError("internal", "Analyse derzeit nicht möglich.");
  }
  const deps = { analyzer, usage: new FirestoreUsageCounter(getFirestore()) };
  return analyzeMealCore(deps, request.auth.uid, request.data);
});
