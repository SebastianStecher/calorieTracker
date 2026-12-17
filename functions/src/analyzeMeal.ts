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
 * AI_MODE=vertex → Gemini über Vertex AI, sonst Demo-Modus.
 * Ein Demo-Projekt (Projekt-ID "demo-...") hat keine echte KI; dort bleibt
 * es beim Demo-Modus, auch wenn vertex eingestellt ist.
 */
function createAnalyzer(): MealAnalyzer {
  const project = process.env.GCLOUD_PROJECT ?? "";
  if (process.env.AI_MODE === "vertex") {
    if (project.startsWith("demo-")) {
      logger.warn("AI_MODE=vertex, aber Demo-Projekt ohne Google Cloud – nutze Demo-Modus.");
    } else {
      return new VertexAnalyzer({
        project,
        location: process.env.AI_LOCATION ?? "europe-west3",
        model: process.env.AI_MODEL ?? "gemini-2.5-flash",
      });
    }
  }
  return new DemoAnalyzer();
}

export const analyzeMeal = onCall({ timeoutSeconds: 60, memory: "512MiB" }, async (request) => {
  // NFR-02: nur mit Anmeldung (HTTP 401 / unauthenticated)
  if (!request.auth) throw new HttpsError("unauthenticated", "Bitte anmelden.");
  const deps = { analyzer: createAnalyzer(), usage: new FirestoreUsageCounter(getFirestore()) };
  return analyzeMealCore(deps, request.auth.uid, request.data);
});
